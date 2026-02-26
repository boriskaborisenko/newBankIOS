import Foundation

@MainActor
final class AppPreferences: ObservableObject {
    private enum Keys {
        static let loginWithFaceID = "app.preferences.loginWithFaceID"
        static let hideBalancesOnHome = "app.preferences.hideBalancesOnHome"
    }

    @Published var loginWithFaceID: Bool {
        didSet {
            UserDefaults.standard.set(loginWithFaceID, forKey: Keys.loginWithFaceID)
        }
    }

    @Published var hideBalancesOnHome: Bool {
        didSet {
            UserDefaults.standard.set(hideBalancesOnHome, forKey: Keys.hideBalancesOnHome)
        }
    }

    init() {
        let defaults = UserDefaults.standard
        loginWithFaceID = defaults.object(forKey: Keys.loginWithFaceID) as? Bool ?? false
        hideBalancesOnHome = defaults.object(forKey: Keys.hideBalancesOnHome) as? Bool ?? false
    }
}
