import Testing
@testable import Onboarding

@Suite("OnboardingCopy")
struct OnboardingCopyTests {
    @Test("the framing screen introduces a daily checklist of tasks")
    func framing() {
        #expect(OnboardingCopy.framingTitle == "Small tasks, done daily")
        #expect(OnboardingCopy.framingMessage == "A short list you check off every day. Start with a few tasks that matter to you.")
    }

    @Test("the picker asks for the first tasks")
    func pickerTitle() {
        #expect(OnboardingCopy.pickerTitle == "Pick your first tasks")
    }

    @Test("the reminder ask promises nudges only for the chosen tasks")
    func permissionMessage() {
        #expect(OnboardingCopy.permissionMessage == "Reminders help you show up at the right moment. We'll only nudge you for the tasks you chose.")
    }

    @Test("a failed save speaks of tasks")
    func completionFailedMessage() {
        #expect(OnboardingCopy.completionFailedMessage == "Something went wrong saving your tasks. Please try again.")
    }
}
