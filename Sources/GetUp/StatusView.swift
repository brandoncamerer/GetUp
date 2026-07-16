import SwiftUI

struct StatusView: View {
    // Actions passed from AppDelegate
    var onOpenSettings: () -> Void
    var onQuit: () -> Void
    var onReset: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("20-20-20 Active")
                .font(.system(size: 14, weight: .semibold))

            Text("You will still get reminders every 20 minutes.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button(action: onReset) {
                Label("Reset Reminder Timer", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            
            Divider()
            
            HStack(spacing: 12) {
                Button(action: onOpenSettings) {
                    Label("Settings", systemImage: "gear")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                
                Button(action: onQuit) {
                    Label("Quit", systemImage: "power")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(16)
        .frame(width: 260, height: 190)
    }
}
