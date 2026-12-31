#if os(macOS)
import SwiftUI

/// For the app menu, or the menu of a menu bar app.
struct CheckForUpdatesButton: View {
    let updater: AppUpdater

    var body: some View {
        Button("檢查更新…", action: updater.check)
            .disabled(!updater.canCheck)
    }
}
#endif
