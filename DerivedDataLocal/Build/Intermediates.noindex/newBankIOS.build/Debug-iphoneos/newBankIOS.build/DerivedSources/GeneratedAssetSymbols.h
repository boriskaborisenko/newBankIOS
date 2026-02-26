#import <Foundation/Foundation.h>

#if __has_attribute(swift_private)
#define AC_SWIFT_PRIVATE __attribute__((swift_private))
#else
#define AC_SWIFT_PRIVATE
#endif

/// The resource bundle ID.
static NSString * const ACBundleID AC_SWIFT_PRIVATE = @"com.example.newBankIOS";

/// The "LaunchBackground" asset catalog color resource.
static NSString * const ACColorNameLaunchBackground AC_SWIFT_PRIVATE = @"LaunchBackground";

/// The "AppleWalletIcon" asset catalog image resource.
static NSString * const ACImageNameAppleWalletIcon AC_SWIFT_PRIVATE = @"AppleWalletIcon";

/// The "CardDesign01" asset catalog image resource.
static NSString * const ACImageNameCardDesign01 AC_SWIFT_PRIVATE = @"CardDesign01";

/// The "CardDesign02" asset catalog image resource.
static NSString * const ACImageNameCardDesign02 AC_SWIFT_PRIVATE = @"CardDesign02";

/// The "CardDesign03" asset catalog image resource.
static NSString * const ACImageNameCardDesign03 AC_SWIFT_PRIVATE = @"CardDesign03";

/// The "CardDesign04" asset catalog image resource.
static NSString * const ACImageNameCardDesign04 AC_SWIFT_PRIVATE = @"CardDesign04";

/// The "CardDesign05" asset catalog image resource.
static NSString * const ACImageNameCardDesign05 AC_SWIFT_PRIVATE = @"CardDesign05";

/// The "LaunchSplash" asset catalog image resource.
static NSString * const ACImageNameLaunchSplash AC_SWIFT_PRIVATE = @"LaunchSplash";

/// The "LaunchSplashLogo" asset catalog image resource.
static NSString * const ACImageNameLaunchSplashLogo AC_SWIFT_PRIVATE = @"LaunchSplashLogo";

/// The "MAIBLogoBlack" asset catalog image resource.
static NSString * const ACImageNameMAIBLogoBlack AC_SWIFT_PRIVATE = @"MAIBLogoBlack";

/// The "MAIBLogoWhite" asset catalog image resource.
static NSString * const ACImageNameMAIBLogoWhite AC_SWIFT_PRIVATE = @"MAIBLogoWhite";

/// The "MasterLogo" asset catalog image resource.
static NSString * const ACImageNameMasterLogo AC_SWIFT_PRIVATE = @"MasterLogo";

/// The "MonobankLogoBlack" asset catalog image resource.
static NSString * const ACImageNameMonobankLogoBlack AC_SWIFT_PRIVATE = @"MonobankLogoBlack";

/// The "MonobankLogoWhite" asset catalog image resource.
static NSString * const ACImageNameMonobankLogoWhite AC_SWIFT_PRIVATE = @"MonobankLogoWhite";

/// The "VisaLogo" asset catalog image resource.
static NSString * const ACImageNameVisaLogo AC_SWIFT_PRIVATE = @"VisaLogo";

#undef AC_SWIFT_PRIVATE
