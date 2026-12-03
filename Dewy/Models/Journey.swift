import Foundation
import UserNotifications

// MARK: - Daily log

/// Which routines were done on one day. Drives the streak, the stage readiness and points.
struct DayLog: Codable, Equatable {
    var morning = false
    var evening = false

    var isFull: Bool { morning && evening }
    var isAny: Bool { morning || evening }
    /// 1 for a full day, 0.5 for half.
    var share: Double { (morning ? 0.5 : 0) + (evening ? 0.5 : 0) }
}

enum DayKey {
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func key(_ date: Date = .now) -> String { formatter.string(from: date) }

    static func date(_ key: String) -> Date? { formatter.date(from: key) }

    /// The key `days` days before `date` (0 = that day).
    static func key(daysBefore days: Int, from date: Date = .now) -> String {
        key(Calendar.current.date(byAdding: .day, value: -days, to: date) ?? date)
    }

    static func daysBetween(_ a: Date, _ b: Date) -> Int {
        let calendar = Calendar.current
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: a), to: calendar.startOfDay(for: b)).day ?? 0
    }
}

struct WeekDay: Identifiable {
    let key: String
    let log: DayLog?
    var id: String { key }
}

/// "My skin is reacting", as reported in the app. 0 mild, 1 moderate, 2 strong.
struct IrritationReport: Codable, Equatable {
    let date: Date
    let level: Int
}

/// How the skin looks at the end of a stage, compared with its start, in the person's own words.
struct StageCheckIn: Codable, Equatable {
    enum Change: Int, Codable, CaseIterable {
        case worse = -1, same = 0, better = 1, muchBetter = 2

        var title: String {
            switch self {
            case .worse: "פחות טוב"
            case .same: "אותו דבר"
            case .better: "קצת יותר טוב"
            case .muchBetter: "הרבה יותר טוב"
            }
        }
    }

    let stageID: Int
    let change: Change
    let improvements: [String]
}

// MARK: - Readiness

/// The next stage opens only when the skin is ready: the planned days are done, the routine was kept,
/// and there was no strong reaction lately. Actives in the next stage work badly on skin that isn't ready.
struct Readiness {
    static let adherenceNeeded = 0.8
    static let calmDays = 14

    let dayInStage: Int
    let plannedDays: Int
    let adherence: Double
    /// Days since the last strong reaction, nil when there was none in this stage.
    let daysSinceStrongReaction: Int?

    var daysDone: Bool { dayInStage >= plannedDays }
    var kept: Bool { adherence >= Self.adherenceNeeded }
    var calm: Bool { (daysSinceStrongReaction ?? Int.max) >= Self.calmDays }
    var isReady: Bool { daysDone && kept && calm }
    var metCount: Int { [daysDone, kept, calm].filter { $0 }.count }

    var adherencePercent: Int { Int((adherence * 100).rounded()) }

    /// What is still missing, in plain words.
    var missing: [String] {
        var out: [String] = []
        if !daysDone { out.append("עוד \(plannedDays - dayInStage) ימים בשלב") }
        if !kept { out.append("התמדה של 80% לפחות (כרגע \(adherencePercent)%)") }
        if !calm, let d = daysSinceStrongReaction { out.append("עוד \(Self.calmDays - d) ימים בלי תגובה חזקה") }
        return out
    }
}

// MARK: - Rewards

/// Each stage unlocks a bigger benefit than the one before, so staying in the program pays more over time.
/// Points expire after a long break.
enum Rewards {
    static let ladder: [RewardKind] = [.discount(5), .discount(10), .discountGift(15), .discount(20), .discountGift(25)]
    static let pointsExpireAfterDays = 90
    /// Warnings go out this many days before points expire.
    static let warningsBefore = [14, 3]
    static var warnAfterDays: Int { pointsExpireAfterDays - (warningsBefore.max() ?? 14) }
    static let pointsPerRoutine = 5
    static let pointsPerfectWeek = 50
    /// Going up a dose level is the hardest step, so it earns the most.
    static let pointsLevelUp = 100

    /// The benefit of stage `index` (0-based) out of `count`; the last stage always gets the gift set.
    static func forStage(_ index: Int, of count: Int) -> RewardKind {
        if index == count - 1 { return .giftSet }
        return ladder[min(index, ladder.count - 1)]
    }
}

// MARK: - Reminders

struct ReminderSettings: Codable, Equatable {
    var morningOn = true
    var morningHour = 8
    var morningMinute = 0
    var eveningOn = true
    var eveningHour = 21
    var eveningMinute = 30
    /// Whether the person was already asked (on Home) to turn reminders on.
    var asked = false
    var allowed = false
}

/// Local notifications: daily routine reminders and a warning before points expire.
enum ReminderScheduler {
    private static let center = UNUserNotificationCenter.current()

    static func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func schedule(_ settings: ReminderSettings, stageName: String) {
        center.removePendingNotificationRequests(withIdentifiers: ["dewy.morning", "dewy.evening"])
        guard settings.allowed else { return }
        if settings.morningOn {
            add(id: "dewy.morning", hour: settings.morningHour, minute: settings.morningMinute,
                title: "שגרת בוקר", body: "ניקוי, טיפול, קרם ו־SPF. שלב ה\(stageName) ממשיך.")
        }
        if settings.eveningOn {
            add(id: "dewy.evening", hour: settings.eveningHour, minute: settings.eveningMinute,
                title: "שגרת ערב", body: "עוד יום ברצף. העור מתחדש בלילה.")
        }
    }

    /// Re-armed on every activity, so it only fires after a real break.
    static func schedulePointsWarning(points: Int, lastActive: Date) {
        let ids = Rewards.warningsBefore.map { "dewy.points.\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids + ["dewy.points"])
        guard points > 0 else { return }
        for daysBefore in Rewards.warningsBefore {
            let fireDate = Calendar.current.date(byAdding: .day, value: Rewards.pointsExpireAfterDays - daysBefore, to: lastActive) ?? lastActive
            let interval = fireDate.timeIntervalSinceNow
            guard interval > 60 else { continue }
            let content = UNMutableNotificationContent()
            content.title = "הנקודות שלך יפוגו בקרוב"
            content.body = "\(points.formatted()) נקודות יפוגו בעוד \(daysBefore) ימים. מספיק לסמן שגרה אחת כדי לשמור עליהן."
            content.sound = .default
            center.add(UNNotificationRequest(identifier: "dewy.points.\(daysBefore)", content: content,
                                             trigger: UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)))
        }
    }

    /// One reminder, on the day the product that runs out first reaches the reorder window.
    static func scheduleReorder(_ supply: Supply) {
        center.removePendingNotificationRequests(withIdentifiers: ["dewy.reorder"])
        let inDays = supply.daysLeft - Supply.reorderWithinDays
        guard inDays >= 1 else { return }
        let content = UNMutableNotificationContent()
        content.title = "הגיע הזמן להזמין שוב"
        content.body = "\(supply.product.name) ייגמר בעוד כ־\(Supply.reorderWithinDays) ימים. מזמינים עכשיו כדי שלא יהיה רווח בשגרה."
        content.sound = .default
        center.add(UNNotificationRequest(identifier: "dewy.reorder", content: content,
                                         trigger: UNTimeIntervalNotificationTrigger(timeInterval: Double(inDays) * 86_400, repeats: false)))
    }

    /// One reminder for the dose ladders: the next weekly check, or a nudge when a level is waiting.
    static func scheduleLadder(_ nudge: (title: String, body: String, at: Date)?, allowed: Bool) {
        center.removePendingNotificationRequests(withIdentifiers: ["dewy.ladder"])
        guard allowed, let nudge else { return }
        let interval = nudge.at.timeIntervalSinceNow
        guard interval > 60 else { return }
        let content = UNMutableNotificationContent()
        content.title = nudge.title
        content.body = nudge.body
        content.sound = .default
        center.add(UNNotificationRequest(identifier: "dewy.ladder", content: content,
                                         trigger: UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)))
    }

    private static func add(id: String, hour: Int, minute: Int, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        var when = DateComponents()
        when.hour = hour
        when.minute = minute
        center.add(UNNotificationRequest(identifier: id, content: content,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true)))
    }
}

// MARK: - The guru

/// Explains every step of the program in plain words: why the order matters, what changed, and why now.
/// Understanding the reason is what keeps people going. Cosmetic guidance only.
enum Guru {
    /// Why this stage has to wait for the one before it.
    static func whyOrder(_ stage: Stage, after previous: Stage?) -> String {
        let need: String
        switch stage.focus {
        case .acne where stage.name != "תחזוקה":
            need = "בשלב ה\(stage.name) נכנסים חומרים פעילים כמו BHA או חומצה אזלאית. הם עובדים טוב רק על עור רגוע עם מחסום חזק, אחרת הם מגרים."
        case .pigment where stage.name != "תחזוקה":
            need = "הבהרה עובדת לאט ודורשת עור שקט: כל פצעון או גירוי חדש משאיר כתם חדש. לכן קודם מרגיעים, ורק אז מבהירים."
        case .aging where stage.name != "תחזוקה":
            need = "רטינול ופפטידים הם החומרים החזקים בתוכנית. העור צריך להתרגל קודם לשגרה קבועה ולחומרים עדינים יותר."
        case .texture where stage.name != "תחזוקה":
            need = "חומצות פילינג מחליקות את המרקם, אבל על עור שעוד מגיב הן מגבירות גירוי. קודם בונים בסיס יציב."
        case .hydration where stage.name != "תחזוקה":
            need = "איזון הלחות נשען על מה שכבר בנינו: עור שלא מגורה שומר לחות טוב יותר."
        case .redness where stage.name != "תחזוקה":
            need = "חיזוק המחסום מגיע לפני חומרים פעילים, כי עור מגורה לא סובל אותם."
        case .eyes where stage.name != "תחזוקה":
            need = "העור סביב העיניים דק ורגיש, אז מוסיפים לו טיפול רק אחרי שהשגרה יציבה."
        default:
            need = "בתחזוקה מצמצמים את השגרה. עושים את זה רק אחרי שהתוצאה יציבה, כדי שהיא לא תיעלם."
        }
        guard let previous else { return need }
        return "כל שלב מכין את העור לבא אחריו. \(need) שלב ה\(previous.name) בונה את הבסיס הזה."
    }

    /// What changed during the stage that just ended, from the person's check-in and their record.
    static func whatChanged(stage: Stage, checkIn: StageCheckIn?, readiness: Readiness, score: (Int, Int)? = nil) -> String {
        var parts: [String] = []
        switch checkIn?.change {
        case .muchBetter: parts.append("העור הגיב מצוין לשלב ה\(stage.name).")
        case .better: parts.append("יש שיפור, והוא ימשיך להתבסס גם בשלב הבא.")
        case .same: parts.append("השינוי עוד לא בולט, וזה קורה: העור מתחדש בערך כל 28 ימים, ולפעמים התוצאה מתגלה בשלב הבא.")
        case .worse: parts.append("העור עוד לא שם. עדיף לתת לו עוד זמן לפני שמוסיפים חומרים חזקים.")
        case nil: break
        }
        if let improvements = checkIn?.improvements, !improvements.isEmpty {
            parts.append("סימנת: " + improvements.joined(separator: ", ") + ".")
        }
        if case let (before, after)? = score, after > before {
            parts.append("ציון העור עלה מ־\(before) ל־\(after).")
        }
        parts.append("התמדת ב־\(readiness.adherencePercent)% מהימים במשך \(readiness.dayInStage) ימים\(readiness.kept ? ", ולכן אפשר לסמוך על התוצאה." : ".")")
        if readiness.calm { parts.append("לא הייתה תגובה חזקה בשבועיים האחרונים, סימן שהמחסום יציב.") }
        return parts.joined(separator: " ")
    }

    /// Why moving to the next stage now makes sense, and what it adds.
    static func whyNow(next: Stage, kept: Int) -> String {
        let adds: String
        switch next.name == "תחזוקה" ? nil : next.focus {
        case .acne: adds = "אפשר להכניס חומצה אזלאית או BHA שמנקים את הנקבוביות לעומק."
        case .pigment: adds = "אפשר להתחיל להבהיר עם ויטמין C, ארבוטין או חומצה טרנקסמית, בלי לגרום לכתמים חדשים."
        case .aging: adds = "אפשר להכניס רטינול בהדרגה, פעמיים בשבוע בהתחלה."
        case .texture: adds = "אפשר להוסיף חומצות פילינג עדינות כדי להחליק את המרקם."
        case .hydration: adds = "מוסיפים שכבות לחות שמאזנות את העור לאורך היום."
        case .redness: adds = "מחזקים את המחסום עם סנטלה וצרמידים לפני הצעד הבא."
        case .eyes: adds = "מוסיפים טיפול ממוקד לאזור העיניים."
        case nil: adds = "מצמצמים לשגרה קצרה ששומרת על התוצאה."
        }
        let keeps = kept > 0 ? " \(kept) מוצרים שעבדו לך ממשיכים איתך, ומתחלף רק מה שצריך." : ""
        return "עכשיו, כשהבסיס יציב, \(adds)\(keeps)"
    }

    /// Advice when the skin isn't ready yet.
    static func notReady(_ readiness: Readiness) -> String {
        if !readiness.calm {
            return "העור הגיב חזק לאחרונה. עוברים לשלב הבא רק אחרי שבועיים רגועים, אחרת החומרים החדשים יגרו עוד יותר."
        }
        if !readiness.kept {
            return "כדי לדעת אם השלב עבד, צריך שגרה קבועה. עוד שבוע של התמדה ייתן לעור את הבסיס שהשלב הבא צריך."
        }
        return "השלב עוד לא הסתיים. התוצאות של כל שלב נבנות לאט, ושלב שנחתך באמצע לא מכין את העור לבא."
    }
}

// MARK: - Supply and reorder

/// How long a product lasts, from its size, how much one use takes, how often it's used,
/// and how often the routine was actually done since it was opened.
struct Supply {
    let product: Product
    let daysLeft: Int
    let percentLeft: Double

    static let reorderWithinDays = 10

    var shouldReorder: Bool { daysLeft <= Self.reorderWithinDays }
    var note: String {
        if daysLeft <= 0 { return "כנראה נגמר" }
        if daysLeft < 14 { return "נשארו ~\(daysLeft) ימים" }
        return "נשארו ~\(daysLeft / 7) שבועות"
    }

    /// Millilitres (or grams) in the package, from its size label.
    static func volume(_ p: Product) -> Double? {
        let digits = p.size.split(whereSeparator: { !($0.isNumber || $0 == ".") }).first.flatMap { Double($0) }
        guard let digits, p.size.contains("מ״ל") || p.size.contains("גר") else { return nil }
        return digits
    }

    /// Amount per use, by product type.
    static func perUse(_ p: Product) -> Double {
        if p.has("oil") && p.category == "ניקוי" { return 2.0 }
        switch p.category {
        case "ניקוי": return 1.0
        case "טונר": return 1.5
        case "אסנס": return 1.0
        case "סרום", "טיפול ממוקד": return 0.3
        case "קרם": return 0.5
        case "עיניים": return 0.1
        case "הגנה": return 1.2
        default: return 1.0
        }
    }

    /// Uses per week: steps per day, or the ladder frequency for a laddered active.
    static func usesPerWeek(_ p: Product, inMorning: Bool, inEvening: Bool, level: Int?) -> Double {
        if let found = ActiveFamily.of(p), let level {
            let frequency = found.family.level(level).frequency
            if frequency.contains("פעמיים בשבוע") { return 2 }
            if frequency.contains("3 פעמים") { return 3 }
            if frequency.contains("ערב כן") { return 3.5 }
            if frequency.contains("בוקר וערב") { return 14 }
            return 7
        }
        return 7 * Double((inMorning ? 1 : 0) + (inEvening ? 1 : 0))
    }
}

// MARK: - Face scans over time

/// The numbers from one face scan, kept to compare stage with stage. The photo itself is never saved.
struct ScanRecord: Codable, Equatable {
    let date: Date
    /// The stage that was ending when the scan was taken; nil for the first scan.
    let stageID: Int?
    /// Metric id to 0...1, higher means more visible (see FaceAnalyzer).
    let metrics: [String: Double]
    let skinScore: Int
    /// A made-up follow-up for devices without a camera (the simulator).
    var isDemo: Bool? = nil

    init(date: Date = .now, stageID: Int?, metrics: [String: Double], skinScore: Int? = nil, isDemo: Bool? = nil) {
        self.date = date
        self.stageID = stageID
        self.metrics = metrics
        self.skinScore = skinScore ?? Self.score(metrics)
        self.isDemo = isDemo
    }

    init(_ analysis: FaceAnalysis, stageID: Int?) {
        self.init(stageID: stageID,
                  metrics: Dictionary(analysis.metrics.map { ($0.id, $0.value) }, uniquingKeysWith: { a, _ in a }),
                  skinScore: analysis.skinScore)
    }

    /// Same formula as FaceAnalyzer: the three most visible signs pull the score down.
    static func score(_ metrics: [String: Double]) -> Int {
        let top = metrics.values.sorted(by: >).prefix(3)
        let s = Int((100 - 45 * top.reduce(0, +) / Double(max(top.count, 1))).rounded())
        return min(98, max(40, s))
    }

    struct Sign {
        let id: String
        let title: String
        /// The concern this sign stands for in the questionnaire.
        let concernID: String
        let group: ConcernGroup
        /// The chip in the re-fit questionnaire that this sign backs up.
        let improvement: String
    }

    static let signs: [Sign] = [
        Sign(id: "redness", title: "אדמומיות", concernID: "redness", group: .redness, improvement: "פחות אדמומיות"),
        Sign(id: "redSpots", title: "פצעונים אדומים", concernID: "acne_inflammatory", group: .acne, improvement: "פחות פצעונים"),
        Sign(id: "darkSpots", title: "כתמים כהים", concernID: "pih", group: .pigment, improvement: "גוון אחיד"),
        Sign(id: "shine", title: "ברק ושומניות", concernID: "oiliness", group: .hydration, improvement: "פחות שומני"),
        Sign(id: "texture", title: "מרקם ונקבוביות", concernID: "enlarged_pores", group: .texture, improvement: "נקבוביות קטנות"),
        Sign(id: "darkCircles", title: "עיגולים כהים", concernID: "dark_circles", group: .eyes, improvement: ""),
    ]

    /// Same thresholds as FaceAnalyzer findings: 1 mild, 2 moderate, 3 marked.
    static func severity(_ value: Double) -> Int { value >= 0.75 ? 3 : value >= 0.55 ? 2 : value >= 0.35 ? 1 : 0 }

    /// A follow-up for the simulator: the signs the routine works on went down a little.
    func demoFollowUp(stageID: Int) -> ScanRecord {
        let factor: [String: Double] = ["redness": 0.7, "redSpots": 0.75, "darkSpots": 0.9, "shine": 0.85, "texture": 0.95, "darkCircles": 1]
        var next: [String: Double] = [:]
        for (id, value) in metrics { next[id] = (value * (factor[id] ?? 1) * 100).rounded() / 100 }
        return ScanRecord(stageID: stageID, metrics: next, isDemo: true)
    }
}

/// One sign, before and after.
struct ScanChange: Identifiable {
    let sign: ScanRecord.Sign
    let before: Double
    let after: Double
    var id: String { sign.id }
    /// Percent better (positive) or worse (negative). Every sign is better when it is lower.
    var percent: Int { before > 0.01 ? Int(((before - after) / before * 100).rounded()) : 0 }
    var improved: Bool { percent >= 8 }
    var worse: Bool { percent <= -8 }

    var label: String {
        if improved { return "השתפר ב־\(percent)%" }
        if worse { return "החמיר ב־\(-percent)%" }
        return "ללא שינוי"
    }

    /// Two scans side by side, the biggest improvement first.
    static func between(_ before: ScanRecord, _ after: ScanRecord) -> [ScanChange] {
        ScanRecord.signs.compactMap { sign in
            guard let a = before.metrics[sign.id], let b = after.metrics[sign.id] else { return nil }
            return ScanChange(sign: sign, before: a, after: b)
        }
        .sorted { $0.percent > $1.percent }
    }
}
