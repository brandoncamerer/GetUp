import Foundation
import Combine

class TimerState: ObservableObject {
    static let shared = TimerState()
    
    @Published var getUpNextNotificationDate: Date?
    @Published var getUpTotalInterval: TimeInterval = 30 * 60 // Default

    @Published var twentyNextNotificationDate: Date?
    @Published var twentyTotalInterval: TimeInterval = 20 * 60

    func updateGetUpTarget(date: Date, interval: TimeInterval) {
        DispatchQueue.main.async {
            self.getUpNextNotificationDate = date
            self.getUpTotalInterval = interval
        }
    }

    func updateTwentyTarget(date: Date, interval: TimeInterval) {
        DispatchQueue.main.async {
            self.twentyNextNotificationDate = date
            self.twentyTotalInterval = interval
        }
    }

    func clearGetUpTarget() {
        DispatchQueue.main.async {
            self.getUpNextNotificationDate = nil
        }
    }

    func clearTwentyTarget() {
        DispatchQueue.main.async {
            self.twentyNextNotificationDate = nil
        }
    }
}
