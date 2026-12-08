import Foundation
import GridKit

/// Debug only: keeps GridKit's overlay (shake the device) in step with the
/// layout on screen. GridKit is inert in release builds.
@MainActor
enum GridDebug {
    /// iPhone: 6 columns at a 40 pt margin, cards at 16 pt, 8 pt baseline.
    static func phone() {
        #if DEBUG
        if let url = Bundle.main.url(forResource: "grid", withExtension: "json") {
            try? GridKit.shared.load(contentsOf: url)
        }
        showIfAsked()
        #endif
    }

    /// Wide screens: the 12-column page between the given margins.
    static func page(leading: CGFloat, trailing: CGFloat) {
        #if DEBUG
        let json = """
        {
          "columns": { "count": 12, "gutter": 16, "leadingMargin": \(leading), "trailingMargin": \(trailing) },
          "baseline": { "rhythm": 8, "emphasisEvery": 4 },
          "appearance": { "lineColor": { "red": 0.95, "green": 0.2, "blue": 0.6, "alpha": 1 }, "opacity": 0.5, "blendMode": "normal" },
          "respectsSafeArea": true
        }
        """
        if let configuration = try? JSONDecoder().decode(GridConfiguration.self, from: Data(json.utf8)) {
            GridKit.shared.apply(configuration: configuration)
        }
        showIfAsked()
        #endif
    }

    /// `-grid` shows the overlay at launch, for screenshots.
    private static func showIfAsked() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-grid") { GridKit.shared.show() }
        #endif
    }
}
