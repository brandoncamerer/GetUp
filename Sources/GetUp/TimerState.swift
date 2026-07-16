import Foundation
import Combine

class TimerState: ObservableObject {
    static let shared = TimerState()

    @Published var twentyNextNotificationDate: Date?
    @Published var twentyTotalInterval: TimeInterval = 20 * 60

    func updateTwentyTarget(date: Date, interval: TimeInterval) {
        DispatchQueue.main.async {
            self.twentyNextNotificationDate = date
            self.twentyTotalInterval = interval
        }
    }

    func clearTwentyTarget() {
        DispatchQueue.main.async {
            self.twentyNextNotificationDate = nil
        }
    }
}
