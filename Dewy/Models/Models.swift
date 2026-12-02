import SwiftUI

struct Product: Identifiable, Hashable {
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

    var tint: Color { Color(hex: tintHex) }
}

enum Daypart: String, CaseIterable, Identifiable {
    case morning = "בוקר"
    case evening = "ערב"
    var id: String { rawValue }
}

struct RoutineStep: Identifiable, Hashable {
    var id: String
    let slot: String          // ניקוי, טונר, סרום...
    var product: Product
    let amount: String        // how much / how to apply
    var daysLeftNote: String? = nil
    var needsReorder = false
    var alternatives: [Alternative] = []
    /// Personal "why this for you", written from the user's answers.
    var reason: String? = nil
}

struct Alternative: Identifiable, Hashable {
    var id: String { product.id }
    let product: Product
    let tradeOff: String
}

enum StageStatus: Equatable {
    case done(stars: Int)
    case current
    case locked
}

enum RewardKind: Equatable {
    case points(Int)
    case discount(Int)
    case gift
    case freeShipping
    case giftSet

    var title: String {
        switch self {
        case .points(let n): "+\(n) נק׳"
        case .discount(let p): "\(p)% הנחה"
        case .gift: "מוצר מתנה"
        case .freeShipping: "משלוח חינם"
        case .giftSet: "ערכת מתנה"
        }
    }
}

struct Stage: Identifiable, Equatable {
    let id: Int               // 1-based
    let name: String
    let weeks: Int            // 4 to 8
    let goal: String
    var status: StageStatus
    let reward: RewardKind
    var price: Int

    var plannedDays: Int { weeks * 7 }
}

/// Where the current stage package is in its life cycle.
enum PackageState: Equatable {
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

struct CartLine: Identifiable, Hashable {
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
