import SwiftUI
import Foundation

@main
struct MacShotApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 980, minHeight: 640)
        }
#if DEBUG
        .commands {
            CommandMenu("Demo") {
                Button("Load Sample Set") {
                    NotificationCenter.default.post(name: .loadSampleSet, object: nil)
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])
            }
        }
#endif
    }
}
