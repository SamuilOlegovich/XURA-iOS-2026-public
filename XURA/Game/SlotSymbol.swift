import SwiftUI

// MARK: - Symbol

enum SlotSymbol: Int, CaseIterable {
    case xrp     = 0
    case rocket  = 1
    case moon    = 2
    case diamond = 3
    case whale   = 4
    case jackpot = 5
    case wild    = 6

    var label: String {
        switch self {
        case .xrp:     return "XRP"
        case .rocket:  return "RKT"
        case .moon:    return "MOON"
        case .diamond: return "DIA"
        case .whale:   return "WHAL"
        case .jackpot: return "JKPT"
        case .wild:    return "WILD"
        }
    }

    // Multiplier applied to bet on a winning line; 0 = Wild (no direct payout)
    var multiplier: Int {
        switch self {
        case .xrp:     return 2
        case .rocket:  return 5
        case .moon:    return 10
        case .diamond: return 20
        case .whale:   return 50
        case .jackpot: return 250
        case .wild:    return 0
        }
    }

    var icon: String {
        switch self {
        case .xrp:     return "x.circle.fill"
        case .rocket:  return "paperplane.fill"
        case .moon:    return "moon.stars.fill"
        case .diamond: return "diamond.fill"
        case .whale:   return "fish.fill"
        case .jackpot: return "star.fill"
        case .wild:    return "bolt.fill"
        }
    }

    var color: Color {
        switch self {
        case .xrp:     return .xuraCyan
        case .rocket:  return .xuraOrange
        case .moon:    return .xuraGold
        case .diamond: return Color(red: 0.60, green: 0.92, blue: 1.00)
        case .whale:   return .xuraPurple
        case .jackpot: return .xuraPink
        case .wild:    return .xuraSuccess
        }
    }
}

// MARK: - Payline

struct SlotCell: Equatable {
    let row: Int
    let col: Int
}

enum SlotPayline: Int, CaseIterable {
    case middle   = 0   // (1,0)→(1,1)→(1,2)
    case top      = 1   // (0,0)→(0,1)→(0,2)
    case bottom   = 2   // (2,0)→(2,1)→(2,2)
    case diagDown = 3   // (0,0)→(1,1)→(2,2)
    case diagUp   = 4   // (2,0)→(1,1)→(0,2)

    var cells: [SlotCell] {
        switch self {
        case .middle:   return [.init(row:1,col:0),.init(row:1,col:1),.init(row:1,col:2)]
        case .top:      return [.init(row:0,col:0),.init(row:0,col:1),.init(row:0,col:2)]
        case .bottom:   return [.init(row:2,col:0),.init(row:2,col:1),.init(row:2,col:2)]
        case .diagDown: return [.init(row:0,col:0),.init(row:1,col:1),.init(row:2,col:2)]
        case .diagUp:   return [.init(row:2,col:0),.init(row:1,col:1),.init(row:0,col:2)]
        }
    }

    // Per-spec hex colors
    var color: Color {
        switch self {
        case .middle:   return Color(red:1.00,green:0.69,blue:0.00)   // #FFB000
        case .top:      return Color(red:0.00,green:0.83,blue:1.00)   // #00D4FF
        case .bottom:   return Color(red:0.25,green:1.00,blue:0.56)   // #40FF90
        case .diagDown: return Color(red:1.00,green:0.42,blue:0.00)   // #FF6A00
        case .diagUp:   return Color(red:1.00,green:0.25,blue:0.75)   // #FF40C0
        }
    }

    // Badge label offset from payline center, in fractions of cell size (dx, dy)
    var badgeOffset: CGSize {
        switch self {
        case .middle:   return CGSize(width: 0.00, height: -0.38)
        case .top:      return CGSize(width: 0.00, height: +0.32)
        case .bottom:   return CGSize(width: 0.00, height: -0.32)
        case .diagDown: return CGSize(width: -0.40, height: -0.32)
        case .diagUp:   return CGSize(width: +0.40, height: -0.32)
        }
    }
}
