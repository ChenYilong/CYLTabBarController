// TEMPORARY probe (not for merge): each block calls one C name from Swift, in another module than its @_cdecl definition.
// probe/run.sh appends one block at a time to a test file.
import Foundation
import CYLAnimatedItem
import CYLTabBarController

// probe: CYLTabBarAnimationOptionsFromURL
// [CONTROL: must crash]
func cylProbe0() { _ = CYLTabBarAnimationOptionsFromURL(nil) }
// probe: CYLAnimationKnownTypes
func cylProbe1() { _ = CYLAnimationKnownTypes() }
// probe: CYLAnimationFileExtensionsOfType
func cylProbe2() { _ = CYLAnimationFileExtensionsOfType(nil) }
// probe: CYLLocalizedString
// [the optional argument picks the C import, not the Swift overload]
func cylProbe3(_ key: String?) { _ = CYLLocalizedString(key) }
// probe: CYLLocalizedStringForLanguage
func cylProbe4(_ key: String?) { _ = CYLLocalizedStringForLanguage(key, key) }
// probe: CYLLocalizationLanguage
// [an optional result type picks the C import; the nm check says whether it was referenced]
func cylProbe5() { let s: String? = CYLLocalizationLanguage(); _ = s; _ = CYLLocalizationLanguage() ?? "" }
// probe: CYLTabBarItemsAttributesAddingPAGFiles
func cylProbe6() { _ = CYLTabBarItemsAttributesAddingPAGFiles([], [], nil) }
// probe: CYLTabBarItemsAttributesAddingLottieFiles
func cylProbe7() { _ = CYLTabBarItemsAttributesAddingLottieFiles([], [], nil) }
// probe: CYLTabBarItemAttributesAddingAnimationFile
func cylProbe8() { _ = CYLTabBarItemAttributesAddingAnimationFile([:], "a", nil) }
// probe: CYLTabBarItemsAttributesAddingAnimationFiles
func cylProbe9() { _ = CYLTabBarItemsAttributesAddingAnimationFiles([], [], nil) }
