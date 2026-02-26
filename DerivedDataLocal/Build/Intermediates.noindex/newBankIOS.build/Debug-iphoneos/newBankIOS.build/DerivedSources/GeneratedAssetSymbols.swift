import Foundation
#if canImport(DeveloperToolsSupport)
import DeveloperToolsSupport
#endif

#if SWIFT_PACKAGE
private let resourceBundle = Foundation.Bundle.module
#else
private class ResourceBundleClass {}
private let resourceBundle = Foundation.Bundle(for: ResourceBundleClass.self)
#endif

// MARK: - Color Symbols -

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
extension DeveloperToolsSupport.ColorResource {

    /// The "LaunchBackground" asset catalog color resource.
    static let launchBackground = DeveloperToolsSupport.ColorResource(name: "LaunchBackground", bundle: resourceBundle)

}

// MARK: - Image Symbols -

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
extension DeveloperToolsSupport.ImageResource {

    /// The "AppleWalletIcon" asset catalog image resource.
    static let appleWalletIcon = DeveloperToolsSupport.ImageResource(name: "AppleWalletIcon", bundle: resourceBundle)

    /// The "CardDesign01" asset catalog image resource.
    static let cardDesign01 = DeveloperToolsSupport.ImageResource(name: "CardDesign01", bundle: resourceBundle)

    /// The "CardDesign02" asset catalog image resource.
    static let cardDesign02 = DeveloperToolsSupport.ImageResource(name: "CardDesign02", bundle: resourceBundle)

    /// The "CardDesign03" asset catalog image resource.
    static let cardDesign03 = DeveloperToolsSupport.ImageResource(name: "CardDesign03", bundle: resourceBundle)

    /// The "CardDesign04" asset catalog image resource.
    static let cardDesign04 = DeveloperToolsSupport.ImageResource(name: "CardDesign04", bundle: resourceBundle)

    /// The "CardDesign05" asset catalog image resource.
    static let cardDesign05 = DeveloperToolsSupport.ImageResource(name: "CardDesign05", bundle: resourceBundle)

    /// The "LaunchSplash" asset catalog image resource.
    static let launchSplash = DeveloperToolsSupport.ImageResource(name: "LaunchSplash", bundle: resourceBundle)

    /// The "LaunchSplashLogo" asset catalog image resource.
    static let launchSplashLogo = DeveloperToolsSupport.ImageResource(name: "LaunchSplashLogo", bundle: resourceBundle)

    /// The "MAIBLogoBlack" asset catalog image resource.
    static let maibLogoBlack = DeveloperToolsSupport.ImageResource(name: "MAIBLogoBlack", bundle: resourceBundle)

    /// The "MAIBLogoWhite" asset catalog image resource.
    static let maibLogoWhite = DeveloperToolsSupport.ImageResource(name: "MAIBLogoWhite", bundle: resourceBundle)

    /// The "MasterLogo" asset catalog image resource.
    static let masterLogo = DeveloperToolsSupport.ImageResource(name: "MasterLogo", bundle: resourceBundle)

    /// The "MonobankLogoBlack" asset catalog image resource.
    static let monobankLogoBlack = DeveloperToolsSupport.ImageResource(name: "MonobankLogoBlack", bundle: resourceBundle)

    /// The "MonobankLogoWhite" asset catalog image resource.
    static let monobankLogoWhite = DeveloperToolsSupport.ImageResource(name: "MonobankLogoWhite", bundle: resourceBundle)

    /// The "VisaLogo" asset catalog image resource.
    static let visaLogo = DeveloperToolsSupport.ImageResource(name: "VisaLogo", bundle: resourceBundle)

}

