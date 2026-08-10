import Core
import SwiftUI

public struct OnboardingView: View {
    @Environment(\.theme) private var theme
    @State private var viewModel: OnboardingViewModel
    private let onFinish: () -> Void

    public init(viewModel: OnboardingViewModel, onFinish: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onFinish = onFinish
    }

    public var body: some View {
        ZStack {
            theme.colors.background.ignoresSafeArea()
            Group {
                switch viewModel.currentPage {
                case 0:
                    IdentityScreen(onContinue: { viewModel.advance(from: 0) })
                case 1:
                    PickHabitsScreen(viewModel: viewModel)
                default:
                    PermissionScreen(
                        viewModel: viewModel,
                        onAllow: { finish(requestingReminders: true) },
                        onSkip: { finish(requestingReminders: false) }
                    )
                }
            }
            .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
        }
        .animation(.easeInOut, value: viewModel.currentPage)
    }

    private func finish(requestingReminders: Bool) {
        Task { if await viewModel.complete(requestingReminders: requestingReminders) { onFinish() } }
    }
}

// MARK: - Screen 1: identity framing

private struct IdentityScreen: View {
    @Environment(\.theme) private var theme
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: theme.spacing.xl) {
            Spacer()
            Text("Small habits, big change")
                .font(theme.fonts.title)
                .foregroundStyle(theme.colors.textPrimary)
                .multilineTextAlignment(.center)
            Text("You don't rise to your goals — you fall to your systems. Start by casting a vote for the person you want to become.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer()
            PrimaryButton(title: "Continue", action: onContinue)
        }
        .padding(theme.spacing.lg)
    }
}

// MARK: - Screen 2: pick 1–3 starters

private struct PickHabitsScreen: View {
    @Environment(\.theme) private var theme
    let viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: theme.spacing.lg) {
            VStack(spacing: theme.spacing.sm) {
                Text("Pick your first habits")
                    .font(theme.fonts.title)
                    .foregroundStyle(theme.colors.textPrimary)
                Text("Choose 1–3 to start. You can always add more later.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, theme.spacing.lg)

            ScrollView {
                VStack(spacing: theme.spacing.sm) {
                    ForEach(viewModel.starters) { starter in
                        StarterRow(
                            starter: starter,
                            isSelected: viewModel.isSelected(starter),
                            isDimmed: viewModel.isSelectionFull && !viewModel.isSelected(starter),
                            onTap: { viewModel.toggle(starter) }
                        )
                    }
                }
                .padding(.horizontal, theme.spacing.sm)
            }

            HStack(spacing: theme.spacing.md) {
                SecondaryButton(title: "Back") { viewModel.back() }
                PrimaryButton(title: "Continue") { viewModel.advance(from: 1) }
                    .disabled(!viewModel.canContinueFromPicker)
                    .opacity(viewModel.canContinueFromPicker ? 1 : 0.4)
            }
        }
        .padding(theme.spacing.lg)
    }
}

private struct StarterRow: View {
    @Environment(\.theme) private var theme
    let starter: StarterHabit
    let isSelected: Bool
    let isDimmed: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: theme.spacing.md) {
                VStack(alignment: .leading, spacing: theme.spacing.xs) {
                    Text(starter.title)
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.colors.textPrimary)
                    Text(starter.tinyVersion)
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.colors.textSecondary)
                }
                Spacer()
                CheckBadge(isChecked: isSelected)
                    .accessibilityHidden(true)
            }
            .padding(theme.spacing.md)
            .background(theme.colors.background)
            .overlay(
                RoundedRectangle(cornerRadius: theme.radius.card, style: .continuous)
                    .stroke(
                        isSelected
                            ? theme.colors.accent
                            : theme.colors.textSecondary.opacity(theme.opacities.hairline),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .buttonStyle(.plain)
        .disabled(isDimmed)
        .opacity(isDimmed ? 0.4 : 1)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Screen 3: notification permission ask (UI only; request wired in #72)

private struct PermissionScreen: View {
    @Environment(\.theme) private var theme
    let viewModel: OnboardingViewModel
    let onAllow: () -> Void
    let onSkip: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var iconSize = 48

    var body: some View {
        VStack(spacing: theme.spacing.xl) {
            Spacer()
            Image(systemName: "bell.badge")
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(theme.colors.textPrimary)
                .accessibilityHidden(true)
            Text("A gentle nudge?")
                .font(theme.fonts.title)
                .foregroundStyle(theme.colors.textPrimary)
            Text("Reminders help you show up at the right moment. We'll only nudge you for the habits you chose.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            if viewModel.completionFailed {
                Text("Something went wrong saving your habits. Please try again.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.colors.error)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            VStack(spacing: theme.spacing.md) {
                PrimaryButton(title: "Allow reminders", action: onAllow)
                SecondaryButton(title: "Maybe later", action: onSkip)
            }
            .disabled(viewModel.isCompleting)
            SecondaryButton(title: "Back") { viewModel.back() }
                .disabled(viewModel.isCompleting)
                .padding(.top, theme.spacing.sm)
        }
        .padding(theme.spacing.lg)
    }
}

// MARK: - Shared buttons

private struct PrimaryButton: View {
    @Environment(\.theme) private var theme
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(theme.fonts.body)
                .frame(maxWidth: .infinity)
                .padding(.vertical, theme.spacing.md)
                .background(theme.colors.accent, in: .capsule)
                .foregroundStyle(theme.colors.background)
        }
        .buttonStyle(.plain)
    }
}

private struct SecondaryButton: View {
    @Environment(\.theme) private var theme
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(theme.fonts.body)
                .foregroundStyle(theme.colors.textPrimary)
                .padding(.vertical, theme.spacing.sm)
        }
        .buttonStyle(.plain)
    }
}

#if DEBUG
private struct PreviewOnboardingService: OnboardingService {
    func completeOnboarding(with selection: [StarterHabit]) async throws -> [Habit] { [] }
}

private struct PreviewReminders: OnboardingReminderScheduling {
    func requestAuthorization() async -> Bool { true }
    func schedule(for habits: [Habit]) async {}
}

#Preview("Flow") {
    OnboardingView(
        viewModel: OnboardingViewModel(service: PreviewOnboardingService(), reminders: PreviewReminders()),
        onFinish: {}
    )
}
#endif
