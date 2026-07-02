import SwiftUI

@main
struct AreteApp: App {
    @State private var auth = AuthController()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(auth)
                .preferredColorScheme(.dark)
        }
    }
}
