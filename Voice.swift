import AVFoundation
import SwiftUI
import UIKit

@main struct Voice: App {
  @StateObject private var mode = KeyboardMode()
  @AppStorage("language") private var lang = TinyLanguageCatalog.defaultCode
  @AppStorage("micPaused") private var paused = false
  @Environment(\.scenePhase) private var phase
  @State private var clearing = false
  @State private var copied = false
  @State private var showingLanguages = false

  private var selected: TinyLanguage { TinyLanguageCatalog.language(lang) }

  @MainActor private func connect() async {
    guard !paused, UIApplication.shared.applicationState == .active else { return }
    await mode.begin(lang)
  }

  private var languageLocked: Bool {
    mode.recording || mode.finishing || !mode.current.isEmpty || (mode.active && !mode.ready)
  }

  var body: some Scene {
    WindowGroup {
      VStack(spacing: 16) {
        HStack {
          Text("TinyASR").font(.largeTitle.bold())
          Spacer()
          Button {
            paused = mode.active
            if paused { mode.disable() } else { Task { await connect() } }
          } label: {
            Label(
              mode.active ? "Pause" : paused ? "Resume" : "Reconnect",
              systemImage: mode.active ? "pause.fill" : "mic.fill"
            )
          }.disabled(mode.recording || mode.finishing).buttonStyle(.bordered).tint(.teal)
        }
        Button {
          showingLanguages = true
        } label: {
          HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
              Text("Language").font(.caption).foregroundStyle(.secondary)
              Text(selected.nativeName).font(.headline).foregroundStyle(.primary)
            }
            Spacer(minLength: 8)
            if selected.englishName != selected.nativeName {
              Text(selected.englishName).font(.subheadline).foregroundStyle(.secondary)
            }
            Image(systemName: "chevron.up.chevron.down")
              .font(.footnote).foregroundStyle(.secondary)
          }
          .padding(.horizontal, 14).padding(.vertical, 10)
          .background(Color(UIColor.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain).disabled(languageLocked)
        .sheet(isPresented: $showingLanguages) {
          LanguagePickerView(selectedCode: $lang)
        }
        HStack {
          Circle().fill(mode.ready ? Color.teal : .secondary).frame(width: 9, height: 9)
          Text(paused ? "Mic paused" : mode.ready ? "Ready to dictate" : mode.note).font(
            .subheadline.bold()
          )
          Spacer()
        }
        if mode.active {
          Text(
            "Tap the mic on your TinyASR keyboard. The mic is active only while you dictate; the app keeps a silent audio session so the keyboard can start it. The selected language downloads once (about 30–40 MB) and then works offline."
          )
          .font(.footnote).foregroundStyle(.secondary).frame(
            maxWidth: .infinity, alignment: .leading)
        }
        ScrollViewReader { scroll in
          ScrollView {
            Text(mode.text.isEmpty ? "Or dictate a note here." : mode.text)
              .font(.title3).foregroundStyle(mode.text.isEmpty ? Color.secondary : .primary)
              .textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
            Color.clear.frame(height: 1).id("end")
          }.onChange(of: mode.text) { _, _ in
            copied = false
            scroll.scrollTo("end")
          }
        }.padding().background(.quaternary, in: RoundedRectangle(cornerRadius: 18))
        HStack {
          Button("Clear", systemImage: "trash", role: .destructive) { clearing = true }
          Spacer()
          Button(copied ? "Copied" : "Copy", systemImage: "doc.on.doc") {
            UIPasteboard.general.string = mode.text
            copied = true
          }
        }.disabled(mode.text.isEmpty || mode.recording || mode.finishing)
          .confirmationDialog("Clear transcript?", isPresented: $clearing) {
            Button("Clear transcript", role: .destructive) { mode.text = "" }
          }
        Button {
          if mode.recording { mode.stopNote() } else { mode.startNote() }
        } label: {
          Label(
            mode.recording ? "Stop" : "Dictate note",
            systemImage: mode.recording ? "stop.fill" : "mic.fill"
          )
          .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
        }.buttonStyle(.borderedProminent).tint(
          mode.recording ? .red : Color(red: 0, green: 0.42, blue: 0.44)
        )
        .disabled(!mode.ready || mode.finishing || !mode.current.isEmpty)
      }.padding(22)
        .task { await connect() }
        .onChange(of: lang) { _, _ in
          guard !mode.recording && !mode.finishing && mode.current.isEmpty else { return }
          mode.end()
          if !paused { Task { await connect() } }
        }
        .onChange(of: phase) { _, p in
          if p == .active { Task { await connect() } }
          if p == .background { mode.stopNote() }
        }
        .onReceive(
          NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
        ) { notification in
          if (notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt)
            == AVAudioSession.InterruptionType.began.rawValue
          {
            mode.suspendForInterruption()
          } else {
            let raw = notification.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            let resume = AVAudioSession.InterruptionOptions(rawValue: raw).contains(.shouldResume)
            mode.interruptionEnded(resume: resume && !paused)
            if phase == .active && !paused { Task { await connect() } }
          }
        }
        .onReceive(
          NotificationCenter.default.publisher(
            for: AVAudioSession.mediaServicesWereResetNotification)
        ) { _ in
          mode.end()
          if !paused { mode.recover() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .AVAudioEngineConfigurationChange)) {
          _ in
          if mode.ready && !paused { mode.recover() }
        }
    }
  }
}
