#import <Foundation/Foundation.h>

#if __has_attribute(swift_private)
#define AC_SWIFT_PRIVATE __attribute__((swift_private))
#else
#define AC_SWIFT_PRIVATE
#endif

/// The "AppleWalletIcon" asset catalog image resource.
static NSString * const ACImageNameAppleWalletIcon AC_SWIFT_PRIVATE = @"AppleWalletIcon";

/// The "MasterLogo" asset catalog image resource.
static NSString * const ACImageNameMasterLogo AC_SWIFT_PRIVATE = @"MasterLogo";

/// The "VisaLogo" asset catalog image resource.
static NSString * const ACImageNameVisaLogo AC_SWIFT_PRIVATE = @"VisaLogo";

#undef AC_SWIFT_PRIVATE
