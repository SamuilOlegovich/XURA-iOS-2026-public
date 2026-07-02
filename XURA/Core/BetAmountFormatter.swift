import Foundation

/// Sanitizes live TextField input for bet amounts.
/// Rules: digits only, max 1 decimal separator, max 1 digit after point, max 100.
///
/// Call from `.onChange(of: str) { _, new in str = sanitizeBetInput(new) }`
func sanitizeBetInput(_ raw: String) -> String {
    var out     = ""
    var hasDot  = false
    var decDigits = 0

    for ch in raw {
        if ch.isNumber {
            if hasDot {
                // Allow exactly 1 decimal digit; block if it would exceed 100
                if decDigits < 1 {
                    let candidate = Double(out + String(ch)) ?? 0
                    if candidate <= 100 { out.append(ch); decDigits += 1 }
                }
            } else {
                // Integer part: max 3 digits, value ≤ 100
                let tentative = out + String(ch)
                if tentative.count <= 3, (Int(tentative) ?? 0) <= 100 {
                    out.append(ch)
                }
            }
        } else if (ch == "." || ch == ",") && !hasDot && !out.isEmpty {
            if (Int(out) ?? 0) <= 100 { out.append("."); hasDot = true }
        }
        // all other characters are silently dropped
    }

    return out
}

/// Parses the sanitized string to a usable Double rounded to 0.1 step.
/// Returns 0 if the string is empty or below 0.1.
func parseBetAmount(_ str: String) -> Double {
    guard let d = Double(str), d >= 0.1 else { return 0 }
    return ((d * 10).rounded()) / 10
}
