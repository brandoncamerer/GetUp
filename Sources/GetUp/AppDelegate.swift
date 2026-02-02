import Cocoa
import UserNotifications
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    var statusItem: NSStatusItem!
    var popover: NSPopover!
    var settingsWindow: NSWindow?
    var alertWindow: NSWindow?
    var menuBarTimer: Timer?
    var isAlertVisible = false
    var currentAlertKind: ReminderKind?
    var pendingAlerts: [ReminderKind] = []
    let center = UNUserNotificationCenter.current()

    enum ReminderKind: Equatable {
        case getUp
        case twentyTwentyTwenty
    }
    
    override init() {
        super.init()
        center.delegate = self
    }
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // LSUIElement apps can be eligible for automatic termination when no windows are open.
        // This app must keep running to show menu bar timers and alerts.
        ProcessInfo.processInfo.disableAutomaticTermination("GetUp reminders running")

        // Setup Menu Bar
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "figure.walk", accessibilityDescription: "GetUp")
            button.action = #selector(togglePopover)
            // Use monospaced font to prevent jitter
            button.font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        }
        
        setupPopover()
        setupNotifications()
        
        // Start the initial timer if not already running
        checkAndStart()
        
        // Start updating menu bar title
        startMenuBarTimer()
        
        // Observe system wake to handle timer state
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        ProcessInfo.processInfo.enableAutomaticTermination("GetUp reminders running")
    }
    
    @objc func didWake(_ notification: Notification) {
        print("System woke up. Checking timer state...")
        updateMenuBarTitle()
    }
    
    func startMenuBarTimer() {
        // Update immediately to set initial width
        updateMenuBarTitle()
        menuBarTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateMenuBarTitle()
        }
    }
    
    func updateMenuBarTitle() {
        guard let button = statusItem.button else {
            return
        }

        checkAndTriggerAlertsIfNeeded()

        let settings = SettingsManager.shared
        guard settings.isGetUpEnabled, let target = TimerState.shared.getUpNextNotificationDate else {
            button.title = ""
            return
        }
        
        let remaining = target.timeIntervalSinceNow
        if remaining > 0 {
            let minutes = Int(remaining) / 60
            let seconds = Int(remaining) % 60
            button.title = String(format: " %02d:%02d", minutes, seconds)
        } else {
            button.title = " GET UP!"
            showAlert(kind: .getUp, isSnooze: false)
        }
    }

    func checkAndTriggerAlertsIfNeeded() {
        let settings = SettingsManager.shared

        if settings.isGetUpEnabled, let getUpTarget = TimerState.shared.getUpNextNotificationDate {
            if getUpTarget.timeIntervalSinceNow <= 0 {
                showAlert(kind: .getUp, isSnooze: false)
            }
        }

        if settings.isTwentyTwentyTwentyEnabled, let twentyTarget = TimerState.shared.twentyNextNotificationDate {
            if twentyTarget.timeIntervalSinceNow <= 0 {
                showAlert(kind: .twentyTwentyTwenty, isSnooze: false)
            }
        }
    }

    func enqueueAlert(_ kind: ReminderKind) {
        if kind == currentAlertKind { return }
        if pendingAlerts.contains(kind) { return }
        pendingAlerts.append(kind)
    }

    func showAlert(kind: ReminderKind, isSnooze: Bool) {
        // If the Settings window is open, defer alerts so we don't cover it with a floating window.
        if settingsWindow?.isVisible == true {
            enqueueAlert(kind)
            return
        }

        if isAlertVisible {
            enqueueAlert(kind)
            return
        }

        isAlertVisible = true
        currentAlertKind = kind
        
        // Play Sound
        NSSound(named: "Glass")?.play()
        
        // Create Window
        if alertWindow == nil {
            let settings = SettingsManager.shared
            let title: String
            let message: String
            let isSnoozeAvailable: Bool
            switch kind {
            case .getUp:
                title = "GET UP!"
                message = "Time to stand up and stretch."
                isSnoozeAvailable = !isSnooze
            case .twentyTwentyTwenty:
                title = "20-20-20"
                message = "Look at something ~20 feet away for 20 seconds."
                isSnoozeAvailable = false
            }

            let alertView = AlertView(
                onSnooze: { [weak self] in
                    guard kind == .getUp else { return }
                    // Perform on next run loop to allow button animation to complete
                    DispatchQueue.main.async {
                        self?.closeAlert()
                        print("Snoozing...")
                        self?.scheduleReminder(kind: .getUp, interval: SettingsManager.shared.snoozeIntervalSeconds, isSnooze: true)
                    }
                },
                onOK: { [weak self] in
                    // Perform on next run loop to allow button animation to complete
                    DispatchQueue.main.async {
                        self?.closeAlert()
                        print("Acknowledged. Resetting timer.")
                        switch kind {
                        case .getUp:
                            self?.scheduleReminder(kind: .getUp, interval: SettingsManager.shared.initialIntervalSeconds, isSnooze: false)
                        case .twentyTwentyTwenty:
                            self?.scheduleReminder(kind: .twentyTwentyTwenty, interval: SettingsManager.shared.twentyTwentyTwentyIntervalSeconds, isSnooze: false)
                        }
                    }
                },
                isSnoozeAvailable: isSnoozeAvailable,
                title: title,
                message: message,
                snoozeMinutes: Int(settings.snoozeIntervalMinutes)
            )
            
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 350, height: 200),
                styleMask: [.borderless, .nonactivatingPanel], // Borderless for custom look
                backing: .buffered,
                defer: false
            )
            window.contentViewController = NSHostingController(rootView: alertView)
            window.backgroundColor = .clear
            window.isOpaque = false
            window.hasShadow = true
            window.level = .floating // Float above other windows
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary] // Show on all spaces
            window.isReleasedWhenClosed = false // Important: We manage the lifecycle manually
            
            self.alertWindow = window
        }
        
        // Position relative to status item button
        if let button = statusItem.button, let buttonWindow = button.window {
            let buttonFrame = buttonWindow.frame
            let windowSize = alertWindow!.frame.size
            
            // Center horizontally relative to button
            var x = buttonFrame.midX - (windowSize.width / 2)
            
            // Position below the button with a small gap
            let y = buttonFrame.minY - windowSize.height - 5
            
            // Ensure it stays on screen (horizontally)
            if let screen = NSScreen.main {
                let screenFrame = screen.visibleFrame
                if x + windowSize.width > screenFrame.maxX {
                    x = screenFrame.maxX - windowSize.width - 10
                }
                if x < screenFrame.minX {
                    x = screenFrame.minX + 10
                }
            }
            
            alertWindow?.setFrameOrigin(NSPoint(x: x, y: y))
        } else if let screen = NSScreen.main {
            // Fallback to Top Right
            let screenRect = screen.visibleFrame
            let windowRect = alertWindow!.frame
            let x = screenRect.maxX - windowRect.width - 20 // 20px margin
            let y = screenRect.maxY - windowRect.height - 20 // 20px margin
            alertWindow?.setFrameOrigin(NSPoint(x: x, y: y))
        }
        
        print("Showing alert window at \(alertWindow?.frame ?? .zero)")
        alertWindow?.makeKeyAndOrderFront(nil)
        alertWindow?.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func closeAlert() {
        alertWindow?.close()
        alertWindow = nil
        isAlertVisible = false
        currentAlertKind = nil

        if let next = pendingAlerts.first {
            pendingAlerts.removeFirst()
            DispatchQueue.main.async { [weak self] in
                self?.showAlert(kind: next, isSnooze: false)
            }
        }
    }
    
    func setupPopover() {
        let statusView = StatusView(
            onOpenSettings: { [weak self] in
                print("[DEBUG] Settings button clicked")
                self?.closePopover(sender: nil)
                self?.openSettings()
            },
            onQuit: { [weak self] in
                self?.quitApp()
            },
            onReset: { [weak self] in
                self?.restartTimer()
                self?.closePopover(sender: nil)
            }
        )
        
        popover = NSPopover()
        popover.contentSize = NSSize(width: 240, height: 220)
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(rootView: statusView)
    }
    
    @objc func togglePopover(_ sender: AnyObject?) {
        if let button = statusItem.button {
            if popover.isShown {
                popover.performClose(sender)
            } else {
                // Standard positioning: .minY (below the button)
                // No manual offsets, let NSPopover handle the arrow and positioning
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
                
                // Force update timer when opening
                TimerState.shared.objectWillChange.send()
                
                // Bring to front
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }
    
    func closePopover(sender: AnyObject?) {
        popover.performClose(sender)
    }
    
    @objc func openSettings() {
        print("[DEBUG] openSettings called")
        // Reuse existing Settings window if we have one
        if let existingWindow = settingsWindow {
            print("[DEBUG] Reusing settings window")
            existingWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let settingsView = SettingsView(
            onApply: { [weak self] in
                // Auto-apply while editing (debounced)
                DispatchQueue.main.async {
                    self?.restartTimer()
                    self?.updateMenuBarTitle()
                }
            },
            onDone: { [weak self] in
                // Explicit Save: apply and close the window
                DispatchQueue.main.async {
                    self?.restartTimer()
                    self?.updateMenuBarTitle()
                    self?.settingsWindow?.orderOut(nil)
                }
            }
        )

        let hostingController = NSHostingController(rootView: settingsView)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "GetUp Settings"
        window.styleMask = [.titled, .closable, .resizable]
        window.setContentSize(NSSize(width: 340, height: 340))
        window.isReleasedWhenClosed = false // Avoid release-related crashes; we reuse/orderOut.

        // Position below the menu bar icon
        if let button = statusItem.button, let buttonWindow = button.window {
            let buttonFrame = buttonWindow.frame
            let windowSize = window.frame.size

            // Center horizontally relative to button
            var x = buttonFrame.midX - (windowSize.width / 2)

            // Position below the button with a small gap
            let y = buttonFrame.minY - windowSize.height - 5

            // Ensure it stays on screen (horizontally)
            if let screen = NSScreen.main {
                let screenFrame = screen.visibleFrame
                if x + windowSize.width > screenFrame.maxX {
                    x = screenFrame.maxX - windowSize.width - 10
                }
                if x < screenFrame.minX {
                    x = screenFrame.minX + 10
                }
            }

            window.setFrameOrigin(NSPoint(x: x, y: y))
        } else {
            // Fallback to center if button not found
            print("[DEBUG] Could not find menu bar button, centering settings window")
            window.center()
        }

        self.settingsWindow = window
        print("[DEBUG] Showing settings window")
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    @objc func quitApp() {
        NSApplication.shared.terminate(self)
    }
    
    func setupNotifications() {
        center.delegate = self
        
        // Define Actions
        let snoozeAction = UNNotificationAction(identifier: "SNOOZE_ACTION", title: "Snooze", options: [])
        let okAction = UNNotificationAction(identifier: "OK_ACTION", title: "OK", options: [])
        
        // Define Categories
        let regularCategory = UNNotificationCategory(identifier: "REGULAR", actions: [snoozeAction, okAction], intentIdentifiers: [], options: .customDismissAction)
        let snoozeCategory = UNNotificationCategory(identifier: "SNOOZE", actions: [okAction], intentIdentifiers: [], options: .customDismissAction)
        
        center.setNotificationCategories([regularCategory, snoozeCategory])
        
        center.requestAuthorization(options: [.alert, .sound]) { granted, error in
            if granted {
                print("Permissions granted.")
            } else {
                print("Permissions denied.")
            }
        }
    }
    
    func checkAndStart() {
        // Always start fresh to ensure sync and clear old notifications
        print("Starting timer.")
        self.restartTimer()
    }
    
    func restartTimer() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
        print("Timer restarted with new settings.")
        pendingAlerts.removeAll()

        let settings = SettingsManager.shared

        if settings.isGetUpEnabled {
            scheduleReminder(kind: .getUp, interval: settings.initialIntervalSeconds, isSnooze: false)
        } else {
            TimerState.shared.clearGetUpTarget()
        }

        if settings.isTwentyTwentyTwentyEnabled {
            scheduleReminder(kind: .twentyTwentyTwenty, interval: settings.twentyTwentyTwentyIntervalSeconds, isSnooze: false)
        } else {
            TimerState.shared.clearTwentyTarget()
        }
    }

    func scheduleReminder(kind: ReminderKind, interval: TimeInterval, isSnooze: Bool) {
        let targetDate = Date().addingTimeInterval(interval)
        switch kind {
        case .getUp:
            TimerState.shared.updateGetUpTarget(date: targetDate, interval: interval)
        case .twentyTwentyTwenty:
            TimerState.shared.updateTwentyTarget(date: targetDate, interval: interval)
        }

        print("Timer started for \(interval) seconds. Kind: \(kind)")

        // Note: We no longer schedule system notifications (UNNotificationRequest)
        // because we are using the custom persistent AlertWindow.
    }
    
    // MARK: - UNUserNotificationCenterDelegate
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        let actionIdentifier = response.actionIdentifier
        print("Action received: \(actionIdentifier)")
        
        switch actionIdentifier {
        case "SNOOZE_ACTION":
            print("Snoozing...")
            if SettingsManager.shared.isGetUpEnabled {
                scheduleReminder(kind: .getUp, interval: SettingsManager.shared.snoozeIntervalSeconds, isSnooze: true)
            }
            
        case "OK_ACTION", UNNotificationDefaultActionIdentifier, UNNotificationDismissActionIdentifier:
            print("Acknowledged. Resetting timer.")
            if SettingsManager.shared.isGetUpEnabled {
                scheduleReminder(kind: .getUp, interval: SettingsManager.shared.initialIntervalSeconds, isSnooze: false)
            }
            
        default:
            // Handle any other case as a reset (fallback)
            print("Unknown action. Resetting timer.")
            if SettingsManager.shared.isGetUpEnabled {
                scheduleReminder(kind: .getUp, interval: SettingsManager.shared.initialIntervalSeconds, isSnooze: false)
            }
        }
        
        completionHandler()
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
