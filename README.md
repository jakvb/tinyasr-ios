# TinyASR for iOS — Offline dictation keyboard

Turn speech into text in **English or Croatian** on your iPhone. Dictate into a text field with the custom keyboard, or watch a live transcript in the app. Speech recognition runs on the phone with [TinyASR](https://github.com/dkaraush/tinyasr). No account, API key or internet connection is needed to dictate.

[Watch the 6.4-second demo with sound](docs/dictation.mp4) · [Build on a Mac](#build-on-a-mac) · [Set up the keyboard](#set-up-the-keyboard) · [Privacy](#microphone-and-privacy)

## Apple Dictation vs. TinyASR

[![Apple Dictation heard “Reverse” and “pool” where TinyASR heard “Rebase” and “pull request”. Watch the comparison with sound.](docs/dictation.gif)](docs/dictation.mp4)

| Keyboard | What it typed |
| --- | --- |
| Apple Dictation | **Reverse** the feature branch before merging the **pool** |
| TinyASR | **Rebase** the feature branch before merging the **pull request.** |

I played the same synthetic voice recording twice through a Mac speaker. Each English keyboard entered text into the same Settings search field on an iPhone 14 Pro. The video pairs the recording with screenshots from those two runs.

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

   The first build needs internet access. The script fetches a pinned version of TinyASR, compiles the Rust library and unpacks both language packs and the voice activity detector.

2. **Configure signing.** Create `Local.xcconfig` next to [Config.xcconfig](Config.xcconfig). Replace the examples with a unique bundle ID and your Apple team ID. Git ignores this file.

   ```xcconfig
   APP_ID = com.example.myuniquevoiceapp
   DEVELOPMENT_TEAM = YOUR_TEAM_ID
   ```

3. **Install on your iPhone.** Open `TinyVoice.xcodeproj` in Xcode. Select the **TinyVoice** scheme, choose your connected iPhone and click **Run**. Xcode signs the app and keyboard together. The keyboard’s bundle ID ends in `.dictate`.

## Set up the keyboard

1. Open **TinyASR**, allow microphone access and select **English** or **Hrvatski**.
2. Go to **Settings → General → Keyboard → Keyboards → Add New Keyboard** and choose **TinyASR**.
3. Open a blank note. Hold the globe key and select **TinyASR**.
4. Tap the mic at the bottom right of the TinyASR keyboard. When it says **Listening…**, speak. Tap **Stop** to insert the text.

The mic on Apple’s keyboard still starts Apple Dictation. Some apps and secure fields disable third-party keyboards.

To dictate inside the app, tap **Dictate note**. Tap **Stop** to finish, then **Copy** to keep the text. Switching apps ends the current note.

## Microphone and privacy

**Opening TinyASR starts the microphone automatically** once you grant permission. In v1.4, the microphone stays active in the background between dictations with no five-minute cutoff. This uses battery and shows the iOS microphone indicator. TinyASR discards idle audio.

- **Stop** finishes the current dictation. The mic stays ready for the next one.
- **Pause** turns off the mic. The app remembers this choice until you tap **Resume**.
- **Open TinyASR to reconnect** means the keyboard can’t reach the app. Reopen TinyASR and tap **Reconnect** or **Resume** if needed. Return to your text field when you see **Ready to dictate**.

The app and keyboard exchange commands and temporary transcripts through a device-only keychain group. The keyboard requests deletion after reading a result. The app also requests deletion after 12 seconds or when a session ends. A crash or device lock can delay cleanup.

The keyboard supports **Allow Full Access**, which grants network capability. The keyboard code uses neither the network nor the clipboard. The app writes to the clipboard when you tap **Copy**.

## How the 24-clip test worked

Before making the demo, I ran 24 synthetic English clips through Apple’s [DictationTranscriber](https://developer.apple.com/documentation/speech/dictationtranscriber) API and the TinyASR streaming decoder on the same iPhone 14 Pro. Both engines read the same WAV files directly. The keyboard demo above uses a different voice and live microphone input.

| Result | Clips |
| --- | ---: |
| Fewer word edits with TinyASR | 7 |
| Fewer word edits with Apple | 3 |
| Same number of word edits | 14 |

I counted word substitutions, insertions and deletions against the intended sentence. I ignored case and most punctuation and treated common number, unit and contraction variants as equivalent. A tie can include two incorrect transcripts.

The clips used one synthetic US English voice and deliberately difficult phrases. These results describe that small set only. They don’t measure Croatian accuracy or predict which keyboard will work better for your voice.

## Development and testing

Run `./test.sh` after `./prepare.sh`. It checks microphone gating, model loading, gain limits and transcript updates on the Mac, then builds both iOS targets without signing.

For a device check, dictate into a blank note. Leave TinyASR in the background for more than five minutes and dictate again. Each sentence should appear once. Tap **Pause**, reopen the app and check that the mic stays off until you tap **Resume**.

## License

[Apache 2.0](LICENSE). The [upstream library and models](https://github.com/dkaraush/tinyasr/tree/c2e03f26442ab2e4b9e14c3919a85eede2f86d84) also use Apache 2.0.
