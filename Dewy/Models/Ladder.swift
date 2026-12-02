import Foundation

/// Dose ladder for strong actives: start low and slow, go up one level only after calm weeks,
/// step down on irritation. Caps are lower for pregnancy, teens and sensitive skin.
/// Retinol stops at 0.3%; the top retinoid level switches to retinal instead.
enum ActiveFamily: String, Codable, CaseIterable, Identifiable {
    case retinoid, vitaminC, acids, azelaic
    var id: String { rawValue }

    struct Level {
        let strength: String
        let frequency: String
        /// The catalog product for this level, when there is one.
        let productID: String?
    }

    var title: String {
        switch self {
        case .retinoid: "רטינואידים"
        case .vitaminC: "ויטמין C"
        case .acids: "חומצות פילינג"
        case .azelaic: "חומצה אזלאית"
        }
    }

    var short: String {
        switch self {
        case .retinoid: "רטינול"
        case .vitaminC: "ויטמין C"
        case .acids: "חומצות"
        case .azelaic: "אזלאית"
        }
    }

    var levels: [Level] {
        switch self {
        case .retinoid: [
            Level(strength: "רטינול 0.1%", frequency: "פעמיים בשבוע בערב", productID: "cosrx-retinol-01"),
            Level(strength: "רטינול 0.1%", frequency: "ערב כן, ערב לא", productID: "cosrx-retinol-01"),
            Level(strength: "רטינול 0.3%", frequency: "ערב כן, ערב לא", productID: nil),
            Level(strength: "רטינל", frequency: "כל ערב", productID: nil),
        ]
        case .vitaminC: [
            Level(strength: "ויטמין C עד 10%", frequency: "כל בוקר", productID: "klairs-vitamin-drop"),
            Level(strength: "ויטמין C 15%", frequency: "כל בוקר", productID: nil),
            Level(strength: "ויטמין C 20% ומעלה", frequency: "כל בוקר", productID: "bywishtrend-vitc-215"),
        ]
        case .acids: [
            Level(strength: "טונר חומצות עדין", frequency: "פעמיים בשבוע בערב", productID: "cosrx-aha-bha-toner"),
            Level(strength: "טונר חומצות עדין", frequency: "3 פעמים בשבוע בערב", productID: "cosrx-aha-bha-toner"),
            Level(strength: "BHA בריכוז מלא", frequency: "ערב כן, ערב לא", productID: "cosrx-bha-blackhead"),
        ]
        case .azelaic: [
            Level(strength: "חומצה אזלאית 10%", frequency: "ערב כן, ערב לא", productID: "anua-azelaic-10"),
            Level(strength: "חומצה אזלאית 10%", frequency: "כל ערב", productID: "anua-azelaic-10"),
            Level(strength: "חומצה אזלאית 10%", frequency: "בוקר וערב", productID: "anua-azelaic-10"),
        ]
        }
    }

    func level(_ n: Int) -> Level { levels[max(0, min(n, levels.count) - 1)] }

    /// The family and level a product belongs to, nil for products without a laddered active.
    static func of(_ p: Product) -> (family: ActiveFamily, level: Int)? {
        if p.has("retinoid") {
            if p.keyActive.contains("רטינל") { return (.retinoid, 4) }
            if p.keyActive.contains("0.3") { return (.retinoid, 3) }
            return (.retinoid, 1)
        }
        if p.has("azelaic") { return (.azelaic, 1) }
        if p.has("vitc") {
            if p.isStrong { return (.vitaminC, 3) }
            if p.keyActive.contains("15") { return (.vitaminC, 2) }
            return (.vitaminC, 1)
        }
        if p.has("aha") || p.has("bha") {
            return (.acids, p.isStrong ? 3 : 1)
        }
        return nil
    }

    /// The highest level that is safe for this person; 0 means not at all.
    func cap(_ q: QuizAnswers) -> Int {
        let pr = Recommender.profile(q)
        let onIsotretinoin = q.prescriptions.contains("רואקוטן")
        if q.isChild || onIsotretinoin { return 0 }
        switch self {
        case .retinoid:
            if q.isPregnant || q.isTeen { return 0 }
            return pr.verySensitive ? 2 : pr.sensitive ? 3 : 4
        case .vitaminC:
            return pr.verySensitive ? 1 : (pr.sensitive || q.isTeen) ? 2 : 3
        case .acids:
            if pr.verySensitive { return 1 }
            return (q.isPregnant || q.isTeen || pr.sensitive) ? 2 : 3
        case .azelaic:
            return pr.verySensitive ? 2 : 3
        }
    }
}

struct LadderItem: Identifiable {
    let family: ActiveFamily
    let progress: ActiveProgress
    let cap: Int
    let product: Product
    var id: ActiveFamily { family }
}

/// A weekly tolerance check for one active: 0 none, 1 a little, 2 a lot.
struct ToleranceCheck: Codable, Equatable {
    let date: Date
    let redness: Int
    let peeling: Int
    let stinging: Int

    var isRough: Bool { max(redness, peeling, stinging) >= 2 }
    /// Calm: nothing strong and at most one mild sign.
    var isCalm: Bool { !isRough && redness + peeling + stinging <= 1 }
}

/// Where the person is on one ladder.
struct ActiveProgress: Codable, Equatable {
    var level: Int
    var since: Date
    var calmWeeks = 0
    var lastCheck: Date? = nil
    var steppedDownAt: Date? = nil

    static let calmWeeksNeeded = 2
    static let minDaysAtLevel = 14

    var daysAtLevel: Int { DayKey.daysBetween(since, .now) }
    var checkDue: Bool {
        guard let lastCheck else { return daysAtLevel >= 7 }
        return DayKey.daysBetween(lastCheck, .now) >= 7
    }

    func readyToLevelUp(cap: Int) -> Bool {
        level < cap && calmWeeks >= Self.calmWeeksNeeded && daysAtLevel >= Self.minDaysAtLevel
    }

    /// Applies a weekly check: step down on a strong reaction, count calm weeks otherwise.
    mutating func record(_ check: ToleranceCheck) {
        lastCheck = check.date
        if check.isRough {
            level = max(1, level - 1)
            since = check.date
            calmWeeks = 0
            steppedDownAt = check.date
        } else if check.isCalm {
            calmWeeks += 1
        } else {
            calmWeeks = 0
        }
    }
}
