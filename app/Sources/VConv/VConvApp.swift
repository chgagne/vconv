import AppKit
import SwiftUI
import VConvCore

@main
struct VConvApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("VConv", id: "main") {
            ContentView(model: AppModel.shared)
        }
        .windowResizability(.contentSize)
    }
}

/// Ouverture par le Dock et le Finder, et fermeture pendant un encodage.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) {
        AppModel.shared.open(urls)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        let model = AppModel.shared
        guard model.isEncoding else { return .terminateNow }
        let alert = NSAlert()
        let tx = model.tx
        alert.messageText = tx.quitTitle
        alert.informativeText = tx.quitMessage
        alert.addButton(withTitle: tx.keepCompressing)
        alert.addButton(withTitle: tx.quit)
        guard alert.runModal() == .alertSecondButtonReturn else { return .terminateCancel }
        Task {
            await model.cancelAndWait(timeout: 3)
            NSApp.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
