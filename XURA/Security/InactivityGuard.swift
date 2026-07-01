import Foundation
import Observation

@Observable
final class InactivityGuard {
    var isLocked = false
    private var timer: Timer?

    func resetTimer() {
        timer?.invalidate()
        let timeout = TimeInterval(UserPrefs.lockTimeout)
        timer = Timer.scheduledTimer(withTimeInterval: timeout, repeats: false) { [weak self] _ in
            self?.isLocked = true
        }
    }

    func unlock() {
        isLocked = false
        resetTimer()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }
}
