import Foundation

struct JailbreakDetector {
    static func isJailbroken() -> Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        let suspiciousPaths = [
            "/Applications/Cydia.app",
            "/private/var/lib/apt/",
            "/usr/sbin/sshd",
            "/etc/apt",
            "/bin/bash"
        ]
        for path in suspiciousPaths where FileManager.default.fileExists(atPath: path) {
            return true
        }
        if (try? "jailbreak".write(toFile: "/private/xura_test.txt",
                                   atomically: true, encoding: .utf8)) != nil {
            try? FileManager.default.removeItem(atPath: "/private/xura_test.txt")
            return true
        }
        return false
        #endif
    }
}
