import SwiftUI

@main
struct CountdownTimerApp: App {
    // Lives in the top menu bar (Alarm menu); shared with the timer via
    // the "alarmLevel" preference key.
    @AppStorage("alarmLevel") private var alarmLevel: AlarmLevel = .small

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .commands {
            CommandMenu("Alarm") {
                Picker("Ending Sound", selection: $alarmLevel) {
                    Text("Soft").tag(AlarmLevel.small)
                    Text("Medium").tag(AlarmLevel.medium)
                    Text("Loud").tag(AlarmLevel.loud)
                }
                .pickerStyle(.inline)
            }
        }
    }
}
