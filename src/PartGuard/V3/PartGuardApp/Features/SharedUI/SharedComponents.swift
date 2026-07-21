// SharedUI: Reusable components
// Traces To: UI-010, UX-007

import SwiftUI

// MARK: - Loading View

struct LoadingView: View {
    let message: String

    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.3)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(`PGTheme.Color.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Empty / Error / Partial State View (UI-010, UX-007)

struct EmptyStateView: View {
    let title: String
    let message: String
    let systemImage: String
    let retryAction: (() -> Void)?

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: systemImage)
                .font(.system(size: 48))
                .foregroundStyle(PGTheme.Color.textSecondary)
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(PGTheme.Color.textPrimary)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(PGTheme.Color.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            if let retry = retryAction {
                Button("Try Again", action: retry)
                    .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}
