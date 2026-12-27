import SwiftUI

@main
struct YogaApp: App {
    @AppStorage(Appearance.storageKey) private var appearance = Appearance.light

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .tint(Theme.accent)
                .background(WindowAppearance(appearance: appearance))
        }
    }
}
