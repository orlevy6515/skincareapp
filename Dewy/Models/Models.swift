import SwiftUI

struct Product: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let brand: String
    let price: Int            // ILS, VAT included
    let category: String      // e.g. "סרום"
    let shape: BottleShape
    let tintHex: UInt32
    let keyActive: String     // e.g. "ויטמין C 15%"
    let size: String          // e.g. "30 מ״ל"
    var rating: Int = 4
    var reviews: Int = 0
    var match: Int = 80       // "fits you" percentage
    var why: String = ""
    var howTo: String = ""
    /// Concern codes (Taxonomy ids) this product targets.
    var concerns: [String] = []
    /// Skin types it suits, in the questionnaire's words. Empty means every skin type.
    var skinTypes: [String] = []
    /// Ingredient and texture tags used by the recommender, e.g. "retinoid", "bha", "light", "fragrance".
    var tags: Set<String> = []
    var time: UseTime = .both

    var tint: Color { Color(hex: tintHex) }

    func has(_ tag: String) -> Bool { tags.contains(tag) }
    var isExfoliant: Bool { has("aha") || has("bha") || has("pha") }
    var isRetinoid: Bool { has("retinoid") }
    var isStrong: Bool { has("strong") }
}

/// When a product may be used.
enum UseTime: String, Hashable, Codable {
    case am, pm, both

    func fits(_ part: Daypart) -> Bool {
        switch self {
        case .both: true
        case .am: part == .morning
        case .pm: part == .evening
        }
    }
}

/// The product catalog. The data itself is generated into Catalog.swift.
enum Catalog {
    static func product(_ id: String) -> Product {
        guard let p = all.first(where: { $0.id == id }) else { fatalError("Missing catalog product \(id)") }
        return p
    }

    static let categories = ["ניקוי", "טונר", "אסנס", "סרום", "טיפול ממוקד", "קרם", "עיניים", "הגנה", "מסכות"]
}

enum Daypart: String, CaseIterable, Identifiable, Codable {
    case morning = "בוקר"
    case evening = "ערב"
    var id: String { rawValue }

    /// Which routine fits the time of day: evening from 3 PM.
    static func now(_ date: Date = .now) -> Daypart {
        Calendar.current.component(.hour, from: date) >= 15 ? .evening : .morning
    }
}

/// The dark night mood. Automatic: dark in the evening hours (7 PM to 5 AM) and whenever the evening routine is open.
enum NightMode: String, CaseIterable, Identifiable, Codable {
    case auto, always, off
    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: "אוטומטי"
        case .always: "תמיד"
        case .off: "כבוי"
        }
    }

    static func isEveningHours(_ date: Date) -> Bool {
        let hour = Calendar.current.component(.hour, from: date)
        return hour >= 19 || hour < 5
    }
}

struct RoutineStep: Identifiable, Hashable, Codable {
    var id: String
    let slot: String          // ניקוי, טונר, סרום...
    var product: Product
    var amount: String        // how much / how to apply
    var daysLeftNote: String? = nil
    var needsReorder = false
    var alternatives: [Alternative] = []
    /// Personal "why this for you", written from the user's answers.
    var reason: String? = nil
}

/// The routine a stage was done with, kept when the next stage starts.
struct StageRoutine: Codable, Equatable {
    var morning: [RoutineStep]
    var evening: [RoutineStep]

    var productIDs: Set<String> { Set((morning + evening).map(\.product.id)) }
}

struct Alternative: Identifiable, Hashable, Codable {
    var id: String { product.id }
    let product: Product
    let tradeOff: String
}

enum StageStatus: Equatable, Codable {
    case done(stars: Int)
    case current
    case locked
}

enum RewardKind: Equatable, Codable {
    case points(Int)
    case discount(Int)
    case gift
    case freeShipping
    case giftSet
    case discountGift(Int)

    var title: String {
        switch self {
        case .points(let n): "+\(n) נק׳"
        case .discount(let p): "\(p)% הנחה"
        case .gift: "מוצר מתנה"
        case .freeShipping: "משלוח חינם"
        case .giftSet: "25% הנחה + ערכת מתנה"
        case .discountGift(let p): "\(p)% הנחה + מוצר מתנה"
        }
    }

    /// Discount on everything bought while this stage is active (shop and the next package).
    var discountPercent: Int {
        switch self {
        case .discount(let p), .discountGift(let p): p
        case .giftSet: 25
        default: 0
        }
    }

    var includesGift: Bool {
        switch self {
        case .gift, .giftSet, .discountGift: true
        default: false
        }
    }
}

struct Stage: Identifiable, Equatable, Codable {
    let id: Int               // 1-based
    let name: String
    let weeks: Int            // 4 to 8
    let goal: String
    var status: StageStatus
    let reward: RewardKind
    var price: Int
    /// The area this stage treats, for stages built from the questionnaire.
    var focus: ConcernGroup? = nil
    /// Days added when the skin wasn't ready to move on yet.
    var extraDays: Int? = nil

    var plannedDays: Int { weeks * 7 + (extraDays ?? 0) }
}

/// Where the current stage package is in its life cycle.
enum PackageState: Equatable, Codable {
    case active                 // package arrived, day counter running
    case awaitingDelivery       // bought, day counter not started
}

struct Person: Identifiable, Hashable {
    let id: String
    let name: String
    let handle: String
    let face: Int
    let skin: [String]
    let followers: Int
    let following: Int
    let streak: Int
    var isCreator = false
    /// Public commitment, e.g. "יום 34 מתוך 42 · הרגעה".
    var journey: String? = nil
}

struct Finding: Identifiable {
    let id = UUID()
    let title: String
    /// Normalized position on the photo, 0...1.
    let x: CGFloat
    let y: CGFloat
    let color: Color
    let confidence: Double
}

struct CartLine: Identifiable, Hashable, Codable {
    var id: String { product.id }
    let product: Product
    var quantity: Int
}

struct SuccessEntry: Identifiable {
    let id = UUID()
    let improvements: [String]
    let stars: Int
    let isPublic: Bool
    let date: Date
}
