import SwiftUI

struct PlaceholderScreen: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let accentColor: Color

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    accentColor.opacity(0.12),
                    Color(.systemBackground),
                    Color(.systemBackground)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: systemImage)
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(accentColor)
                    .frame(width: 88, height: 88)
                    .background(
                        Circle()
                            .fill(accentColor.opacity(0.12))
                    )

                VStack(spacing: 8) {
                    Text(title)
                        .font(.title2.weight(.semibold))

                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                }

                Spacer(minLength: 0)
            }
            .padding(.top, 64)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

