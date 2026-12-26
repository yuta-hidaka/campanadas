import CampanadasUI
import SwiftUI

@main
struct CampanadasMain: App {
    var body: some Scene {
        WindowGroup {
            #if DEBUG && os(iOS)
            if Bundle.main.bundleIdentifier == "dev.hidaka.campanadas.rehearsal" {
                PhoneRehearsal()
            } else {
                ChimeLoopView()
            }
            #else
            ChimeLoopView()
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 420, height: 760)
        #endif
    }
}
