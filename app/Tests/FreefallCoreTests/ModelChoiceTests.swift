import Testing
@testable import FreefallCore

@Suite struct ModelChoiceTests {
    let noKeys: (String) -> Bool = { _ in false }

    @Test func demoSaysPlainlyThatItNeverActs() {
        #expect(ModelChoice.demoNotice.contains("Demo model"))
        #expect(ModelChoice.demoNotice.contains("never clicks or types"))
        #expect(ModelChoice.needsRealModel(provider: "Demo", keySaved: { _ in true }))
    }

    @Test func demoWithoutKeyOffersSettings() {
        let offer = ModelChoice.offer(provider: "Demo", chatgpt: .missing, keySaved: noKeys)
        #expect(offer != nil)
        #expect(offer?.provider == nil)
        #expect(offer?.title == "Add Gemini API key")
    }

    @Test func demoWithASavedKeyOffersGemini() {
        let offer = ModelChoice.offer(provider: "Demo", chatgpt: .missing, keySaved: { $0 == "GEMINI_API_KEY" })
        #expect(offer?.provider == "Gemini")
        #expect(offer?.title == "Use Gemini")
    }

    @Test func missingKeyPointsAtSettings() {
        let offer = ModelChoice.offer(provider: "Gemini", chatgpt: .missing, keySaved: noKeys)
        #expect(offer != nil)
        #expect(offer?.provider == nil)
        #expect(offer?.note.contains("Settings > Models") == true)
    }

    @Test func aWorkingModelGetsNoOffer() {
        #expect(ModelChoice.offer(provider: "Gemini", chatgpt: .missing, keySaved: { $0 == "GEMINI_API_KEY" }) == nil)
        #expect(ModelChoice.offer(provider: "Gemini Computer Use", chatgpt: .missing, keySaved: { $0 == "GEMINI_API_KEY" }) == nil)
    }

    @Test func savingAKeyLeavesTheDemoModel() {
        #expect(ModelChoice.providerAfterSavingKey(current: "Demo", account: "GEMINI_API_KEY") == "Gemini")
        #expect(ModelChoice.providerAfterSavingKey(current: "Gemini Computer Use", account: "GEMINI_API_KEY") == nil)
        #expect(ModelChoice.providerAfterSavingKey(current: "Demo", account: "NOT_A_KEY") == nil)
    }

    @Test func turningOffFallbackDefaultsToGemini() {
        #expect(ModelChoice.providerAfterChatGPTOff(previous: "Demo") == "Gemini")
        #expect(ModelChoice.providerAfterChatGPTOff(previous: nil) == "Gemini")
        #expect(ModelChoice.providerAfterChatGPTOff(previous: "Gemini Computer Use") == "Gemini Computer Use")
        #expect(ModelChoice.providerAfterChatGPTOff(previous: "gone") == "Gemini")
    }
}
