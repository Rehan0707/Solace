import SwiftUI

enum SolaceTypography {

    // Large titles (App name, main numbers)
    static let largeTitle = Font.system(
        size: 34,
        weight: .bold,
        design: .rounded
    )

    // Section titles
    static let title = Font.system(
        size: 22,
        weight: .semibold,
        design: .rounded
    )

    // Body text
    static let body = Font.system(
        size: 16,
        weight: .regular,
        design: .rounded
    )

    // Secondary / caption text
    static let caption = Font.system(
        size: 13,
        weight: .medium,
        design: .rounded
    )

    // Small helper text
    static let footnote = Font.system(
        size: 11,
        weight: .regular,
        design: .rounded
    )
}
