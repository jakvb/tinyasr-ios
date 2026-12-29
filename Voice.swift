import AVFoundation
import SwiftUI

@main struct Voice: App {
  @StateObject var mode = KeyboardMode()
  @StateObject var recorder = Recorder()
  @AppStorage("language") var lang = "en"
  @Environment(\.scenePhase) var phase
  @State var clearing = false
  @AppStorage("alwaysReady") var alwaysReady = false
  var body: some Scene {
    WindowGroup {
      VStack(spacing: 20) {
        HStack {
          Text("TinyASR").font(.largeTitle.bold())
          Spacer()
          Label("On device", systemImage: "lock.fill").font(.caption.bold()).foregroundStyle(.teal)
        }
        Picker("Language", selection: $lang) {
          Text("English").tag("en")
          Text("Hrvatski").tag("hr")
        }.pickerStyle(.segmented).disabled(recorder.busy || recorder.live || mode.active)
        VStack(spacing: 6) {
          Toggle("Always Ready", isOn: $alwaysReady).tint(.teal).disabled(mode.active)
          Text(
            alwaysReady
              ? "Mic stays on in the background until you stop or iOS interrupts it. Uses more battery."
              : "Mic stays on for 5 minutes. Idle audio is discarded."
          )
          .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
          Button(mode.active ? "End Keyboard Mode" : "Start Keyboard Mode") {
            if mode.active {
              mode.end()
            } else {
              Task { @MainActor in await mode.begin(lang, alwaysReady: alwaysReady) }
            }
          }.buttonStyle(.borderedProminent).tint(mode.active ? .red : .teal).disabled(
            recorder.busy || recorder.live)
          if !mode.note.isEmpty { Text(mode.note).font(.footnote).multilineTextAlignment(.center) }
        }
        ScrollViewReader { scroll in
          ScrollView {
            Text(recorder.text.isEmpty ? "Tap Record and start speaking." : recorder.text).font(
              .title3
            )
            .foregroundStyle(recorder.text.isEmpty ? Color.secondary : .primary).textSelection(
              .enabled
            )
            .frame(maxWidth: .infinity, alignment: .leading)
            Color.clear.frame(height: 1).id("end")
          }.onChange(of: recorder.text) { _, _ in scroll.scrollTo("end") }
        }.padding().background(.quaternary, in: RoundedRectangle(cornerRadius: 18))
        HStack {
          Button("Clear", systemImage: "trash", role: .destructive) { clearing = true }.disabled(
            recorder.live || recorder.busy)
          Spacer()
          Button("Copy", systemImage: "doc.on.doc") {
            UIPasteboard.general.string = recorder.text
            if !recorder.live { recorder.status = "Copied" }
          }
        }.disabled(recorder.text.isEmpty).confirmationDialog(
          "Clear transcript?", isPresented: $clearing
        ) {
          Button("Clear transcript", role: .destructive) {
            recorder.text = ""
            recorder.status = "Ready"
          }
        }
        Text(recorder.status).font(.subheadline).foregroundStyle(.secondary)
        Button {
          if recorder.live {
            recorder.stop()
          } else {
            Task { @MainActor in await recorder.start(lang) }
          }
        } label: {
          Label(
            recorder.live ? "Stop" : "Record", systemImage: recorder.live ? "stop.fill" : "mic.fill"
          ).font(
            .headline
          ).frame(maxWidth: .infinity).padding(.vertical, 12)
        }.buttonStyle(.borderedProminent).tint(
          recorder.live ? .red : Color(red: 0, green: 0.42, blue: 0.44)
        ).disabled(recorder.busy || mode.active)
      }.padding(22).onChange(of: phase) { _, p in if p == .background { recorder.stop() } }
        .onReceive(
          NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)
        ) { _ in
          recorder.stop()
          mode.end()
        }
    }
  }
}
