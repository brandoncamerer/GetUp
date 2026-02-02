import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings = SettingsManager.shared
    var onApply: () -> Void
    var onDone: () -> Void
    
    @State private var intervalMinutesText: String = ""
    @State private var snoozeMinutesText: String = ""
    @State private var applyWorkItem: DispatchWorkItem?
    @State private var isClosing: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("GetUp Settings")
                .font(.headline)
            
            Divider()
            
            VStack(alignment: .leading, spacing: 12) {
                Toggle("Get Up reminders", isOn: $settings.isGetUpEnabled)
                Toggle("20-20-20 reminders", isOn: $settings.isTwentyTwentyTwentyEnabled)
                Text("20-20-20: Every 20 minutes, look ~20 feet away for 20 seconds.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }

            if settings.isGetUpEnabled {
                VStack(alignment: .leading) {
                    Text("Get Up Interval (minutes)")
                    TextField("Minutes", text: $intervalMinutesText)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
            }
            
            if settings.isGetUpEnabled {
                VStack(alignment: .leading) {
                    Text("Snooze Interval (minutes)")
                    TextField("Minutes", text: $snoozeMinutesText)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
            }
            
            Toggle("Start at Login", isOn: $settings.startAtLogin)
            
            Divider()
            
            HStack {
                Spacer()
                Button("Save") {
                    saveAndClose()
                }
            }
        }
        .padding()
        .frame(width: 300)
        .onAppear {
            intervalMinutesText = String(format: "%.0f", settings.initialIntervalMinutes)
            snoozeMinutesText = String(format: "%.0f", settings.snoozeIntervalMinutes)
        }
        .onChange(of: settings.isGetUpEnabled) { _ in
            applyTimerChangesSoon()
        }
        .onChange(of: settings.isTwentyTwentyTwentyEnabled) { _ in
            applyTimerChangesSoon()
        }
        .onChange(of: intervalMinutesText) { _ in
            applyTimerChangesSoon()
        }
        .onChange(of: snoozeMinutesText) { _ in
            applyTimerChangesSoon()
        }
        .onDisappear {
            applyWorkItem?.cancel()
            applyWorkItem = nil
        }
    }
    
    private func applyTimerChangesSoon() {
        if isClosing {
            return
        }

        applyWorkItem?.cancel()

        let workItem = DispatchWorkItem {
            applySettingsFromInputsIfValid()
            onApply()
        }

        applyWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: workItem)
    }

    private func saveAndClose() {
        // Cancel any pending debounced apply; the view is about to go away.
        isClosing = true
        applyWorkItem?.cancel()
        applyWorkItem = nil

        // Apply immediately, then let AppDelegate close the window.
        applySettingsFromInputsIfValid()
        onDone()
    }

    private func applySettingsFromInputsIfValid() {
        // Parse and validate interval minutes
        if settings.isGetUpEnabled {
            if let interval = Double(intervalMinutesText.trimmingCharacters(in: .whitespacesAndNewlines)), interval > 0 {
                settings.initialIntervalMinutes = interval
            }

            if let snooze = Double(snoozeMinutesText.trimmingCharacters(in: .whitespacesAndNewlines)), snooze > 0 {
                settings.snoozeIntervalMinutes = snooze
            }
        }
    }
}
