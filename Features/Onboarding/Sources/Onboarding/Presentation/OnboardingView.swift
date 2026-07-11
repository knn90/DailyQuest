import Core
import SwiftUI

public struct OnboardingView: View {
    @State private var viewModel: OnboardingViewModel
    private let onFinish: () -> Void

    public init(viewModel: OnboardingViewModel, onFinish: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onFinish = onFinish
    }

    public var body: some View {
        ZStack {
            DesignSystem.Color.background.ignoresSafeArea()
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
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.xl) {
            Spacer()
            Text("Small habits, big change")
                .font(DesignSystem.Font.title)
                .foregroundStyle(DesignSystem.Color.textPrimary)
                .multilineTextAlignment(.center)
            Text("You don't rise to your goals — you fall to your systems. Start by casting a vote for the person you want to become.")
                .font(DesignSystem.Font.body)
                .foregroundStyle(DesignSystem.Color.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer()
            PrimaryButton(title: "Continue", action: onContinue)
        }
        .padding(DesignSystem.Spacing.lg)
    }
}

// MARK: - Screen 2: pick 1–3 starters

private struct PickHabitsScreen: View {
    let viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.lg) {
            VStack(spacing: DesignSystem.Spacing.sm) {
                Text("Pick your first habits")
                    .font(DesignSystem.Font.title)
                    .foregroundStyle(DesignSystem.Color.textPrimary)
                Text("Choose 1–3 to start. You can always add more later.")
                    .font(DesignSystem.Font.caption)
                    .foregroundStyle(DesignSystem.Color.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, DesignSystem.Spacing.lg)

            ScrollView {
                VStack(spacing: DesignSystem.Spacing.sm) {
                    ForEach(viewModel.starters) { starter in
                        StarterRow(
                            starter: starter,
                            isSelected: viewModel.isSelected(starter),
                            isDimmed: viewModel.isSelectionFull && !viewModel.isSelected(starter),
                            onTap: { viewModel.toggle(starter) }
                        )
                    }
                }
                .padding(.horizontal, DesignSystem.Spacing.sm)
            }

            HStack(spacing: DesignSystem.Spacing.md) {
                SecondaryButton(title: "Back") { viewModel.back() }
                PrimaryButton(title: "Continue") { viewModel.advance(from: 1) }
                    .disabled(!viewModel.canContinueFromPicker)
                    .opacity(viewModel.canContinueFromPicker ? 1 : 0.4)
            }
        }
        .padding(DesignSystem.Spacing.lg)
    }
}

private struct StarterRow: View {
    let starter: StarterHabit
    let isSelected: Bool
    let isDimmed: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: DesignSystem.Spacing.md) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.xs) {
                    Text(starter.title)
                        .font(DesignSystem.Font.body)
                        .foregroundStyle(DesignSystem.Color.textPrimary)
                    Text(starter.tinyVersion)
                        .font(DesignSystem.Font.caption)
                        .foregroundStyle(DesignSystem.Color.textSecondary)
                }
                Spacer()
                CheckBadge(isChecked: isSelected)
                    .accessibilityHidden(true)
            }
            .padding(DesignSystem.Spacing.md)
            .background(DesignSystem.Color.background)
            .overlay(
                RoundedRectangle(cornerRadius: DesignSystem.Radius.card)
                    .stroke(isSelected ? DesignSystem.Color.accent : DesignSystem.Color.textSecondary.opacity(0.3), lineWidth: isSelected ? 2 : 1)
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
    let viewModel: OnboardingViewModel
    let onAllow: () -> Void
    let onSkip: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var iconSize = 48

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.xl) {
            Spacer()
            Image(systemName: "bell.badge")
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(DesignSystem.Color.textPrimary)
                .accessibilityHidden(true)
            Text("A gentle nudge?")
                .font(DesignSystem.Font.title)
                .foregroundStyle(DesignSystem.Color.textPrimary)
            Text("Reminders help you show up at the right moment. We'll only nudge you for the habits you chose.")
                .font(DesignSystem.Font.body)
                .foregroundStyle(DesignSystem.Color.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            if viewModel.completionFailed {
                Text("Something went wrong saving your habits. Please try again.")
                    .font(DesignSystem.Font.caption)
                    .foregroundStyle(DesignSystem.Color.error)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            VStack(spacing: DesignSystem.Spacing.md) {
                PrimaryButton(title: "Allow reminders", action: onAllow)
                SecondaryButton(title: "Maybe later", action: onSkip)
            }
            .disabled(viewModel.isCompleting)
            SecondaryButton(title: "Back") { viewModel.back() }
                .disabled(viewModel.isCompleting)
                .padding(.top, DesignSystem.Spacing.sm)
        }
        .padding(DesignSystem.Spacing.lg)
    }
}

// MARK: - Shared buttons

private struct PrimaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(DesignSystem.Font.body)
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignSystem.Spacing.md)
                .background(DesignSystem.Color.accent, in: .capsule)
                .foregroundStyle(DesignSystem.Color.background)
        }
        .buttonStyle(.plain)
    }
}

private struct SecondaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(DesignSystem.Font.body)
                .foregroundStyle(DesignSystem.Color.textPrimary)
                .padding(.vertical, DesignSystem.Spacing.sm)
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
