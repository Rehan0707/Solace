import SwiftUI

struct SectionHeader: View {

    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(SolaceTypography.title.weight(.semibold))
                .foregroundColor(.primary)

            if let subtitle {
                Text(subtitle)
                    .font(SolaceTypography.caption)
                    .foregroundColor(.secondary.opacity(0.9))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    VStack(spacing: 24) {
        SectionHeader(
            title: "Sun Session",
            subtitle: "Based on current daylight"
        )

        SectionHeader(title: "Hydration")
    }
    .padding()
}
