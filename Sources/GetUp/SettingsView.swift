import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings = SettingsManager.shared
    var onApply: () -> Void
    var onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("20-20-20 Settings")
                .font(.headline)

            Divider()

            Text("Every 20 minutes, look at something about 20 feet away for 20 seconds.")
                .font(.body)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Toggle("Start at Login", isOn: $settings.startAtLogin)

            Spacer(minLength: 0)

            Divider()

            HStack {
                Spacer()
                Button("Save") {
                    onDone()
                }
            }
        }
        .padding()
        .frame(width: 320)
        .onChange(of: settings.startAtLogin) { _ in
            onApply()
        }
    }
}
