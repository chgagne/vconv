import AppKit
import SwiftUI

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
        alert.messageText = "Une compression est en cours."
        alert.informativeText = "Quitter l'annulera et supprimera le fichier inachevé."
        alert.addButton(withTitle: "Continuer la compression")
        alert.addButton(withTitle: "Quitter")
        guard alert.runModal() == .alertSecondButtonReturn else { return .terminateCancel }
        Task {
            await model.cancelAndWait(timeout: 3)
            NSApp.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
