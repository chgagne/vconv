import SwiftUI

@main
struct VConvApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        Window("VConv", id: "main") {
            ContentView(model: model)
        }
        .windowResizability(.contentSize)
    }
}
