import SwiftUI

@main
struct newBankIOSApp: App {
    @StateObject private var appPreferences = AppPreferences()
    @StateObject private var appDataStore = AppDataStore()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(appPreferences)
                .environmentObject(appDataStore)
        }
    }
}
