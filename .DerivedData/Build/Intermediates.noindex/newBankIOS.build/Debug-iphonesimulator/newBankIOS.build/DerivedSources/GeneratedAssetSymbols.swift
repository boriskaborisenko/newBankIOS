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

}

// MARK: - Image Symbols -

@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
extension DeveloperToolsSupport.ImageResource {

    /// The "AppleWalletIcon" asset catalog image resource.
    static let appleWalletIcon = DeveloperToolsSupport.ImageResource(name: "AppleWalletIcon", bundle: resourceBundle)

    /// The "MasterLogo" asset catalog image resource.
    static let masterLogo = DeveloperToolsSupport.ImageResource(name: "MasterLogo", bundle: resourceBundle)

    /// The "VisaLogo" asset catalog image resource.
    static let visaLogo = DeveloperToolsSupport.ImageResource(name: "VisaLogo", bundle: resourceBundle)

}

