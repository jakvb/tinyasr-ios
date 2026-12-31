# TinyASR for iOS — offline multilingual dictation keyboard

TinyASR is an open-source AI dictation keyboard for iPhone. Words appear as you speak, in the active text field or in the app. [TinyASR](https://github.com/dkaraush/tinyasr) processes speech entirely on your phone, so you can dictate offline without a subscription or API key.

This fork (`jakvb/tinyasr-ios`) is based on [`kapunakap/tinyasr-ios`](https://github.com/kapunakap/tinyasr-ios) and adds every language from the official TinyASR model collection, on-demand model downloads with SHA-256 verification, and a microphone that is active only while you are actually dictating.

[Watch the 6.4-second demo with sound](docs/dictation.mp4) · [Build on a Mac](#build-on-a-mac) · [Set up the keyboard](#set-up-the-keyboard) · [Languages](#supported-languages) · [Privacy](#microphone-and-privacy) · [Security](#security)

## What this fork adds

- **All 94 languages and script variants** from the official TinyASR models (37 language packs), selectable in the app with a searchable picker. The default follows the iPhone language. See [Supported languages](#supported-languages).
- **On-demand model download.** Language packs are not bundled in the app. Picking a language downloads its pack (roughly 30–39 MB) once from Hugging Face, stores it in Application Support and works offline from then on. Switching to a language in another pack downloads that pack the same way.
- **SHA-256 integrity check.** Every downloaded pack is verified against the hash from the official TinyASR manifest before it is unpacked or loaded. A corrupted or modified download is rejected.
- **Microphone only while dictating.** The mic is turned on when you tap the mic key on the TinyASR keyboard (or **Dictate note**) and turned off when you tap **Stop**, cancel, or the keyboard stops sending its heartbeat. While idle, no audio is captured and the iOS microphone indicator is off. A silent background audio session keeps the app reachable from the keyboard; **Pause** stops it completely.
- **Shared Xcode scheme and SDK-relative Foundation reference**, so `xcodebuild -scheme TinyVoice` works from the command line and across Xcode SDK versions.
- **Updated tests and prepare script** for the multilingual setup: `prepare.sh` only unpacks the VAD; `test.sh` downloads one `pl-cs-sk` test pack and checks the language catalog, hashes, mic gating, model loading, gain and transcript events.

From upstream v1.5:

- **Real-time dictation.** The keyboard updates your text as you speak. Early guesses can change as TinyASR hears more of the sentence. Tap **Stop** to finalize it. You can also follow the live preview above the keys.
- **Reconnection fixes.** The app retries brief connection failures and tries to resume after audio interruptions when iOS allows it.

If you force-close TinyASR, reopen it and wait for **Ready to dictate**. If iOS switched back to Apple’s keyboard, hold the globe key and select **TinyASR** again.

## Apple Dictation vs. TinyASR

[![Apple Dictation heard “Reverse” and “pool” where TinyASR heard “Rebase” and “pull request”. Watch the comparison with sound.](docs/dictation.gif)](docs/dictation.mp4)

| Keyboard | What it typed |
| --- | --- |
| Apple Dictation | **Reverse** the feature branch before merging the **pool** |
| TinyASR | **Rebase** the feature branch before merging the **pull request.** |

I played the same synthetic voice recording twice through a Mac speaker. Each English keyboard entered text into the same Settings search field on an iPhone 14 Pro. The video uses screenshots from those two v1.4 runs. It shows the final transcripts, before v1.5 added live updates.

I chose this sentence because it showed a clear difference in an [earlier test](#how-the-24-clip-test-worked). Only this sentence was retested with both keyboards.

## Requirements

- a physical iPhone running iOS 17 or newer (for a physical-device build);
- a Mac with Xcode 16 or newer and the iOS SDK/platform component;
- an Apple signing team: a free Apple ID (Personal Team) works, see [Installation lifetime](#installation-lifetime-and-altstore);
- Git with sparse checkout support;
- Rust with edition 2024 support (install through `rustup`, stable toolchain).

You do **not** need the iOS Simulator runtime or Xcode documentation downloads to build for your iPhone. If Xcode offers optional components, the iOS platform/SDK is enough; you can skip the simulator and documentation.

## Build on a Mac

This project is distributed as source code. The Xcode project is called **TinyVoice**. On your iPhone, the app and keyboard are called **TinyASR**.

1. **Get this fork and prepare the speech engine.**

   ```sh
   git clone https://github.com/jakvb/tinyasr-ios.git
   cd tinyasr-ios
   rustup target add aarch64-apple-ios
   ./prepare.sh
   ```

   The first run needs internet access. `prepare.sh` fetches the pinned upstream TinyASR Rust source, compiles `libtinyasr.a` for `aarch64-apple-ios` with `cargo build --offline`, copies `Bridge.h` and unpacks `vad.onnx` from the pinned Silero VAD. Expected outputs: `libtinyasr.a`, `Bridge.h`, `vad.onnx`.

   **Rust installed through Homebrew:** if `which -a cargo` shows `/opt/homebrew/bin/cargo` and the build fails with `can't find crate for std`, the Homebrew Rust is being used instead of the rustup toolchain that has the iOS target. Put the rustup toolchain first in `PATH`, for example:

   ```sh
   export PATH="$HOME/.rustup/toolchains/stable-aarch64-apple-darwin/bin:$PATH"
   hash -r
   which cargo rustc   # both should point into ~/.rustup/toolchains/...
   ```

   Add that `export` line to `~/.zshrc` to make it permanent. Note that symlinking Homebrew's `rustup` into `~/.cargo/bin` does not create working proxies; use the toolchain `bin` directory or a Rust installed through rustup itself.

2. **Configure signing.** Create `Local.xcconfig` next to [Config.xcconfig](Config.xcconfig). Git ignores this file. Use a unique bundle ID and your Apple Team ID (Xcode → Settings… → Accounts → your Apple ID → Team ID).

   ```xcconfig
   APP_ID = com.example.myuniquevoiceapp
   DEVELOPMENT_TEAM = YOUR_TEAM_ID
   ```

3. **Install on your iPhone.** Open `TinyVoice.xcodeproj` in Xcode. Select the **TinyVoice** scheme, choose your connected iPhone (not a simulator) and click **Run (⌘R)**. Xcode signs the app and keyboard together; the keyboard’s bundle ID ends in `.dictate`.

   On the iPhone enable **Settings → Privacy & Security → Developer Mode** when prompted, and trust the developer certificate under **Settings → General → VPN & Device Management** if needed.

## Set up the keyboard

1. Open **TinyASR**, allow microphone access when asked, and choose your language. Tap the **Language** row, search or scroll, and pick a language. The app downloads that language pack once (about 30–39 MB); wait for **Ready to dictate**.
2. Go to **Settings → General → Keyboard → Keyboards → Add New Keyboard** and choose **TinyASR**.
3. Tap **TinyASR** in the keyboard list and enable **Allow Full Access** (needed for the app and keyboard to share their keychain group).
4. Open a text field (for example in Notes, OpenCode or Conductor), hold the globe key and select **TinyASR**.
5. Tap the mic at the bottom right of the TinyASR keyboard. The microphone turns on and words start appearing when you see **Starting… / Listening…**. Tap **Stop** to finalize the text and turn the microphone off.

Notes:

- The mic key on Apple’s own keyboard still starts Apple Dictation; TinyASR does not replace it.
- Some apps and all secure text fields (`SecureField`, passwords, banking) disable third-party keyboards. If an app does not show third-party keyboards, or its composer does not accept one, use the fallback below.
- To dictate inside the TinyASR app instead, tap **Dictate note**. Tap **Stop** to finish, then **Copy** to put the text on the clipboard. Switching apps ends the current note.
- If the keyboard says **Open TinyASR to start the mic**, open the app and tap **Resume** (after a manual Pause) or **Reconnect**.

## Supported languages

The language picker lists **94 entries** covering all languages and script variants in the official TinyASR models. Selecting a language downloads the language pack that contains it; packs are about 30–39 MB compressed and are cached locally, so each pack is downloaded only once.

- **Europe:** English, Spanish, Italian, Portuguese, French, German, Dutch, Swedish, Norwegian Bokmål, Norwegian Nynorsk, Danish, Icelandic, Afrikaans, Polish, Czech, Slovak, Hungarian, Finnish, Estonian, Lithuanian, Latvian, Romanian, Albanian, Slovenian, Croatian, Serbian (Cyrillic and Latin), Bosnian, Bulgarian, Macedonian, Russian, Ukrainian, Belarusian, Greek.
- **Middle East, Central Asia and Caucasus:** Arabic (standard, Egyptian, Levantine, Gulf, Iraqi, Maghrebi, Algerian, Tunisian, Libyan, Sudanese, Yemeni, Mauritanian), Hebrew, Persian, Urdu, Turkish, Azerbaijani, Kazakh, Kyrgyz, Uzbek (Latin, Cyrillic, Latin-Russian), Turkmen, Tatar, Bashkir, Tajik, Mongolian, Georgian, Armenian, Kurdish (Kurmanji and Sorani).
- **South Asia:** Hindi (including Devanagari variant), Marathi (including Devanagari variant), Punjabi, Gujarati, Bengali, Assamese, Odia, Sinhala, Tamil, Telugu, Kannada, Malayalam.
- **East and Southeast Asia:** Indonesian, Malay, Vietnamese, Thai, Lao, Khmer, Burmese, Chinese (Simplified), Chinese (Traditional), Cantonese, Japanese (Kanji/Kana plus Hiragana and Katakana variants), Korean.
- **Africa:** Amharic.

The official `en-fa` pack is not in the picker because English is covered by `en-es-it-pt` and Persian by the dedicated `fa` pack. Language codes follow the official TinyASR model configs (for example `sk`, `cs`, `sr_latn`, `zh-Hant`, `no-Bokmål`, `ku-Kurmanji`, `uz-Cyrl`). Language support and accuracy vary by language; see the [TinyASR benchmark](https://dkaraush.github.io/tinyasr/benchmark.html).

## Microphone and privacy

**The microphone is active only while you are dictating** — from tapping the mic on the TinyASR keyboard (or **Dictate note**) until you tap **Stop**, cancel, or the keyboard sends no heartbeat. While idle, no audio is captured and the iOS microphone indicator is off.

To let the keyboard start dictation without opening the app, the app keeps a silent audio session playing in the background (a one-second silent loop at zero volume). This keeps the app reachable but uses a little battery; **Pause** stops it completely and the app remembers that choice until you tap **Resume**. Opening the app does not start microphone capture.

- **Stop** finishes the current dictation and turns the microphone off immediately.
- **Pause** stops the background audio keep-alive and listening. The app remembers this choice until you tap **Resume**.
- If the keyboard says **Open TinyASR to start the mic**, open the app. Tap **Resume** if you paused, or **Reconnect** if the automatic retries failed.

The app and keyboard exchange commands, live previews and temporary transcripts through a device-only keychain access group (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, not synced to iCloud). The keyboard requests deletion after reading a result. The app also deletes after 12 seconds or when a session ends. A crash or device lock can delay cleanup.

The keyboard declares **Allow Full Access**, which gives the keyboard extension network capability at the platform level. The keyboard code uses neither the network nor the clipboard. The containing app writes to the clipboard only when you tap **Copy**. The containing app uses the network only to download the selected language model from Hugging Face; recognition and audio processing stay on the phone. Speech audio is never uploaded or written to disk.

## Security

A static security review of this fork found no malware, analytics, telemetry, third-party SDKs, hard-coded secrets or API keys. The network endpoints are HTTPS only:

- the app downloads language packs from `https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models/<pack>.tzf.gz`;
- `prepare.sh` fetches the pinned upstream Rust source from GitHub and builds it offline;
- `test.sh` downloads one test pack from Hugging Face (development only).

Model downloads are verified against the SHA-256 of each compressed `.tzf.gz` from the official TinyASR manifest (`TinyLanguageCatalog.packSHA256`). A hash mismatch rejects the download before decompression or loading. Downloaded models are stored in `Application Support/TinyASR/Models`, excluded from iCloud backup.

Things to keep in mind:

- **Allow Full Access** grants the keyboard network capability even though the code does not use it. Review changes to the keyboard target before adding untrusted code.
- The app keeps a silent background audio session alive so the keyboard can start dictation; this is the trade-off for an in-keyboard mic without opening the app. Use **Pause** to stop it.
- `prepare.sh` compiles the pinned upstream TinyASR library from source (commit `c2e03f2` of `dkaraush/tinyasr`, Apache-2.0) and runs it on-device. The upstream C/Rust library was not independently fuzzed or audited here; model hash verification protects against substituted model files.
- `Recorder.swift` is unused legacy code still present in the app target (no network access).
- No compiled binaries or models are committed; `Local.xcconfig`, `Bridge.h`, `libtinyasr.a`, `vad.onnx`, `.tzf` files and build directories are git-ignored.

## Installation lifetime and AltStore

TinyASR is built and signed locally; it is not distributed through the App Store.

- **Free Apple ID (Xcode Run):** apps expire after **7 days**, with a limit of 3 sideloaded apps and 10 App IDs per week. After 7 days, connect the iPhone to the Mac and press **Run** in Xcode again. App data is preserved. The macOS/iOS documentation and simulator are not required.
- **Paid Apple Developer Program ($99/year):** development builds last **1 year** and the 3-app limit goes away; refresh once a year.
- **AltStore Classic (free account):** same 7-day expiry, but AltStore can automatically refresh apps in the background while its AltServer runs on a Mac/PC on the same Wi-Fi. Without AltServer/reachable Wi-Fi the app stops opening after 7 days until refreshed. AltStore PAL (EU) only installs notarized apps from its marketplace and cannot install this local unsigned build.
- **App Store:** the only way to install once and never re-sign. Requires a paid developer account, review and public distribution.

This fork currently signs the app and keyboard with a shared keychain access group, which works with Xcode signing. Sideloading through AltStore/free accounts can require an App Group instead and a packaged unsigned IPA; see the `rponnuru0518/tinyasr-ios` fork for that approach. There is no bundled `.ipa` or GitHub Actions workflow in this fork.

## How the 24-clip test worked

Before making the demo, I ran 24 synthetic English clips through Apple’s [DictationTranscriber](https://developer.apple.com/documentation/speech/dictationtranscriber) API and the TinyASR streaming decoder on the same iPhone 14 Pro. Both engines read the same WAV files directly. The keyboard demo above uses a different voice and live microphone input.

| Result | Clips |
| --- | ---: |
| Fewer word edits with TinyASR | 7 |
| Fewer word edits with Apple | 3 |
| Same number of word edits | 14 |

I counted word substitutions, insertions and deletions against the intended sentence. I ignored case and most punctuation and treated common number, unit and contraction variants as equivalent. A tie can include two incorrect transcripts.

The clips used one synthetic US English voice and deliberately difficult phrases. These results describe that small set only. Accuracy may vary with your voice, language and recording conditions.

## Project layout

| File | Purpose |
| --- | --- |
| `Voice.swift` | Containing app: language selector sheet, status, note dictation, copy, pause/resume |
| `LanguagePicker.swift` | Searchable language list with pack size / downloaded state |
| `TinyASRModels.swift` | 94-language catalog, 37 packs, pack sizes and SHA-256 hashes, default locale selection |
| `ModelStore.swift` | Downloads `.tzf.gz` from Hugging Face, verifies SHA-256, unpacks into Application Support |
| `KeyboardMode.swift` | Background service: silent audio keep-alive, on-demand mic capture, tinyasr session, keyboard bridge |
| `Keyboard.swift` | Keyboard extension UI and live preview via `textDocumentProxy` |
| `Decoder.swift` | tinyasr C API wrapper (16 kHz mono float, streaming events, gain) |
| `Shared.swift` | Keychain-group `Box` for keyboard ↔ app packets |
| `Session.swift` | Small `Gate` synchronization helper |
| `prepare.sh` | Builds `libtinyasr.a`, copies `Bridge.h`, unpacks `vad.onnx` |
| `test.sh` | Builds and runs command-line checks, then builds both iOS targets unsigned |

## Development and testing

Run `./test.sh` after `./prepare.sh`. It downloads one test pack (`pl-cs-sk`) into `.build/tests`, compiles and runs command-line checks (language catalog uniqueness and SHA-256 coverage, microphone gate, model loading for Slovak and Czech, gain limits, transcript events), then builds both iOS targets unsigned with `xcodebuild` for `generic/platform=iOS`. It does not need a simulator.

The upstream v1.5 keyboard extension passed cross-app tests in the iPhone 14 Pro simulator on iOS 26.5. The fork changes (multilingual catalog, on-demand model download with SHA-256 verification, and microphone-active-only-while-dictating with silent background keep-alive) were prepared outside Xcode and still need compilation and verification on a physical iPhone. If Xcode reports a build error, include the exact error text and Xcode version.

Device checklist:

1. Open TinyASR, allow the microphone, pick a language, wait for the pack download and **Ready to dictate**. Check the mic indicator is off.
2. Tap the mic on the TinyASR keyboard: the indicator turns on and the status changes to **Starting… / Listening…**; on **Stop** the indicator turns off and the text is inserted.
3. Dictate into a blank note, leave the app in the background for more than five minutes, then dictate again. Check that live words appear before Stop, revisions replace earlier words, and each sentence appears once.
4. Tap **Pause**, reopen the app and check that the mic stays off and the keyboard reports paused until you tap **Resume**.
5. Switch to another language with a different pack; check the download starts and the new language works offline afterwards.

## License

[Apache 2.0](LICENSE). The [upstream library and models](https://github.com/dkaraush/tinyasr/tree/c2e03f26442ab2e4b9e14c3919a85eede2f86d84) also use Apache 2.0. This fork keeps the upstream project’s attribution and license.
