import UIKit

final class Keyboard: UIInputViewController {
  let status = UILabel(), mic = UIButton(type: .system)
  var timer: Timer?
  var id = "", waiting = false
  var doc: UUID?
  var retryUntil = Date.distantPast
  var since = Date(), lastPulse = Date.distantPast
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
    status.adjustsFontSizeToFitWidth = true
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
    timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
      self?.refresh()
    }
    refresh()
  }
  override func viewWillDisappear(_ animated: Bool) {
    timer?.invalidate()
    cancel()
    super.viewWillDisappear(animated)
  }

  func cancel() {
    if !id.isEmpty { Box.put("cmd", Packet(id, "cancel")) }
    id = ""
    waiting = false
    doc = nil
  }
  @objc func toggle() {
    if waiting { return }
    if id.isEmpty {
      guard Box.get("state")?.fresh(3) == true else {
        refresh()
        return
      }
      retryUntil = .distantPast
      id = UUID().uuidString
      doc = textDocumentProxy.documentIdentifier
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
    let state = Box.get("state")
    let ready = state?.fresh(3) == true
    if !id.isEmpty {
      if doc != textDocumentProxy.documentIdentifier || !ready {
        cancel()
      } else if waiting, let result = Box.get("result"), result.id == id, result.fresh(12) {
        Box.clear("result")
        id = ""
        waiting = false
        doc = nil
        if !result.value.isEmpty {
          textDocumentProxy.insertText(result.value)
        } else {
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
    buttons.forEach { $0.isEnabled = !live }
    mic.isEnabled = ready && !waiting && (live || state?.id == "")
    mic.backgroundColor = live ? .systemRed : (ready ? .systemTeal : .systemGray)
    mic.setImage(UIImage(systemName: live ? "stop.fill" : "mic.fill"), for: .normal)
    mic.accessibilityLabel = live ? "Stop and insert" : "Dictate"
    if !ready {
      status.text =
        hasFullAccess
        ? "Open TinyASR and start Keyboard Mode"
        : "Start Keyboard Mode in TinyASR • Check Full Access"
    } else if waiting {
      status.text = "Finishing…"
    } else if live {
      status.text = state?.id == id ? "Listening • Tap Stop to insert" : "Starting…"
    } else if Date() < retryUntil {
      status.text = "No speech detected • Tap the mic to retry"
    } else {
      status.text =
        "TinyASR  ·  " + (state?.value.uppercased() ?? "") + "  ·  Tap the mic to dictate"
    }
  }
}
