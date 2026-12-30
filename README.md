# TinyASR for iOS — Offline dictation keyboard

TinyASR is an open-source AI dictation keyboard for iPhone. See words appear as you speak, in the active text field or in the app. [TinyASR](https://github.com/dkaraush/tinyasr) processes speech entirely on your phone, so you can dictate offline without a subscription or API key.

[Watch the 6.4-second demo with sound](docs/dictation.mp4) · [Build on a Mac](#build-on-a-mac) · [Set up the keyboard](#set-up-the-keyboard) · [Privacy](#microphone-and-privacy)

## What’s new in v1.5

- **Real-time dictation.** The keyboard updates your text as you speak. Early guesses can change as TinyASR hears more of the sentence. Tap **Stop** to finalize it. You can also follow the live preview above the keys.
- **Reconnection fixes.** The app starts the mic before loading the speech model, so you can switch apps sooner. It retries brief connection failures and tries to resume after audio interruptions when iOS allows it.

If you force-close TinyASR, reopen it and wait for **Ready to dictate**. If iOS switched back to Apple’s keyboard, hold the globe key and select **TinyASR** again.

## Apple Dictation vs. TinyASR

[![Apple Dictation heard “Reverse” and “pool” where TinyASR heard “Rebase” and “pull request”. Watch the comparison with sound.](docs/dictation.gif)](docs/dictation.mp4)

| Keyboard | What it typed |
| --- | --- |
| Apple Dictation | **Reverse** the feature branch before merging the **pool** |
| TinyASR | **Rebase** the feature branch before merging the **pull request.** |

I played the same synthetic voice recording twice through a Mac speaker. Each English keyboard entered text into the same Settings search field on an iPhone 14 Pro. The video uses screenshots from those two v1.4 runs. It shows the final transcripts, before v1.5 added live updates.

I chose this sentence because it showed a clear difference in an [earlier test](#how-the-24-clip-test-worked). Only this sentence was retested with both keyboards.

## Build on a Mac

This is a community project distributed as source code. The Xcode project is called **TinyVoice**. On your iPhone, look for **TinyASR**.

You’ll need a physical iPhone running iOS 17 or newer, a Mac with Xcode 16 or newer, an Apple signing team, Git with sparse checkout support, and Rust with edition 2024 support. The included build script targets a physical iPhone.

1. **Prepare the speech engine.** In Terminal, run the following commands.

   ```sh
   git clone https://github.com/kapunakap/tinyasr-ios.git
   cd tinyasr-ios
   rustup target add aarch64-apple-ios
   ./prepare.sh
   ```

   The first build needs internet access. The script fetches a pinned version of TinyASR, compiles the Rust library and unpacks the voice activity detector. Language models are **not** bundled in the app: the app downloads the selected pack (~30–39 MB) from Hugging Face on first use, so the app binary stays small while all 94 languages and script variants from the official TinyASR models remain selectable. Every downloaded pack is verified against the SHA-256 from the official TinyASR manifest before it is unpacked or loaded. The official `en-fa` pack is not in the picker because English is covered by `en-es-it-pt` and Persian by the dedicated `fa` pack.

2. **Configure signing.** Create `Local.xcconfig` next to [Config.xcconfig](Config.xcconfig). Replace the examples with a unique bundle ID and your Apple team ID. Git ignores this file.

   ```xcconfig
   APP_ID = com.example.myuniquevoiceapp
   DEVELOPMENT_TEAM = YOUR_TEAM_ID
   ```

3. **Install on your iPhone.** Open `TinyVoice.xcodeproj` in Xcode. Select the **TinyVoice** scheme, choose your connected iPhone and click **Run**. Xcode signs the app and keyboard together. The keyboard’s bundle ID ends in `.dictate`.

## Set up the keyboard

1. Open **TinyASR**, allow microphone access and choose your language (tap the **Language** row, search or scroll, tap a language). The app downloads that language pack once and caches it in Application Support; after that the language works offline. Switching to another language with a different pack downloads that pack the same way.
2. Go to **Settings → General → Keyboard → Keyboards → Add New Keyboard** and choose **TinyASR**.
3. Open a blank note. Hold the globe key and select **TinyASR**.
4. Tap the mic at the bottom right of the TinyASR keyboard. Start speaking when you see **Listening…**. Tap **Stop** when you’re done.

The mic on Apple’s keyboard still starts Apple Dictation. Some apps and secure fields disable third-party keyboards.

To dictate inside the app, tap **Dictate note**. Tap **Stop** to finish, then **Copy** to keep the text. Switching apps ends the current note.

## Supported languages

All languages and script variants in the official TinyASR model collection are listed in the app (94 entries), including:

- English, Spanish, Italian, Portuguese, French, German, Dutch, Swedish, Norwegian Bokmål/Nynorsk, Danish, Icelandic, Afrikaans
- Polish, Czech, Slovak, Hungarian, Finnish, Estonian, Lithuanian, Latvian, Romanian, Albanian, Slovenian, Croatian, Serbian (Cyrillic and Latin), Bosnian, Bulgarian, Macedonian
- Russian, Ukrainian, Belarusian, Greek, Turkish, Azerbaijani, Kazakh, Kyrgyz, Uzbek (Latin/Cyrillic), Turkmen, Tatar, Bashkir, Tajik, Mongolian
- Arabic (standard plus Egyptian, Levantine, Gulf, Iraqi, Maghrebi, Algerian, Tunisian, Libyan, Sudanese, Yemeni, Mauritanian), Hebrew, Persian, Urdu, Hindi, Marathi, Punjabi, Gujarati, Bengali, Assamese, Odia, Sinhala, Tamil, Telugu, Kannada, Malayalam
- Indonesian, Malay, Vietnamese, Thai, Lao, Khmer, Burmese, Amharic, Georgian, Armenian, Kurdish (Kurmanji/Sorani), Chinese (Simplified/Traditional), Cantonese, Japanese (Kanji/Kana plus Hiragana/Katakana variants), Korean

## Microphone and privacy

**The microphone is active only while you are dictating** — from tapping the mic on the TinyASR keyboard (or **Dictate note**) until you tap **Stop**, cancel, or the keyboard sends no heartbeat. While idle, no audio is captured and the iOS microphone indicator is off.

To let the keyboard start dictation without opening the app, the app keeps a silent audio session playing in the background. This keeps the app reachable but uses a little battery; **Pause** stops it completely. The app remembers the pause choice until you tap **Resume**.

- **Stop** finishes the current dictation and turns the microphone off.
- **Pause** stops the background audio keep-alive and turns off listening. The app remembers this choice until you tap **Resume**.
- If the keyboard says **Open TinyASR to start the mic**, open the app. Tap **Resume** if you paused, or **Reconnect** if the automatic retries failed.

The app and keyboard exchange commands, live previews and temporary transcripts through a device-only keychain group. The keyboard requests deletion after reading a result. The app also requests deletion after 12 seconds or when a session ends. A crash or device lock can delay cleanup.

The keyboard supports **Allow Full Access**, which grants network capability. The keyboard code uses neither the network nor the clipboard. The app writes to the clipboard when you tap **Copy**. The containing app uses the network only to download the selected language model from Hugging Face; recognition and microphone audio stay on the phone.

## How the 24-clip test worked

Before making the demo, I ran 24 synthetic English clips through Apple’s [DictationTranscriber](https://developer.apple.com/documentation/speech/dictationtranscriber) API and the TinyASR streaming decoder on the same iPhone 14 Pro. Both engines read the same WAV files directly. The keyboard demo above uses a different voice and live microphone input.

| Result | Clips |
| --- | ---: |
| Fewer word edits with TinyASR | 7 |
| Fewer word edits with Apple | 3 |
| Same number of word edits | 14 |

I counted word substitutions, insertions and deletions against the intended sentence. I ignored case and most punctuation and treated common number, unit and contraction variants as equivalent. A tie can include two incorrect transcripts.

The clips used one synthetic US English voice and deliberately difficult phrases. These results describe that small set only. Accuracy may vary with your voice, language and recording conditions.

## Development and testing

Run `./test.sh` after `./prepare.sh`. It downloads one test pack (`pl-cs-sk`), checks the language catalog, microphone gating, model loading, gain limits and transcript updates on the Mac, then builds both iOS targets without signing.

The v1.5 keyboard extension passed cross-app tests in the iPhone 14 Pro simulator on iOS 26.5. Text appeared in Settings search before Stop, including after five minutes in the background. The tests also covered Pause, Resume and reconnecting after reopening the app. These changes still need verification on a physical iPhone.

For a device check, dictate into a blank note. Leave TinyASR in the background for more than five minutes and dictate again. Check that words appear before you hit Stop, that revisions replace earlier words, and that each sentence appears once. Tap **Pause**, reopen the app and check that the mic stays off until you tap **Resume**.

## License

[Apache 2.0](LICENSE). The [upstream library and models](https://github.com/dkaraush/tinyasr/tree/c2e03f26442ab2e4b9e14c3919a85eede2f86d84) also use Apache 2.0.
