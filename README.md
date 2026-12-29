# TinyVoice

An independent iPhone app and keyboard for offline dictation in English and Croatian, powered by [TinyASR](https://github.com/dkaraush/tinyasr). The app appears on your iPhone as **TinyASR**.

**In v1.4, opening TinyASR starts the microphone automatically** once you grant permission. There’s no five-minute cutoff. The mic stays active in the background until you pause it or iOS interrupts the session.

## Apple Dictation vs. TinyASR

I played the same recording through a Mac speaker twice, once for each English keyboard in the Settings search field on an iPhone 14 Pro.

| Keyboard | What it typed |
| --- | --- |
| Apple Dictation | **Reverse** the feature branch before merging the **pool** |
| TinyASR | **Rebase** the feature branch before merging the **pull request.** |

[![6.4-second preview comparing the two keyboard transcripts](docs/dictation.gif)](docs/dictation.mp4)

[Watch with sound · MP4 · 6.4 seconds](docs/dictation.mp4)

The video pairs the same synthetic voice recording with screenshots from each run. I picked this sentence from an earlier 24-clip comparison using Apple’s DictationTranscriber API and TinyASR. This demo shows one sentence on the actual keyboards. Results can vary with the voice and recording conditions.

## Dictate with the keyboard

1. After [installing the app](#build-on-a-mac), open TinyASR, allow microphone access and choose **English** or **Hrvatski**.
2. In **Settings → General → Keyboard → Keyboards → Add New Keyboard**, add **TinyASR**. You only need to do this once.
3. In a text field, hold the globe key and select **TinyASR**.
4. Tap the **mic** at the bottom right of the TinyASR keyboard. When it says **Listening…**, speak. Tap **Stop** to insert the text.

The mic on Apple’s keyboard still uses Apple Dictation. Some apps and secure text fields disable third-party keyboards.

### Pause or reconnect

- **Pause** turns off the mic. TinyASR remembers this choice even if you close the app. Tap **Resume** to turn it back on.
- If the keyboard says **Open TinyASR to reconnect**, open the app. If needed, tap **Reconnect** or **Resume**. When you see **Ready to dictate**, switch back to your text field.
- If the keyboard reports **No speech detected**, tap the mic to try again.

### Dictate a note in the app

Tap **Dictate note** to see live text. Tap **Stop** to finish or switch apps to end the note. Copy the text before closing TinyASR. **Stop** ends the current dictation. Use **Pause** to turn off the microphone.

## Microphone and privacy

Keeping the microphone ready uses battery and shows the iOS microphone indicator. TinyASR discards idle audio and processes speech on the phone. The app writes to the clipboard only when you tap **Copy**.

The keyboard and app use a device-only keychain group for commands and temporary transcripts. The keyboard requests deletion after reading a result. The app also requests deletion after 12 seconds or when the session ends. A crash or device lock can delay cleanup.

The keyboard supports **Allow Full Access**, which grants network capability. Its code does not use the network or clipboard.

## Build on a Mac

You need Xcode 16 or newer, a signing team, Git with sparse checkout support, Rust with edition 2024 support and a physical iPhone running iOS 17 or newer.

```sh
git clone https://github.com/kapunakap/tinyasr-ios.git
cd tinyasr-ios
rustup target add aarch64-apple-ios
./prepare.sh
```

The script fetches a pinned TinyASR revision, builds the Rust static library and unpacks the two language packs and voice activity detector. These files are ignored by Git. The first build needs internet access. The app runs offline.

Create a file named `Local.xcconfig` next to `Config.xcconfig` and replace both example values.

```xcconfig
APP_ID = com.example.myuniquevoiceapp
DEVELOPMENT_TEAM = YOUR_TEAM_ID
```

Open `TinyVoice.xcodeproj`, select the **TinyVoice** scheme and run it on your iPhone. Both targets use automatic signing and share a keychain access group derived from the app ID. The extension adds the suffix `.dictate`. The bundled static library is for physical devices.

## Tests

After setup, run `./test.sh` on your Mac. It checks the microphone gate, English and Croatian model loading, gain limits and transcript updates. It also builds the app and extension without signing.

To check the keyboard on a device, dictate in a blank note. Leave TinyASR in the background for more than five minutes, then dictate another sentence. Check that each sentence appears once. Open TinyASR, tap **Pause** and confirm the mic turns off. Reopen the app to check that it stays paused until you tap **Resume**.

## License

Apache 2.0. The [upstream library and models](https://github.com/dkaraush/tinyasr/tree/c2e03f26442ab2e4b9e14c3919a85eede2f86d84) are also distributed under Apache 2.0. This is a community project.
