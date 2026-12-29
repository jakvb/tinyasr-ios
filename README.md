# TinyVoice

An independent iPhone app and dictation keyboard built with [TinyASR](https://github.com/dkaraush/tinyasr). Dictate in English or Croatian offline. Use the app to see live text or switch keyboards to insert a finished transcript in another app.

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

## Dictate

- **In the app** choose a language and tap Record. Stop to finalize, then copy the text before closing.
- **In another app** add TinyASR under Settings → General → Keyboard → Keyboards → Add New Keyboard. Open TinyASR, select the language and tap Start Keyboard Mode. In a text field, hold the globe key, choose TinyASR and tap the lower-right mic. Wait for Listening, speak and tap Stop to insert.
- **Always Ready** removes the default five-minute limit. Enable it before starting Keyboard Mode. The preference persists. The recording session must be restarted after interruptions or if iOS terminates the app.

The keyboard includes basic lowercase keys and editing controls. Some apps and secure fields disable third-party keyboards. Apple's own dictation button is unchanged.

## Microphone and privacy

Keyboard Mode keeps the microphone active in the background, including between dictations. This uses battery and shows the iOS microphone indicator. Idle audio is discarded. Tap End Keyboard Mode in the app to turn it off.

The extension and app exchange commands and a short-lived transcript through a device-only keychain item. The extension deletes the transcript after retrieval. The app also requests deletion after 12 seconds or when a session ends. A crash or device lock can delay cleanup until the next session. The extension requests Full Access as an option. Try without it first. That permission also grants network capability. The keyboard contains no networking or clipboard code. The standalone app writes to the system clipboard only when you tap Copy.

## Tests

After setup, run `./test.sh`. It checks session timing, the audio gate, model loading, gain limits and transcript updates on the Mac, then builds both iOS targets without signing.

For a device check, dictate in a blank note, leave the app in the background for more than five minutes with Always Ready enabled and dictate again. Confirm that Stop inserts the new sentence once. End Keyboard Mode and check that the microphone indicator goes away. The automated tests do not cover keyboard switching or text insertion.

## License

Apache 2.0. The [upstream library and models](https://github.com/dkaraush/tinyasr/tree/c2e03f26442ab2e4b9e14c3919a85eede2f86d84) are also distributed under Apache 2.0. This is a community project.
