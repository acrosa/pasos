import CoreLocation
import CoreMotion
import HealthKit

struct Coordinate: Equatable, Sendable {
    var latitude: Double
    var longitude: Double
    var location: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: latitude, longitude: longitude) }
}

/// One recorded walk, run or hike with its GPS route.
struct WalkRoute: Equatable, Sendable {
    var start: Date
    var end: Date
    var meters: Double
    var steps: Int
    var points: [Coordinate]

    var minutes: Int { Int((end.timeIntervalSince(start) / 60).rounded()) }
    var isToday: Bool { Calendar.current.isDateInToday(start) }
}

/// Read-only access to Health. Shared by the app and the widget extension.
struct HealthService: @unchecked Sendable {
    static let shared = HealthService()

    private let store = HKHealthStore()
    private let stepType = HKQuantityType(.stepCount)
    private let distanceType = HKQuantityType(.distanceWalkingRunning)
    private let energyType = HKQuantityType(.activeEnergyBurned)
    private let heartType = HKQuantityType(.heartRate)

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAccess() async throws {
        guard isAvailable else { return }
        let read: Set<HKObjectType> = [stepType, distanceType, energyType, heartType, HKObjectType.workoutType(), HKSeriesType.workoutRoute()]
        try await store.requestAuthorization(toShare: [], read: read)
    }

    /// Today's totals plus the week and the year's best day. Throws when Health
    /// cannot be read, which is the case while the phone is locked.
    func snapshot(now: Date = .now) async throws -> Snapshot {
        guard isAvailable else { throw HKError(.errorHealthDataUnavailable) }
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        let end = cal.date(byAdding: .day, value: 1, to: start) ?? now
        let yearAgo = cal.date(byAdding: .day, value: -364, to: start) ?? start

        async let hourly = buckets(stepType, unit: .count(), from: start, to: end, every: DateComponents(hour: 1))
        async let daily = buckets(stepType, unit: .count(), from: yearAgo, to: end, every: DateComponents(day: 1))
        async let meters = sum(distanceType, unit: .meter(), from: start, to: end)
        async let kcal = sum(energyType, unit: .kilocalorie(), from: start, to: end)
        async let bpm = latestHeartRate(since: start)

        let byHour = try await hourly
        let byDay = try await daily

        var snap = Snapshot.empty(for: now)
        snap.hours = (0..<24).map { h in
            let date = cal.date(byAdding: .hour, value: h, to: start) ?? start
            return Int((byHour[date] ?? 0).rounded())
        }
        snap.week = snap.week.map { DayTotal(date: $0.date, steps: Int((byDay[$0.date] ?? 0).rounded())) }
        snap.steps = snap.week.last?.steps ?? 0
        snap.best = Int((byDay.values.max() ?? 0).rounded())
        snap.meters = (try? await meters) ?? 0
        snap.kcal = (try? await kcal) ?? 0
        snap.bpm = await bpm
        return snap
    }

    /// The most recent walk, run or hike with a route, looking back up to
    /// `days` days. Today's comes first when there is one.
    func latestRoute(now: Date = .now, days: Int = 90) async -> WalkRoute? {
        guard isAvailable else { return nil }
        let cal = Calendar.current
        let start = cal.date(byAdding: .day, value: -days, to: cal.startOfDay(for: now)) ?? now
        let range = HKQuery.predicateForSamples(withStart: start, end: now)
        let query = HKSampleQueryDescriptor(predicates: [.workout(range)], sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 60)
        guard let workouts = try? await query.result(for: store) else { return nil }

        let onFoot: Set<HKWorkoutActivityType> = [.walking, .running, .hiking]
        for workout in workouts where onFoot.contains(workout.workoutActivityType) {
            let routeQuery = HKSampleQueryDescriptor(
                predicates: [.workoutRoute(HKQuery.predicateForObjects(from: workout))],
                sortDescriptors: [SortDescriptor(\.startDate)]
            )
            guard let routes = try? await routeQuery.result(for: store), !routes.isEmpty else { continue }

            var points: [Coordinate] = []
            for route in routes {
                do {
                    for try await location in HKWorkoutRouteQueryDescriptor(route).results(for: store) {
                        points.append(Coordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude))
                    }
                } catch {
                    continue
                }
            }
            guard points.count > 1 else { continue }

            let steps = (try? await sum(stepType, unit: .count(), from: workout.startDate, to: workout.endDate)) ?? 0
            let meters = workout.statistics(for: distanceType)?.sumQuantity()?.doubleValue(for: .meter()) ?? 0
            return WalkRoute(start: workout.startDate, end: workout.endDate, meters: meters, steps: Int(steps.rounded()), points: Self.thinned(points))
        }
        return nil
    }

    /// Wakes the app when new steps land in Health, including in the background.
    func observeSteps(_ onChange: @escaping @Sendable () async -> Void) {
        guard isAvailable else { return }
        let query = HKObserverQuery(sampleType: stepType, predicate: nil) { _, done, _ in
            Task {
                await onChange()
                done()
            }
        }
        store.execute(query)
        store.enableBackgroundDelivery(for: stepType, frequency: .hourly) { _, _ in }
    }

    // MARK: Queries

    private func sum(_ type: HKQuantityType, unit: HKUnit, from: Date, to: Date) async throws -> Double {
        let range = HKQuery.predicateForSamples(withStart: from, end: to, options: .strictStartDate)
        let query = HKStatisticsQueryDescriptor(predicate: .quantitySample(type: type, predicate: range), options: .cumulativeSum)
        do {
            return try await query.result(for: store)?.sumQuantity()?.doubleValue(for: unit) ?? 0
        } catch let error as HKError where error.code == .errorNoData {
            return 0
        }
    }

    private func buckets(_ type: HKQuantityType, unit: HKUnit, from: Date, to: Date, every interval: DateComponents) async throws -> [Date: Double] {
        let range = HKQuery.predicateForSamples(withStart: from, end: to, options: .strictStartDate)
        let query = HKStatisticsCollectionQueryDescriptor(
            predicate: .quantitySample(type: type, predicate: range),
            options: .cumulativeSum,
            anchorDate: from,
            intervalComponents: interval
        )
        do {
            let collection = try await query.result(for: store)
            var out: [Date: Double] = [:]
            collection.enumerateStatistics(from: from, to: to) { stats, _ in
                out[stats.startDate] = stats.sumQuantity()?.doubleValue(for: unit) ?? 0
            }
            return out
        } catch let error as HKError where error.code == .errorNoData {
            return [:]
        }
    }

    private func latestHeartRate(since: Date) async -> Int? {
        let range = HKQuery.predicateForSamples(withStart: since, end: nil)
        let query = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: heartType, predicate: range)],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
            limit: 1
        )
        guard let sample = try? await query.result(for: store).first else { return nil }
        return Int(sample.quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute())).rounded())
    }

    /// Keeps long routes light enough to draw: at most about 600 points.
    private static func thinned(_ points: [Coordinate]) -> [Coordinate] {
        let step = max(1, points.count / 600)
        guard step > 1 else { return points }
        var out = stride(from: 0, to: points.count, by: step).map { points[$0] }
        if let last = points.last, out.last != last { out.append(last) }
        return out
    }
}

/// The iPhone's own step counter. Unlike Health it can be read while the
/// phone is locked, which is what keeps Lock Screen widgets moving.
enum Pedometer {
    static func today(now: Date = .now) async -> (steps: Int, meters: Double)? {
        await steps(since: Calendar.current.startOfDay(for: now), now: now)
    }

    static func steps(since start: Date, now: Date = .now) async -> (steps: Int, meters: Double)? {
        guard CMPedometer.isStepCountingAvailable(), start < now else { return nil }
        let pedometer = CMPedometer()
        return await withCheckedContinuation { continuation in
            pedometer.queryPedometerData(from: start, to: now) { data, _ in
                _ = pedometer
                if let data {
                    continuation.resume(returning: (data.numberOfSteps.intValue, data.distance?.doubleValue ?? 0))
                } else {
                    continuation.resume(returning: nil)
                }
            }
        }
    }
}
