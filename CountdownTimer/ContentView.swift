import SwiftUI
import AppKit

struct ContentView: View {
    @StateObject private var timerManager = TimerManager()
    @State private var inputText: String = ""
    @State private var showError: Bool = false
    @State private var errorMessage: String = ""
    @FocusState private var inputFocused: Bool
    @AppStorage("alwaysOnTop") private var alwaysOnTop: Bool = false
    // Driven from the "Alarm" menu in the top menu bar; kept here only to
    // audition a level when it changes.
    @AppStorage("alarmLevel") private var alarmLevel: AlarmLevel = .small

    private let persistence = TimerPersistence.shared
    private let parser = GoogleStyleParser()

    // MARK: - Derived state

    private var isUrgent: Bool {
        timerManager.state == .running && timerManager.remainingTime <= 10
    }

    private var timeColor: Color {
        switch timerManager.state {
        case .completed: return .green
        case .paused:    return .secondary
        default:         return isUrgent ? .orange : .primary
        }
    }

    private var progress: Double {
        guard timerManager.totalTime > 0 else { return 0 }
        return min(1, max(0, timerManager.remainingTime / timerManager.totalTime))
    }

    private var primaryIcon: String {
        timerManager.state == .running ? "pause.fill" : "play.fill"
    }

    private func primaryAction() {
        switch timerManager.state {
        case .idle, .completed: timerManager.start()
        case .running:          timerManager.pause()
        case .paused:           timerManager.resume()
        }
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 16) {
            // Hero time
            Text(timerManager.displayText)
                .font(.system(size: 48, weight: .light, design: .rounded))
                .monospacedDigit()
                .foregroundColor(timeColor)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())
                .animation(.easeInOut(duration: 0.2), value: timerManager.displayText)

            // Hairline progress (native bar — no GeometryReader, avoids the
            // flaky window-constraint crash with .contentSize windows)
            ProgressView(value: progress)
                .progressViewStyle(.linear)
                .tint(timeColor == .primary ? Color.accentColor : timeColor)
                .animation(.easeInOut(duration: 0.25), value: progress)

            // Controls — icon only, borderless
            HStack(spacing: 30) {
                Button(action: primaryAction) {
                    Image(systemName: primaryIcon)
                        .font(.system(size: 22))
                        .foregroundColor(isUrgent ? .orange : .primary)
                        .frame(width: 30)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(timerManager.remainingTime <= 0 && timerManager.state != .running)

                Button(action: { timerManager.reset() }) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .frame(width: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(timerManager.state == .idle)
            }

            // Underlined, borderless time input
            VStack(spacing: 3) {
                TextField("set a time", text: $inputText)
                .textFieldStyle(.plain)
                .multilineTextAlignment(.center)
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(showError ? .red : .primary)
                .focused($inputFocused)
                .onChange(of: inputText) { _ in reformatInput() }
                .onSubmit { submitTime() }
                Rectangle()
                    .fill(showError ? Color.red.opacity(0.6) : Color.gray.opacity(0.25))
                    .frame(height: 1)
            }
            .frame(width: 132)

            // Recent timers — plain text, dot-separated
            HStack(spacing: 8) {
                ForEach(Array(persistence.getRecentTimers().enumerated()), id: \.offset) { index, duration in
                    if index > 0 {
                        Text("·").font(.caption).foregroundColor(Color.secondary.opacity(0.5))
                    }
                    Button(persistence.formatTime(duration)) {
                        timerManager.setTime(duration)
                        inputText = ""
                    }
                    .buttonStyle(.plain)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
                }
            }

            // Always-on-top checkbox (minimal)
            Toggle("Stay on top", isOn: $alwaysOnTop)
                .toggleStyle(.checkbox)
                .controlSize(.small)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(EdgeInsets(top: 22, leading: 22, bottom: 16, trailing: 22))
        .frame(width: 212, height: 268)
        .background(WindowConfigurator(alwaysOnTop: alwaysOnTop))
        .onAppear { DispatchQueue.main.async { inputFocused = true } }
        .onChange(of: alarmLevel) { newValue in
            timerManager.previewAlarm(newValue)
        }
    }

    // MARK: - Input handling

    /// Live, Google-style grouping that fills from the right and inserts
    /// colons WITHOUT zero-padding. Only digits survive (so letters/symbols
    /// are rejected on the fly), capped at 6 digits (23:59:59 max):
    ///   1 → "1", 13 → "13", 130 → "1:30", 10 → "10",
    ///   100 → "1:00", 1000 → "10:00", 10000 → "1:00:00", 100000 → "10:00:00"
    private static func grouped(_ raw: String) -> String {
        let digits = String(raw.filter { $0.isNumber }.prefix(6))
        switch digits.count {
        case 0:    return ""
        case 1, 2: return digits
        case 3:    return "\(digits.prefix(1)):\(digits.suffix(2))"
        case 4:    return "\(digits.prefix(2)):\(digits.suffix(2))"
        case 5:    return "\(digits.prefix(1)):\(digits.dropFirst(1).prefix(2)):\(digits.suffix(2))"
        default:   return "\(digits.prefix(2)):\(digits.dropFirst(2).prefix(2)):\(digits.suffix(2))"
        }
    }

    /// Reformats the field in place as the user types/deletes.
    private func reformatInput() {
        let formatted = Self.grouped(inputText)
        if formatted != inputText {
            inputText = formatted
        }
    }

    private func submitTime() {
        guard timerManager.state == .idle || timerManager.state == .completed else { return }

        let digits = inputText.filter { $0.isNumber }

        guard !digits.isEmpty else {
            timerManager.setTime(5 * 60)
            return
        }

        if let duration = parser.parse(digits) {
            if duration > 0 {
                timerManager.setTime(duration)
                timerManager.start()
                showError = false
                inputText = ""
            } else {
                showErrorMessage("Must be > 0")
            }
        } else {
            showErrorMessage("Invalid time")
        }
    }

    private func showErrorMessage(_ message: String) {
        errorMessage = message
        showError = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            showError = false
        }
    }
}

/// Bridges to the hosting NSWindow so we can toggle "always on top"
/// (floating window level) and let the user drag the borderless widget
/// by its background.
private struct WindowConfigurator: NSViewRepresentable {
    var alwaysOnTop: Bool

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            guard let window = nsView.window else { return }
            window.level = alwaysOnTop ? .floating : .normal
            window.isMovableByWindowBackground = true
            window.collectionBehavior.insert(.canJoinAllSpaces)
        }
    }
}

#Preview {
    ContentView()
}
