import SwiftUI

/// Sample data for the first version. Brands, prices and people are placeholders.
enum Mock {
    // MARK: Products

    // Products used by the demo screens (the current stage routine, cart, creator picks).
    // All of them come from the real catalog in Catalog.swift.
    static let riceCleanser = Catalog.product("roundlab-dokdo-cleanser")
    static let plumToner = Catalog.product("anua-heartleaf-77-toner")
    static let vitaminC = Catalog.product("klairs-vitamin-drop")
    static let centellaCream = Catalog.product("skin1004-centella-cream")
    static let spf = Catalog.product("boj-relief-sun")
    static let niacinamide = Catalog.product("boj-glow-serum")
    static let seaweedMask = Catalog.product("torriden-divein-mask")
    static let riceToner = Catalog.product("imfrom-rice-toner")
    static let eyeCream = Catalog.product("isntree-tw-real-eye")
    static let pureC = Catalog.product("goodal-tangerine-vitac")
    static let brightAmpoule = Catalog.product("bywishtrend-vitc-215")
    static let bhaToner = Catalog.product("cosrx-aha-bha-toner")
    static let gelCream = Catalog.product("isntree-aqua-gel")
    static let mugwort = Catalog.product("imfrom-mugwort-mask")

    static var catalog: [Product] { Catalog.all }

    static let shopCategories = ["מתאים לי", "ניקוי", "טונרים", "אסנסים", "סרומים", "טיפול ממוקד", "קרמים", "עיניים", "הגנה", "מסכות"]

    // MARK: Routine (stage 3, brightening)

    static let morning: [RoutineStep] = [
        RoutineStep(id: "m1", slot: "ניקוי", product: riceCleanser, amount: "כמות של אפונה, לעסות דקה ולשטוף", daysLeftNote: "נשאר ~5 שב׳",
                    alternatives: [Alternative(product: bhaToner, tradeOff: "לעור שמן יותר")]),
        RoutineStep(id: "m2", slot: "טונר", product: plumToner, amount: "לטפוח בכפות הידיים עד ספיגה", daysLeftNote: "נשאר ~6 שב׳"),
        RoutineStep(id: "m3", slot: "סרום", product: vitaminC, amount: "2–3 טיפות, לחכות דקה לפני הקרם", daysLeftNote: "נשאר ~3 שב׳",
                    alternatives: [Alternative(product: pureC, tradeOff: "זול יותר, עדין יותר"),
                                   Alternative(product: brightAmpoule, tradeOff: "חזק יותר, לעור לא רגיש")]),
        RoutineStep(id: "m4", slot: "קרם", product: centellaCream, amount: "שכבה דקה, כולל צוואר",
                    alternatives: [Alternative(product: gelCream, tradeOff: "מרקם ג׳ל קליל")]),
        RoutineStep(id: "m5", slot: "SPF", product: spf, amount: "2 אצבעות, אחרון תמיד", needsReorder: true),
    ]

    static let evening: [RoutineStep] = [
        RoutineStep(id: "e1", slot: "ניקוי", product: riceCleanser, amount: "כמות של אפונה, לעסות דקה ולשטוף"),
        RoutineStep(id: "e2", slot: "טונר", product: plumToner, amount: "לטפוח בכפות הידיים עד ספיגה"),
        RoutineStep(id: "e3", slot: "סרום", product: niacinamide, amount: "2–3 טיפות"),
        RoutineStep(id: "e4", slot: "קרם", product: centellaCream, amount: "שכבה נדיבה יותר בערב"),
    ]

    /// The routines of the demo's finished stages (איזון, הרגעה), for the map.
    static var demoStageRoutines: [Int: StageRoutine] {
        let supple = Catalog.product("klairs-supple-toner")
        let heartleafAmpoule = Catalog.product("anua-heartleaf-80-ampoule")
        let wash = "כמות של אפונה, לעסות דקה ולשטוף"
        let pat = "לטפוח בכפות הידיים עד ספיגה"
        return [
            1: StageRoutine(
                morning: [
                    RoutineStep(id: "s1m1", slot: "ניקוי", product: riceCleanser, amount: wash),
                    RoutineStep(id: "s1m2", slot: "טונר", product: supple, amount: pat),
                    RoutineStep(id: "s1m3", slot: "קרם", product: gelCream, amount: "שכבה דקה"),
                    RoutineStep(id: "s1m4", slot: "SPF", product: spf, amount: "2 אצבעות, אחרון תמיד"),
                ],
                evening: [
                    RoutineStep(id: "s1e1", slot: "ניקוי", product: riceCleanser, amount: wash),
                    RoutineStep(id: "s1e2", slot: "טונר", product: supple, amount: pat),
                    RoutineStep(id: "s1e3", slot: "קרם", product: gelCream, amount: "שכבה דקה"),
                ]),
            2: StageRoutine(
                morning: [
                    RoutineStep(id: "s2m1", slot: "ניקוי", product: riceCleanser, amount: wash),
                    RoutineStep(id: "s2m2", slot: "טונר", product: plumToner, amount: pat),
                    RoutineStep(id: "s2m3", slot: "סרום", product: heartleafAmpoule, amount: "2–3 טיפות"),
                    RoutineStep(id: "s2m4", slot: "קרם", product: centellaCream, amount: "שכבה דקה, כולל צוואר"),
                    RoutineStep(id: "s2m5", slot: "SPF", product: spf, amount: "2 אצבעות, אחרון תמיד"),
                ],
                evening: [
                    RoutineStep(id: "s2e1", slot: "ניקוי", product: riceCleanser, amount: wash),
                    RoutineStep(id: "s2e2", slot: "טונר", product: plumToner, amount: pat),
                    RoutineStep(id: "s2e3", slot: "סרום", product: heartleafAmpoule, amount: "2–3 טיפות"),
                    RoutineStep(id: "s2e4", slot: "קרם", product: centellaCream, amount: "שכבה נדיבה יותר בערב"),
                ]),
        ]
    }

    // MARK: Program

    static let stages: [Stage] = [
        Stage(id: 1, name: "איזון", weeks: 4, goal: "ניקוי עדין, לחות והגנה. בסיס יציב לעור.", status: .done(stars: 5), reward: .discount(5), price: 239, focus: .hydration),
        Stage(id: 2, name: "הרגעה", weeks: 6, goal: "מרגיע אדמומיות ומחזק את מחסום העור.", status: .done(stars: 4), reward: .discount(10), price: 184, focus: .redness),
        Stage(id: 3, name: "הבהרה", weeks: 8, goal: "מבהיר כתמים ומאחיד את הגוון.", status: .current, reward: .discountGift(15), price: 198, focus: .pigment),
        Stage(id: 4, name: "מרקם", weeks: 6, goal: "מחליק את המרקם ומהדק את מראה הנקבוביות.", status: .locked, reward: .discount(20), price: 156, focus: .texture),
        Stage(id: 5, name: "מיצוק", weeks: 8, goal: "מרקם חלק וגמישות.", status: .locked, reward: .discountGift(25), price: 212, focus: .aging),
        Stage(id: 6, name: "תחזוקה", weeks: 4, goal: "שומרים על מה שעובד.", status: .locked, reward: .giftSet, price: 119, focus: .pigment),
    ]

    /// A believable record for the demo: most days full, some half, a few missed.
    static func demoLog(days: Int, endingYesterday: Bool = true) -> [String: DayLog] {
        var log: [String: DayLog] = [:]
        let start = endingYesterday ? 1 : 0
        for d in start..<(days + start) {
            let k = (d * 7 + 3) % 23
            log[DayKey.key(daysBefore: d)] = k == 0 ? DayLog() : k < 3 ? DayLog(morning: true, evening: false) : DayLog(morning: true, evening: true)
        }
        return log
    }

    /// Demo: vitamin C at level 1, three calm weeks so far (a strength step needs four) and a weekly check due.
    static var demoLadders: [ActiveFamily: ActiveProgress] {
        let since = Calendar.current.date(byAdding: .day, value: -24, to: .now) ?? .now
        let checked = Calendar.current.date(byAdding: .day, value: -8, to: .now)
        return [.vitaminC: ActiveProgress(level: 1, since: since, calmWeeks: 3, lastCheck: checked)]
    }

    /// Demo: the stage 3 bottles were opened 17 days ago, the sunscreen and cleanser earlier, so the sunscreen is running low.
    /// The first scan, at the start of the program.
    static var demoScans: [ScanRecord] {
        let start = Calendar.current.date(byAdding: .day, value: -56, to: .now) ?? .now
        return [ScanRecord(date: start, stageID: nil, metrics: [
            "redness": 0.55, "redSpots": 0.3, "darkSpots": 0.48, "shine": 0.5, "texture": 0.42, "darkCircles": 0.35,
        ])]
    }

    static var demoSupplyStart: [String: Date] {
        func ago(_ days: Int) -> Date { Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now }
        var out: [String: Date] = [:]
        for step in morning + evening { out[step.product.id] = ago(17) }
        out[spf.id] = ago(36)
        out[riceCleanser.id] = ago(60)
        return out
    }

    // MARK: People

    static let maya = Person(id: "u1", name: "מאיה לוי", handle: "maya.skin", face: 0, skin: ["עור מעורב", "אדמומיות"], followers: 48_000, following: 210, streak: 61, isCreator: true, journey: "יום 34 מתוך 42 · הרגעה")
    static let shira = Person(id: "u2", name: "שירה כהן", handle: "shira.glow", face: 2, skin: ["עור יבש", "רגישות", "שגרה 7 שלבים"], followers: 1_240, following: 86, streak: 34, journey: "יום 12 מתוך 56 · הבהרה")
    static let dana = Person(id: "u3", name: "דנה", handle: "dana.k", face: 3, skin: ["עור שמן"], followers: 320, following: 140, streak: 12, journey: "יום 20 מתוך 28 · פצעונים")
    static let adi = Person(id: "u4", name: "עדי", handle: "adi.dew", face: 4, skin: ["עור רגיש"], followers: 95, following: 60, streak: 5, journey: "יום 5 מתוך 28 · מחסום עור")
    static let following: [Person] = [maya, shira, dana, adi]

    static let me = Person(id: "me", name: "נועה", handle: "noa.dewy", face: 1, skin: ["עור מעורב", "רגישות קלה"], followers: 112, following: 4, streak: 18)

    // MARK: Scan

    static let findings: [Finding] = [
        Finding(title: "שומניות T", x: 0.50, y: 0.36, color: Theme.ink, confidence: 0.86),
        Finding(title: "אדמומיות", x: 0.32, y: 0.60, color: Theme.rose, confidence: 0.74),
        Finding(title: "כהות", x: 0.66, y: 0.47, color: Theme.muted, confidence: 0.58),
        Finding(title: "פצעון", x: 0.55, y: 0.70, color: Theme.rose, confidence: 0.81),
    ]

    /// Mock AI scan result in the spec's Finding shape.
    static let aiFindings: [AIFinding] = [
        AIFinding(concernID: "oiliness", region: "מצח ואף", severity: 2, confidence: 0.86),
        AIFinding(concernID: "acne_inflammatory", region: "סנטר", severity: 1, confidence: 0.81),
        AIFinding(concernID: "redness", region: "לחיים", severity: 1, confidence: 0.74),
        AIFinding(concernID: "enlarged_pores", region: "אף", severity: 2, confidence: 0.72),
        AIFinding(concernID: "pih", region: "לחי שמאל", severity: 1, confidence: 0.58),
        AIFinding(concernID: "fine_lines", region: "מתחת לעיניים", severity: 1, confidence: 0.46),
    ]
}
