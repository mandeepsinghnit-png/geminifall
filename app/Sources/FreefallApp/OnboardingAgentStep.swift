import FreefallClient
import FreefallCore
import SwiftUI

/// Where a pasted key is: not checked yet, being checked, or the answer.
enum KeyCheckPhase: Equatable {
    case idle, checking
    case done(KeyCheck.Verdict)
}

/// Step 1, Connect Gemini: pick Gemini Planner or Gemini Computer Use, paste a
/// Gemini API key (verified with Google AI Studio and stored in the login
/// Keychain), optionally pick a preset model, or try the scripted Demo model.
extension OnboardingView {
    static let manualProviders: [(value: String, title: String)] = [
        ("Gemini", "Gemini Planner"),
        ("Gemini Computer Use", "Gemini Computer Use"),
    ]

    var chosen: BrainLaunch.Provider { BrainLaunch.provider(named: state.provider) }
    var hasKey: Bool { chosen.keyAccount.map { state.keyIsSaved($0) } ?? true }

    /// Who receives data with this provider, from the same rule as the
    /// disclosure (Live off, as it is during setup).
    func dataLine(_ provider: String) -> String {
        let model = provider == state.provider ? state.model : BrainLaunch.provider(named: provider).defaultModel
        let r = Disclosure.recipients(provider: provider, model: model, liveProvider: nil,
                                      openAIKey: false,
                                      localBaseURL: state.localBaseURL, voiceLocal: state.voiceStaysLocal)
        return r.isEmpty ? "Data stays on this Mac" : "Data goes to \(Disclosure.list(r))"
    }

    func pick(_ name: String) {
        let before = state.provider
        state.chooseModel(name)  // restarts a running brain (Run onboarding again)
        if state.provider != before {
            keyDraft = KeychainDraft()
            keyCheck = .idle
        }
    }

    /// Under the Demo model.
    static let demoLine = "Demo runs on this Mac and never acts. It shows a plan and where it would act. Connect Gemini to get real work done."

    @ViewBuilder var agentStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            geminiSetupCard
            geminiLiveCallout
            if state.provider == "Demo" {
                HStack(spacing: 10) {
                    OBStatusTag(on: true, onText: "Demo model")
                    Text(Self.demoLine).font(.callout).foregroundStyle(OB.ink2).fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Button("Just looking? Use the Demo model") { pick("Demo") }
                    .buttonStyle(OBTextButton(accent: true))
                    .obControl("Just looking? Use the Demo model", hint: "A scripted model with no key and no network, for a first look")
            }
        }
    }

    // MARK: Gemini configuration

    @ViewBuilder var geminiSetupCard: some View {
        let activeProvider = Self.manualProviders.contains(where: { $0.value == state.provider })
            ? state.provider : "Gemini"
        VStack(alignment: .leading, spacing: 12) {
            OBSegments(label: "Gemini mode", options: Self.manualProviders,
                       selection: Binding(get: { activeProvider }, set: { pick($0) }))
            Text(activeProvider == "Gemini Computer Use"
                 ? "Uses Google's native Computer Use tool for desktop actions (click, type, drag, scroll)."
                 : "Streams actions line-by-line from Gemini Flash or Gemini 4 for low-latency screen control.")
                .font(.callout).foregroundStyle(OB.ink2).fixedSize(horizontal: false, vertical: true)
            if Self.manualProviders.contains(where: { $0.value == state.provider }) {
                keyRow
                modelRow
                presetRow
                Text(dataLine(state.provider)).font(.system(.callout, weight: .semibold)).foregroundStyle(OB.ink)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(OB.card))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(OB.line, lineWidth: 1))
    }

    @ViewBuilder var geminiLiveCallout: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 18))
                .foregroundStyle(OB.accentText)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Gemini Live included").font(.system(.callout, weight: .semibold)).foregroundStyle(OB.ink)
                Text("Toggle Live in the menu bar anytime for continuous real-time voice + screen sessions (\(state.liveProvider.replacingOccurrences(of: "gemini-live:", with: ""))). Uses your same Gemini API key.")
                    .font(.callout).foregroundStyle(OB.ink2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(OB.cardOn))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder var keyRow: some View {
        if let account = chosen.keyAccount {
            HStack(spacing: 10) {
                if hasKey && !keyDraft.replacing {
                    OBStatusTag(on: true, onText: keyCheck == .done(.notVerified) ? "Key saved, not verified" : "Gemini key saved in Keychain")
                    Button("Replace") { keyDraft.beginReplacement(); keyCheck = .idle }.buttonStyle(OBTextButton(accent: true))
                        .obControl("Replace key", hint: "Paste a new Gemini API key")
                } else {
                    Group {
                        if isStatic {
                            OBFieldLook(text: "Paste your Gemini API key", placeholder: true)
                        } else {
                            SecureField("Paste your Gemini API key", text: $keyDraft.value)
                                .textFieldStyle(.roundedBorder).font(.body)
                                .onSubmit(checkAndSaveKey)
                        }
                    }
                    .obControl("Gemini API key", hint: "Checked with Google AI Studio, then saved to the login Keychain, never to a file. Return does this.")
                    Button(keyCheck == .checking ? "Checking" : "Check and save", action: checkAndSaveKey)
                        .buttonStyle(OBSecondaryButton())
                        .disabled(!keyDraft.canSave || keyCheck == .checking)
                        .obControl("Check and save key", hint: "Asks Google AI Studio whether the key works (a free request, no screenshot), then saves it to the login Keychain")
                }
            }
            if case .done(let verdict) = keyCheck {
                HStack(spacing: 10) {
                    Label(verdict.message, systemImage: verdict.saves ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .font(.callout).foregroundStyle(verdict.saves ? OB.ok : OB.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .obLabel(verdict.message)
                    if (verdict == .unreachable || verdict == .refused) && keyDraft.canSave {
                        Button("Save without checking") {
                            saveKey()
                            if hasKey { keyCheck = .done(.notVerified) }
                        }
                        .buttonStyle(OBTextButton(accent: true))
                        .obControl("Save without checking", hint: "Saves the key to the login Keychain without checking Google AI Studio")
                    }
                }
            }
            if keyDraft.saveFailed {
                Label("Could not save to Keychain. Try again.", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout).foregroundStyle(OB.ink)
            }
            Text("Get a free or paid key at \(chosen.keyHint). Stored as \(account) in your login Keychain.")
                .font(.callout).foregroundStyle(OB.ink2)
        }
    }

    var modelRow: some View {
        HStack(spacing: 10) {
            Text("Model").font(.system(.callout, weight: .semibold)).foregroundStyle(OB.ink2)
            Group {
                if isStatic {
                    OBFieldLook(text: state.model, mono: true).frame(width: 240)
                } else {
                    TextField("Model", text: $state.model).font(.system(.body, design: .monospaced))
                        .textFieldStyle(.roundedBorder).frame(width: 240)
                        .onSubmit { state.applyBrainSettings() }
                }
            }
            .obControl("Model name", hint: "The Gemini model id. The default is fine.")
        }
    }

    @ViewBuilder var presetRow: some View {
        let presets = BrainLaunch.modelPresets(for: state.provider)
        if !presets.isEmpty {
            HStack(spacing: 6) {
                Text("Presets").font(.caption).foregroundStyle(OB.ink2)
                ForEach(presets, id: \.id) { preset in
                    let selected = state.model == preset.id
                    Button(preset.label) {
                        state.model = preset.id
                        state.applyBrainSettings()
                    }
                    .buttonStyle(OBTextButton(accent: selected))
                    .obControl("Use \(preset.label)", hint: "Sets the Gemini model to \(preset.id)")
                }
            }
        }
    }

    /// Asks Google AI Studio whether the key works (one free request, no
    /// screenshot), then saves it. A refused key is not saved; with no answer
    /// the user may save it anyway.
    func checkAndSaveKey() {
        guard chosen.keyAccount != nil, keyDraft.canSave, keyCheck != .checking else { return }
        let provider = chosen.name, key = keyDraft.value
        keyCheck = .checking
        Task { @MainActor in
            let base = KeyCheck.vendor(provider: provider).flatMap { state.brainBaseURL(vendor: $0) }
            let cleartext = ProcessInfo.processInfo.environment["FREEFALL_ALLOW_CLEARTEXT_BASE_URL"] == "1"
            let verdict = await KeyCheck.check(provider: provider, key: key, baseURL: base, allowCleartext: cleartext,
                                               send: Self.send)
            guard state.provider == provider, keyDraft.value == key else { return }
            keyCheck = .done(verdict)
            if verdict.saves { saveKey() }
        }
    }

    func saveKey() {
        guard let account = chosen.keyAccount else { return }
        if keyDraft.save(using: { KeychainStore.save($0, account: account) }) {
            state.keySaved(account: account)
        }
    }

    /// The key check's network: an ephemeral session (no cookies, no cache).
    static func send(_ request: URLRequest) async -> Int? {
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        guard let (_, response) = try? await session.data(for: request) else { return nil }
        return (response as? HTTPURLResponse)?.statusCode
    }
}
