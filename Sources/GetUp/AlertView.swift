import SwiftUI

struct AlertView: View {
    var onOK: () -> Void
    var title: String
    var message: String
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "eye")
                .font(.system(size: 48))
                .foregroundColor(.blue)
            
            Text(title)
                .font(.system(size: 32, weight: .heavy))
                .foregroundColor(.primary)
            
            Text(message)
                .font(.body)
                .foregroundColor(.secondary)
            
            HStack(spacing: 16) {
                Button(action: onOK) {
                    Text("OK")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
                .buttonStyle(PlainButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
            .padding(.top, 10)
        }
        .padding(30)
        .frame(width: 350)
        .background(Color(NSColor.windowBackgroundColor))
        .cornerRadius(16)
    }
}
