import SwiftUI
import Observation

/// A fine-grained skin concern from the spec's taxonomy (section 5.1).
struct Concern: Identifiable, Hashable {
    let id: String          // ConcernCode, e.g. "acne_comedonal_closed"
    let title: String
    let hint: String
    let group: ConcernGroup
    var referToDoctor = false
}

enum ConcernGroup: String, CaseIterable, Identifiable, Codable {
    case acne = "אקנה ופצעונים"
    case pigment = "כתמים וגוון"
    case aging = "סימני גיל"
    case texture = "נקבוביות ומרקם"
    case hydration = "לחות ושומניות"
    case redness = "אדמומיות ורגישות"
    case eyes = "אזור העיניים"
    var id: String { rawValue }

    var icon: String {
        switch self {
        case .acne: "circle.dotted"
        case .pigment: "sun.max"
        case .aging: "waveform.path"
        case .texture: "circle.grid.3x3"
        case .hydration: "drop"
        case .redness: "flame"
        case .eyes: "eye"
        }
    }
}

enum Taxonomy {
    static let all: [Concern] = [
        Concern(id: "acne_comedonal_closed", title: "בליטות קטנות מתחת לעור", hint: "קומדונים סגורים, בעיקר במצח ובסנטר", group: .acne),
        Concern(id: "acne_comedonal_open", title: "נקודות שחורות", hint: "קומדונים פתוחים, בעיקר באף", group: .acne),
        Concern(id: "acne_inflammatory", title: "פצעונים אדומים", hint: "פצעונים מודלקים, לפעמים עם מוגלה", group: .acne),
        Concern(id: "acne_hormonal", title: "פצעונים בסנטר ובלסת", hint: "מופיעים לפני המחזור או בתקופות לחץ", group: .acne),
        Concern(id: "acne_cystic", title: "פצעונים עמוקים וכואבים", hint: "מתחת לעור, נשארים זמן רב", group: .acne, referToDoctor: true),
        Concern(id: "pie", title: "סימנים אדומים אחרי פצעונים", hint: "כתמים ורודים־אדומים שנשארים", group: .pigment),
        Concern(id: "pih", title: "סימנים חומים אחרי פצעונים", hint: "כתמים כהים במקום שהיה פצעון", group: .pigment),
        Concern(id: "solar_lentigines", title: "כתמי שמש", hint: "כתמים חומים מוגדרים, בלחיים ובמצח", group: .pigment),
        Concern(id: "melasma", title: "כתמים הורמונליים (מלזמה)", hint: "כתמים סימטריים, לפעמים מהריון או גלולות", group: .pigment),
        Concern(id: "dullness", title: "עור עמום", hint: "חסר זוהר, גוון לא אחיד", group: .pigment),
        Concern(id: "scars_atrophic", title: "צלקות שקועות", hint: "גומות קטנות אחרי אקנה", group: .texture, referToDoctor: true),
        Concern(id: "enlarged_pores", title: "נקבוביות מורחבות", hint: "בעיקר באף ובלחיים", group: .texture),
        Concern(id: "rough_texture", title: "מרקם מחוספס", hint: "העור לא חלק למגע", group: .texture),
        Concern(id: "fine_lines", title: "קמטוטים", hint: "קווים דקים, למשל ליד העיניים", group: .aging),
        Concern(id: "wrinkles", title: "קמטים", hint: "קווים עמוקים יותר במצח או סביב הפה", group: .aging),
        Concern(id: "laxity", title: "אובדן מוצקות", hint: "העור פחות גמיש וצונח מעט", group: .aging),
        Concern(id: "dryness", title: "יובש וקילופים", hint: "העור מתקלף או מרגיש מתוח", group: .hydration),
        Concern(id: "dehydration", title: "עור צמא", hint: "מרגיש מתוח אבל גם שומני", group: .hydration),
        Concern(id: "oiliness", title: "שומניות וברק", hint: "ברק במהלך היום, בעיקר באזור T", group: .hydration),
        Concern(id: "redness", title: "אדמומיות", hint: "בלחיים או סביב האף", group: .redness),
        Concern(id: "compromised_barrier", title: "עור שצורב מכל מוצר", hint: "עקצוץ, צריבה או אדמומיות ממוצרים", group: .redness),
        Concern(id: "rosacea", title: "הסמקה שחוזרת (רוזציאה)", hint: "אדמומיות שמתלקחת מחום, אלכוהול או אוכל חריף", group: .redness),
        Concern(id: "dark_circles", title: "עיגולים כהים", hint: "מתחת לעיניים", group: .eyes),
        Concern(id: "puffiness", title: "נפיחות מתחת לעיניים", hint: "בעיקר בבוקר", group: .eyes),
    ]

    static func concern(_ id: String) -> Concern? { all.first { $0.id == id } }
    static func inGroup(_ group: ConcernGroup) -> [Concern] { all.filter { $0.group == group } }
}

/// What the AI scan "saw", with confidence. Thresholds from the spec:
/// ≥ 0.7 prefilled as found, 0.4–0.7 asked as a question, < 0.4 dropped.
struct AIFinding: Identifiable, Hashable {
    var id: String { concernID }
    let concernID: String
    let region: String
    let severity: Int
    let confidence: Double

    var isPrefilled: Bool { confidence >= 0.7 }
    var isQuestion: Bool { confidence >= 0.4 && confidence < 0.7 }
}

enum AIAnswer: String, CaseIterable, Codable {
    case yes = "כן, נכון"
    case no = "לא"
    case unsure = "לא בטוחה"
}

enum SeverityLevel {
    static let titles = ["אין", "קל", "בינוני", "חזק"]
}

/// Every answer in the questionnaire. Prefilled from the (mock) AI scan.
@Observable
final class QuizAnswers {
    var gender = "אישה"
    var ageBand = "25–34"

    var skinType = "מעורב"
    var feelAfterCleansing = "שומני באזור T עד הצהריים"

    var aiAnswers: [String: AIAnswer] = [:]

    /// Areas to work on, most urgent first (max 4). Each one becomes a stage of the program, in this order.
    var ranking: [ConcernGroup] = []
    var mainConcernGroup: ConcernGroup { ranking.first ?? .acne }
    /// concern id → severity 1...3 (0 or missing = none)
    var severity: [String: Int] = [:]

    // Branching follow-ups
    var acneFrequency = "כמה פעמים בחודש"
    var acneTrigger: Set<String> = []
    var pigmentCause = "שמש"
    var agingArea: Set<String> = ["סביב העיניים"]
    var rednessTriggers: Set<String> = []
    var dryWhen = "כל השנה"

    var reactionToActives = "לפעמים מגורה בהתחלה, אבל מסתדרת"
    var reactedTo: Set<String> = []
    var allergies = ""

    var currentProducts: Set<String> = ["ניקוי", "קרם לחות"]
    var prescriptions: Set<String> = []

    var pregnancy = "לא"
    var conditions: Set<String> = []

    var city = "ישראל"   // filled from the location, never asked
    /// Live weather and air quality, when the person shared their location.
    var localEnvironment: LocalEnvironment?
    var sunHabit = "מורחת קרם הגנה בבוקר ולא מחדשת"
    var water = "משתדלת, לא תמיד מצליחה"
    var sleep = "6–7 שעות"
    var makeup = "לפעמים"

    var routineStyle = "שגרה מאוזנת"
    var minutes = "5–10 דקות"
    /// No budget question any more: the routine is built from fit, not a price cap.
    var budget = 100_000.0
    var fragranceFree = true

    /// Results of the on-device photo analysis, when a real photo was taken.
    var photoAnalysis: FaceAnalysis?
    /// Findings from an earlier photo, restored after relaunch (the photo itself is never stored).
    var savedFindings: [AIFinding]?

    static let maxRanked = 4

    init() {
        for f in Mock.aiFindings where f.isPrefilled {
            severity[f.concernID] = f.severity
        }
    }

    /// Replace the mock AI findings with what the photo analysis measured.
    func apply(_ analysis: FaceAnalysis) {
        photoAnalysis = analysis
        aiAnswers = [:]
        for f in Mock.aiFindings where f.isPrefilled { severity[f.concernID] = nil }
        for f in analysis.findings where f.isPrefilled { severity[f.concernID] = f.severity }
    }

    /// What the scan found: the real photo analysis when there is one, otherwise the demo findings.
    var aiFindings: [AIFinding] { photoAnalysis?.findings ?? savedFindings ?? Mock.aiFindings }

    func toggleRank(_ group: ConcernGroup) {
        if let i = ranking.firstIndex(of: group) { ranking.remove(at: i) }
        else if ranking.count < Self.maxRanked { ranking.append(group) }
    }

    /// The concern that stands for a group: the most severe one the person marked, or the group's typical one.
    func goal(for group: ConcernGroup) -> String {
        let marked = Taxonomy.inGroup(group).filter { (severity[$0.id] ?? 0) > 0 && !$0.referToDoctor }
        if let top = marked.max(by: { (severity[$0.id] ?? 0) < (severity[$1.id] ?? 0) }) { return top.id }
        switch group {
        case .acne: return "acne_inflammatory"
        case .pigment: return "pih"
        case .aging: return "fine_lines"
        case .texture: return "enlarged_pores"
        case .hydration: return skinType == "יבש" ? "dryness" : "dehydration"
        case .redness: return "redness"
        case .eyes: return "dark_circles"
        }
    }

    /// Ranked concern ids: one per ranked area, in the person's order.
    var effectiveGoals: [String] {
        if ranking.isEmpty { return selectedConcerns.sorted { (severity[$0.id] ?? 0) > (severity[$1.id] ?? 0) }.prefix(3).map(\.id) }
        return ranking.map { goal(for: $0) }
    }

    /// Skin type, worked out from the "how does it feel" answer when the person doesn't know.
    /// The "after cleansing" test is more reliable than a guess or the photo, so it wins when it is clear.
    var effectiveSkinType: String {
        if skinType == "רגיש" { return skinType }
        switch feelAfterCleansing {
        case "מתוח ויבש": return "יבש"
        case "שומני בכל הפנים": return "שמן"
        case "שומני באזור T עד הצהריים": return "מעורב"
        default: return skinType == "לא יודעת" ? "רגיל" : skinType
        }
    }

    var sensitivityText: String? {
        if reactionToActives.hasPrefix("רגישה מאוד") || skinType == "רגיש" { return "רגיש מאוד" }
        if reactionToActives.hasPrefix("לפעמים") { return "רגיש במידה" }
        return nil
    }

    // MARK: Derived

    var selectedConcerns: [Concern] {
        Taxonomy.all.filter { (severity[$0.id] ?? 0) > 0 }
    }

    var isChild: Bool { ageBand == "מתחת ל־13" }
    var isTeen: Bool { ageBand == "13–17" }
    var isPregnant: Bool { pregnancy != "לא" }

    /// Hard safety flags (spec 5.3 and 5.7). Never learned away.
    var safetyFlags: [(icon: String, text: String)] {
        var flags: [(icon: String, text: String)] = []
        if isPregnant { flags.append(("figure.and.child.holdinghands", "הריון או הנקה: בלי רטינואידים מכל סוג, וחומרים חזקים רק אחרי התייעצות עם רופא/ה")) }
        if isTeen { flags.append(("person.badge.shield.checkmark", "גיל 13–17: שגרה עדינה, בלי רטינול, ויטמין C חזק או אנטי־אייג׳ינג. ההורה מאשר רכישות")) }
        if conditions.contains("רוזציאה") || (severity["rosacea"] ?? 0) > 0 { flags.append(("flame", "רוזציאה: בשלבים 1–2 בלי חומצות, רטינואידים וויטמין C טהור")) }
        if (severity["compromised_barrier"] ?? 0) > 0 || reactionToActives.hasPrefix("רגישה מאוד") { flags.append(("shield", "עור רגיש: מתחילים בחיזוק מחסום העור, ריכוזים נמוכים ובלי בישום")) }
        if (severity["acne_cystic"] ?? 0) > 0 || (severity["scars_atrophic"] ?? 0) > 0 { flags.append(("stethoscope", "פצעונים עמוקים או צלקות: מומלץ להראות לרופא/ת עור. נבנה בינתיים שגרה עדינה")) }
        if !prescriptions.isEmpty && !prescriptions.contains("אין") { flags.append(("pills", "טיפול במרשם: לא נוסיף חומרים פעילים שמתנגשים בו. כדאי לעדכן את הרופא/ה")) }
        if conditions.contains("אקזמה") { flags.append(("hand.raised", "אקזמה: מוצרים בלי בישום ועם רכיבי הרגעה")) }
        return flags
    }

    var cityClimate: Climate {
        if let e = localEnvironment {
            return Climate(uv: Int(e.uvMax.rounded()), humidity: e.humidity, pollution: e.pollution,
                           temperature: Int(e.temperature.rounded()), aqi: e.aqi, isLive: true)
        }
        switch city {
        case "תל אביב", "חיפה", "אשדוד": return Climate(uv: 9, humidity: 72, pollution: .moderate)
        case "נתניה": return Climate(uv: 9, humidity: 72, pollution: .low)
        case "ירושלים": return Climate(uv: 8, humidity: 45, pollution: .moderate)
        case "צפת": return Climate(uv: 8, humidity: 45, pollution: .low)
        case "באר שבע": return Climate(uv: 11, humidity: 25, pollution: .high)
        case "אילת": return Climate(uv: 11, humidity: 25, pollution: .low)
        default: return Climate(uv: 9, humidity: 60, pollution: .moderate)
        }
    }

    /// One-line skin profile, e.g. "עור מעורב, רגיש במידה. לפי סדר: ..."
    var profileLine: String {
        var parts = ["עור \(effectiveSkinType)"]
        if let sensitivityText { parts.append(sensitivityText) }
        let goalText = effectiveGoals.compactMap { id -> String? in
            guard let c = Taxonomy.concern(id) else { return nil }
            let level = severity[id] ?? 0
            return level > 0 ? "\(c.title) (\(SeverityLevel.titles[level]))" : c.title
        }
        return parts.joined(separator: ", ") + (goalText.isEmpty ? "" : ". לפי סדר העדיפות: " + goalText.joined(separator: ", "))
    }
}
