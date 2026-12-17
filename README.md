# GeminiFall

**Gemini-powered voice and screen agent for macOS**, built on [Freefall](https://github.com/walidboulanouar/freefall) (MIT).

Talk or type, and Gemini sees your screen, plans actions line-by-line, and operates your Mac safely in **Dry-run**, **Background**, **Drive**, or **Guide** mode — powered end-to-end by **one `GEMINI_API_KEY`**.

## What GeminiFall includes

All three Google Gemini desktop-agent engines in one native macOS menu-bar app (`GeminiFall.app`, bundle ID `com.geminifall.app`):

| Engine | Provider spec | Default model | Best for |
| --- | --- | --- | --- |
| **Gemini Planner** | `gemini:<model>` | `gemini-3.8-flash` | Fast line-by-line streaming control (`gemini-3.8-flash`, `gemini-4-hydrogen`, `gemini-3.5-flash-lite`, `gemini-4-carbon`) |
| **Gemini Computer Use** | `gemini-computer-use:<model>` | `gemini-4-neon` | Native Google `computerUse` desktop actions (`gemini-4-neon`, `gemini-3.8-flash`, `gemini-3.5-flash-lite`) |
| **Gemini Live** | `gemini-live:<model>` | `gemini-4-live` | Always-on real-time voice + screen conversation (`gemini-4-live`, `gemini-3.8-live`) |
| **Gemini Safety Checker** | `structured:gemini:<model>` | `gemini-3.5-flash-lite` | Fast risk & confirmation checks (automatically falls back to offline `local` checker when no key is set) |
| **Gemini Push-to-Talk STT** | `gemini:<model>` | `gemini-3.5-flash-lite` | Voice transcription using your same `GEMINI_API_KEY` (or switch to on-device Parakeet / Whisper in Settings > Voice) |

No OpenAI, Anthropic, or OpenRouter keys are required.

---

## Build & Run on your Mac (60 seconds)

Requirements: **macOS 14+**, **Command Line Tools** (`xcode-select --install`, no full Xcode needed), and **Python 3.11+** (or `uv`).

```bash
# 1. Build the Python brain (.venv) and GeminiFall.app with its Gemini icon
make app

# 2. Launch GeminiFall
make open
```

> **Tip:** Run `make app-stable` instead of `make app` to sign with a local certificate so macOS preserves your Accessibility / Screen Recording / Microphone permissions across rebuilds.

### First-run onboarding
1. **Connect Gemini**: Pick **Gemini Planner** or **Gemini Computer Use**, paste your Gemini API key from [aistudio.google.com/apikey](https://aistudio.google.com/apikey) (verified with a free `/models` request and stored in your macOS login Keychain under service `com.geminifall.app`), or click **Use the Demo model** for an offline dry-run preview.
2. **Privacy disclosure**: Choose whole screen or **Private mode** (single app only).
3. **Permissions**: Grant **Accessibility**, **Screen Recording**, and **Microphone** via the guided System Settings links.
4. **Talk to Gemini**: Hold your push-to-talk shortcut (default `⌃Space`) from any app, type in the menu-bar popover, or toggle **Gemini Live** on for hands-free real-time voice + screen control.

---

## Build a standalone `.dmg` installer (Apple Silicon)

To create a self-contained `dist/GeminiFall.dmg` that bundles an isolated Python runtime + brain inside `GeminiFall.app` (no Python or Command Line Tools needed on the target Mac):

```bash
make dmg
make dmg-check
```

Or push this repository to GitHub and run the **Build GeminiFall for macOS** workflow (`.github/workflows/build-macos.yml`) to download `GeminiFall.dmg` directly from GitHub Actions artifacts.

---

## CLI usage

Both `geminifall` and `freefall` CLI commands are installed in `.venv/bin`:

```bash
export GEMINI_API_KEY="your-key-here"

# Check macOS permissions, Gemini key, and model connectivity
make doctor

# Safe dry-run in the terminal (plans steps, clicks nothing)
.venv/bin/geminifall run --dry-run --text "search for weather in Safari"

# Use Gemini Computer Use mode
.venv/bin/geminifall run --dry-run --provider gemini-computer-use:gemini-4-neon --text "open System Settings"

# Run the local Gemini brain server manually
make brain
```

---

## Safety & Isolation

- **Isolated state**: GeminiFall stores its data in `~/.geminifall`, app support files in `~/Library/Application Support/GeminiFall`, logs in `~/Library/Logs/GeminiFall/brain.log`, and Keychain entries under `com.geminifall.app` — never colliding with an existing Freefall install.
- **Always-on kill switch**: Press **`Esc` twice** within 1 second in any mode to stop immediately. Moving the mouse or typing in Drive mode takes back control at once.
- **Confirmations**: High-risk actions (sending, deleting, paying, credentials) show a countdown confirmation pill before acting.

---

## Attribution & License

Built on [walidboulanouar/freefall](https://github.com/walidboulanouar/freefall), licensed under the MIT License. See [LICENSE](LICENSE).
