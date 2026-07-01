import Foundation

struct GameCalculator {
    static let blackNumbers: Set<Int> = [2,4,6,8,10,11,13,15,17,20,22,24,26,28,29,31,33,35]

    static func colorResult(betRed: Bool) -> (win: Bool, number: Int) {
        let number = Int.random(in: 0...36)
        if number == 0 { return (false, 0) }
        let isBlack = blackNumbers.contains(number)
        return (betRed == !isBlack, number)
    }

    static func numberResult(playerNumber: Int) -> (win: Bool, number: Int) {
        let number = Int.random(in: 1...36)
        return (number == playerNumber, number)
    }

    static func rouletteResult(bets: [String: Decimal]) -> (profit: Decimal, winNumber: Int) {
        let winNumber = Int.random(in: 0...36)
        var payout: Decimal = 0
        var totalBet: Decimal = 0
        for (tag, amount) in bets {
            totalBet += amount
            if betHits(tag: tag, number: winNumber) {
                payout += amount * Decimal(multiplier(for: tag))
            }
        }
        return (payout - totalBet, winNumber)
    }

    static func betHits(tag: String, number: Int) -> Bool {
        switch tag {
        case "r":  return !blackNumbers.contains(number) && number != 0
        case "b":  return blackNumbers.contains(number)
        case "o":  return number % 2 == 1
        case "e":  return number % 2 == 0 && number != 0
        case "l":  return number >= 1 && number <= 18
        case "h":  return number >= 19 && number <= 36
        case "d1": return number >= 1 && number <= 12
        case "d2": return number >= 13 && number <= 24
        case "d3": return number >= 25 && number <= 36
        case "c1": return number % 3 == 1
        case "c2": return number % 3 == 2
        case "c3": return number % 3 == 0 && number != 0
        default:
            if tag.hasPrefix("n"), let n = Int(tag.dropFirst()) { return n == number }
            return false
        }
    }

    static func multiplier(for tag: String) -> Int {
        switch tag {
        case "r","b","o","e","l","h":         return 2
        case "d1","d2","d3","c1","c2","c3":  return 3
        default: return tag.hasPrefix("n") ? 36 : 0
        }
    }
}
