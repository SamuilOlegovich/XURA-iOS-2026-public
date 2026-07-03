import Foundation
import SwiftUI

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

/// Formats an XRP balance with thousands separators and adaptive precision.
///   < 1 K  → "234.56 XRP"
///   < 1 M  → "12,345.67 XRP"
///   ≥ 1 M  → "130,000,000 XRP"  (cents are insignificant at this scale)
private let _xrpFormatter: NumberFormatter = {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.usesGroupingSeparator = true
    f.groupingSeparator = " "
    f.decimalSeparator = "."
    return f
}()

/// Balance pill shown at the top of every game view, colored per game accent.
struct GameBalanceBadge: View {
    let balance: Decimal?
    var accent: Color = .xuraGold

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "banknote")
                .font(.system(size: 10, weight: .semibold))
            Text(balance == nil ? "Loading..." : formatXRPBalance(balance))
                .font(.custom("Montserrat-Regular", size: 11).weight(.semibold))
                .tracking(0.4)
        }
        .foregroundColor(accent)
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(accent.opacity(0.13))
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(accent.opacity(0.25), lineWidth: 0.5))
    }
}

func formatXRPBalance(_ balance: Decimal?) -> String {
    guard let b = balance else { return "— XRP" }
    let v = (b as NSDecimalNumber).doubleValue
    if v < 1_000 {
        _xrpFormatter.minimumFractionDigits = 2
        _xrpFormatter.maximumFractionDigits = 2
    } else if v < 1_000_000 {
        _xrpFormatter.minimumFractionDigits = 2
        _xrpFormatter.maximumFractionDigits = 2
    } else {
        _xrpFormatter.minimumFractionDigits = 0
        _xrpFormatter.maximumFractionDigits = 0
    }
    let formatted = _xrpFormatter.string(from: b as NSDecimalNumber) ?? "—"
    return "\(formatted) XRP"
}
