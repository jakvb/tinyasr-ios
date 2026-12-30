import UIKit

final class Keyboard: UIInputViewController {
  let status = UILabel(), mic = UIButton(type: .system)
  var timer: Timer?
  var id = "", waiting = false
  var doc: UUID?
  var retryUntil = Date.distantPast
  var since = Date(), lastPulse = Date.distantPast
  private var draft = ""
  private var staleSince: Date?
  private var lastState: Packet?
  private var canMark = false
  private var leading = ""
  var buttons = [UIButton]()
  override func viewDidLoad() {
    super.viewDidLoad()
    let stack = UIStackView()
    stack.axis = .vertical
    stack.spacing = 7
    stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)
    let height = view.heightAnchor.constraint(equalToConstant: 248)
    height.priority = .defaultHigh
    NSLayoutConstraint.activate([
      height, stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 7),
      stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -7),
      stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 5),
      stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -5),
    ])
    status.textAlignment = .center
    status.font = .systemFont(ofSize: 14, weight: .medium)
    status.lineBreakMode = .byTruncatingHead
    stack.addArrangedSubview(status)
    for keys in ["qwertyuiop", "asdfghjkl", "zxcvbnm⌫", "🌐,. ⏎🎙"] {
      let row = UIStackView()
      row.spacing = 4
      row.distribution = .fillEqually
      stack.addArrangedSubview(row)
      row.heightAnchor.constraint(equalToConstant: 44).isActive = true
      for ch in keys {
        let b = ch == "🎙" ? mic : UIButton(type: .system)
        b.backgroundColor = .secondarySystemBackground
        b.tintColor = .label
        b.layer.cornerRadius = 7
        b.titleLabel?.font = .systemFont(ofSize: 19)
        if ch == "🌐" {
          b.setImage(UIImage(systemName: "globe"), for: .normal)
          b.addTarget(
            self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        } else if ch == "🎙" {
          b.tintColor = .white
          b.addTarget(self, action: #selector(toggle), for: .touchUpInside)
        } else {
          buttons.append(b)
          b.setTitle(ch == " " ? "␣" : String(ch), for: .normal)
          b.addAction(
            UIAction { [weak self] _ in
              guard let self else { return }
              if ch == "⌫" {
                self.textDocumentProxy.deleteBackward()
              } else {
                self.textDocumentProxy.insertText(ch == "⏎" ? "\n" : String(ch))
              }
            }, for: .touchUpInside)
        }
        row.addArrangedSubview(b)
      }
    }
  }
  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    timer?.invalidate()
    timer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in
      self?.refresh()
    }
    refresh()
  }
  override func viewWillDisappear(_ animated: Bool) {
    timer?.invalidate()
    cancel()
    super.viewWillDisappear(animated)
  }

  // Marked text is owned by the host. Never backspace through existing content.
  private func preview(_ text: String) {
    guard doc == textDocumentProxy.documentIdentifier, !text.isEmpty, draft != text else { return }
    draft = text
    guard canMark else { return }
    let value = leading + text
    textDocumentProxy.setMarkedText(
      value, selectedRange: NSRange(location: value.utf16.count, length: 0))
  }
  private func finish(_ value: String) {
    guard doc == textDocumentProxy.documentIdentifier else { return }
    if !draft.isEmpty && canMark {
      preview(value)
      textDocumentProxy.unmarkText()
    } else if !value.isEmpty {
      textDocumentProxy.insertText(leading + value)
    }
    draft = ""
  }
  func cancel() {
    if canMark && !draft.isEmpty && doc == textDocumentProxy.documentIdentifier {
      textDocumentProxy.unmarkText()
    }
    draft = ""
    if !id.isEmpty { Box.put("cmd", Packet(id, "cancel")) }
    id = ""
    waiting = false
    doc = nil
  }
  @objc func toggle() {
    if waiting { return }
    if id.isEmpty {
      guard let session = Box.get("state"), session.fresh(5), session.id.isEmpty else {
        refresh()
        return
      }
      retryUntil = .distantPast
      id = UUID().uuidString
      doc = textDocumentProxy.documentIdentifier
      canMark = (textDocumentProxy.selectedText ?? "").isEmpty
      leading = ""
      if canMark, let last = textDocumentProxy.documentContextBeforeInput?.last,
        last.isLetter || last.isNumber || ".!?".contains(last)
      {
        leading = " "
      }
      Box.put("pulse", Packet(id, "active"))
      Box.put("cmd", Packet(id, "start"))
    } else {
      waiting = true
      Box.put("cmd", Packet(id, "stop"))
    }
    since = Date()
    refresh()
  }

  func refresh() {
    if let s = Box.get("state") { lastState = s }
    let state = lastState
    let paused = state?.id == "paused"
    let ready = !paused && state?.fresh(5) == true
    if ready { staleSince = nil } else if staleSince == nil { staleSince = Date() }
    if !id.isEmpty {
      if doc != textDocumentProxy.documentIdentifier || !ready {
        cancel()
      } else if waiting, let result = Box.get("result"), result.id == id, result.fresh(12) {
        Box.clear("result")
        finish(result.value)
        id = ""
        waiting = false
        doc = nil
        if result.value.isEmpty {
          retryUntil = Date().addingTimeInterval(4)
        }
      } else if (waiting || state?.id != id) && Date().timeIntervalSince(since) > 10 {
        cancel()
      } else if Date().timeIntervalSince(lastPulse) > 0.75 {
        Box.put("pulse", Packet(id, "active"))
        lastPulse = Date()
      }
    }
    let live = !id.isEmpty
    if live, let partial = Box.get("preview"), partial.id == id, partial.fresh(12) {
      preview(partial.value)
    }
    buttons.forEach { $0.isEnabled = !live }
    mic.isEnabled = ready && !waiting && (live || state?.id == "")
    mic.backgroundColor = live ? .systemRed : (ready ? .systemTeal : .systemGray)
    mic.setImage(UIImage(systemName: live ? "stop.fill" : "mic.fill"), for: .normal)
    mic.accessibilityLabel = live ? "Stop and insert" : "Dictate"
    if !ready {
      if paused {
        status.text = "Paused • Resume in TinyASR"
      } else if let staleSince, Date().timeIntervalSince(staleSince) < 1.5 {
        status.text = "Connecting…"
      } else {
        status.text = "Open TinyASR to start the mic"
      }
    } else if waiting {
      status.text = "Finishing…"
    } else if live {
      status.text = !draft.isEmpty ? draft : (state?.id == id ? "Listening…" : "Starting…")
    } else if Date() < retryUntil {
      status.text = "No speech detected • Tap the mic to retry"
    } else {
      status.text =
        "TinyASR  ·  " + (state?.value.uppercased() ?? "")
    }
  }
}
