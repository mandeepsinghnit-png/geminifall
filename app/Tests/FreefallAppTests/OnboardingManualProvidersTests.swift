import FreefallCore
import Testing
@testable import FreefallApp

@MainActor
@Test func everyKeyProviderCanBeConfiguredInOnboarding() {
    let offered = Set(OnboardingView.manualProviders.map(\.value))
    for provider in BrainLaunch.providers where provider.keyAccount != nil {
        #expect(offered.contains(provider.name), "\(provider.name) is missing from Gemini onboarding")
    }
}

@MainActor
@Test func onboardingOffersBothGeminiModes() {
    #expect(OnboardingView.manualProviders.contains { $0.value == "Gemini" })
    #expect(OnboardingView.manualProviders.contains { $0.value == "Gemini Computer Use" })
}

@MainActor
@Test func everyManualChoiceIsAKnownProvider() {
    let known = Set(BrainLaunch.providers.map(\.name))
    for choice in OnboardingView.manualProviders {
        #expect(known.contains(choice.value), "\(choice.value) is not in BrainLaunch.providers")
    }
}
