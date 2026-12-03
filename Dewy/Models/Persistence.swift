import Foundation
import UIKit

/// Everything that must survive closing the app, saved as one JSON file in Application Support.
/// Photos are never saved here; only the questionnaire answers derived from them.
struct SavedState: Codable {
    var version = 1
    var stages: [Stage]
    var currentStageIndex: Int
    var dayInStage: Int
    var packageState: PackageState
    var packageArrivedOn: String
    var purchasedAt: Date?
    var morning: [RoutineStep]
    var evening: [RoutineStep]
    var doneSteps: Set<String>
    var points: Int
    var cart: [CartLine]
    var hasConsented: Bool
    var hasScanned: Bool
    var quizIndex: Int
    var quiz: QuizSnapshot
    // Added with the journey features; optional so older saves still load.
    var dayLog: [String: DayLog]?
    var irritations: [IrritationReport]?
    var checkIns: [StageCheckIn]?
    var reminders: ReminderSettings?
    var lastActiveAt: Date?
    var lastOpenedDay: String?
    var perfectWeeks: [String]?
    var pointsAwarded: Set<String>?
    var sharesProgress: Bool?
    var disliked: Set<String>?
    var ladders: [ActiveFamily: ActiveProgress]?
    var supplyStart: [String: Date]?
    var pendingPackage: Set<String>?
    var profileUpdatedAt: Date?
    var profileUpdatedBy: String?
    var scans: [ScanRecord]?
    var stageRoutines: [Int: StageRoutine]?
    var levelUpSnoozed: [ActiveFamily: Date]?
    var levelUpPostponed: [ActiveFamily: Int]?
    var profileName: String?
    var profileHandle: String?
    var profileBio: String?
    var hasAccount: Bool?
    var accountEmail: String?
    var nightMode: NightMode?
    var shelf: [ShelfItem]?
}

struct QuizSnapshot: Codable {
    var gender: String
    var ageBand: String
    var skinType: String
    var feelAfterCleansing: String
    var aiAnswers: [String: AIAnswer]
    var ranking: [ConcernGroup]
    var severity: [String: Int]
    var acneFrequency: String
    var acneTrigger: Set<String>
    var pigmentCause: String
    var agingArea: Set<String>
    var rednessTriggers: Set<String>
    var dryWhen: String
    var reactionToActives: String
    var reactedTo: Set<String>
    var allergies: String
    var currentProducts: Set<String>
    var prescriptions: Set<String>
    var pregnancy: String
    var conditions: Set<String>
    var city: String
    var localEnvironment: LocalEnvironment?
    var sunHabit: String
    var water: String
    var sleep: String
    var makeup: String
    var routineStyle: String
    var minutes: String
    var budget: Double
    var fragranceFree: Bool
    var scannedFindings: [SavedFinding]?
}

/// The numbers from a photo analysis, without the photo.
struct SavedFinding: Codable {
    let concernID: String
    let region: String
    let severity: Int
    let confidence: Double
}

extension QuizAnswers {
    var snapshot: QuizSnapshot {
        QuizSnapshot(gender: gender, ageBand: ageBand, skinType: skinType, feelAfterCleansing: feelAfterCleansing,
                     aiAnswers: aiAnswers, ranking: ranking, severity: severity, acneFrequency: acneFrequency,
                     acneTrigger: acneTrigger, pigmentCause: pigmentCause, agingArea: agingArea, rednessTriggers: rednessTriggers,
                     dryWhen: dryWhen, reactionToActives: reactionToActives, reactedTo: reactedTo, allergies: allergies,
                     currentProducts: currentProducts, prescriptions: prescriptions, pregnancy: pregnancy, conditions: conditions,
                     city: city, localEnvironment: localEnvironment, sunHabit: sunHabit, water: water, sleep: sleep, makeup: makeup,
                     routineStyle: routineStyle, minutes: minutes, budget: budget, fragranceFree: fragranceFree,
                     scannedFindings: photoAnalysis?.findings.map {
                         SavedFinding(concernID: $0.concernID, region: $0.region, severity: $0.severity, confidence: $0.confidence)
                     })
    }

    func restore(_ s: QuizSnapshot) {
        gender = s.gender; ageBand = s.ageBand; skinType = s.skinType; feelAfterCleansing = s.feelAfterCleansing
        aiAnswers = s.aiAnswers; ranking = s.ranking; severity = s.severity
        acneFrequency = s.acneFrequency; acneTrigger = s.acneTrigger; pigmentCause = s.pigmentCause
        agingArea = s.agingArea; rednessTriggers = s.rednessTriggers; dryWhen = s.dryWhen
        reactionToActives = s.reactionToActives; reactedTo = s.reactedTo; allergies = s.allergies
        currentProducts = s.currentProducts; prescriptions = s.prescriptions; pregnancy = s.pregnancy; conditions = s.conditions
        city = s.city; localEnvironment = s.localEnvironment; sunHabit = s.sunHabit; water = s.water; sleep = s.sleep; makeup = s.makeup
        routineStyle = s.routineStyle; minutes = s.minutes; fragranceFree = s.fragranceFree
        savedFindings = s.scannedFindings?.map {
            AIFinding(concernID: $0.concernID, region: $0.region, severity: $0.severity, confidence: $0.confidence)
        }
    }
}

enum StateStore {
    private static var url: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("dewy-state.json")
    }

    static func load() -> SavedState? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(SavedState.self, from: data)
    }

    static func save(_ state: SavedState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: url, options: [.atomic, .completeFileProtection])
    }

    static func clear() {
        try? FileManager.default.removeItem(at: url)
    }
}

/// The profile photo the person picked from their gallery: one small JPEG in Application Support, on the phone only.
enum AvatarStore {
    private static var url: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("avatar.jpg")
    }

    static func load() -> UIImage? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    /// Saves a square, 400-point copy and returns it.
    @discardableResult
    static func save(_ image: UIImage) -> UIImage {
        let side: CGFloat = 400
        let source = image.size
        let scale = side / max(1, min(source.width, source.height))
        let drawn = CGSize(width: source.width * scale, height: source.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let square = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            image.draw(in: CGRect(x: (side - drawn.width) / 2, y: (side - drawn.height) / 2, width: drawn.width, height: drawn.height))
        }
        if let data = square.jpegData(compressionQuality: 0.85) {
            try? data.write(to: url, options: [.atomic, .completeFileProtection])
        }
        return square
    }

    static func delete() {
        try? FileManager.default.removeItem(at: url)
    }
}
