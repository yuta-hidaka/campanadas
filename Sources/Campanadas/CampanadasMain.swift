import CampanadasUI
import SwiftUI

@main
struct CampanadasMain: App {
  var body: some Scene {
    WindowGroup {
      #if os(iOS)
        #if REHEARSAL
          BellScreen(test: true)
        #else
          BellScreen()
        #endif
      #else
        ChimeLoopView()
      #endif
    }
    #if os(macOS)
      .defaultSize(width: 420, height: 760)
    #endif
  }
}
