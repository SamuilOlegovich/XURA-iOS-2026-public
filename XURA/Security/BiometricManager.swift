import LocalAuthentication

struct BiometricManager {
    static func isAvailable() -> Bool {
        let context = LAContext()
        var error: NSError?
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    }

    static func authenticate(
        reason: String,
        onSuccess: @escaping @Sendable () -> Void,
        onFallback: @escaping @Sendable () -> Void,
        onError: @escaping @Sendable (String) -> Void
    ) {
        let context = LAContext()
        context.localizedFallbackTitle = "USE PASSWORD"
        context.localizedCancelTitle   = "CANCEL"

        context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: reason
        ) { success, error in
            DispatchQueue.main.async {
                if success {
                    onSuccess()
                } else if let err = error as? LAError {
                    switch err.code {
                    case .userFallback, .userCancel, .systemCancel:
                        onFallback()
                    default:
                        onError(err.localizedDescription)
                    }
                }
            }
        }
    }
}
