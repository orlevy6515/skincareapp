import SwiftUI

/// Sample data for the first version. Brands, prices and people are placeholders.
enum Mock {
    // MARK: Products

    static let riceCleanser = Product(id: "p1", name: "ג׳ל ניקוי אורז", brand: "Haneul Lab", price: 59, category: "ניקוי", shape: .tube, tintHex: 0xECE6DA, keyActive: "תמצית אורז", size: "150 מ״ל", rating: 4, reviews: 212, match: 92, why: "ניקוי עדין שלא מייבש, מתאים לעור מעורב ורגיש.", howTo: "כמות של אפונה, לעסות דקה ולשטוף.")
    static let plumToner = Product(id: "p2", name: "טונר פריחת שזיף", brand: "Mori Skin", price: 72, category: "טונר", shape: .pump, tintHex: 0xE8DCD8, keyActive: "פנתנול 2%", size: "200 מ״ל", rating: 4, reviews: 148, match: 88, why: "מרגיע אדמומיות ומכין את העור לסרום.", howTo: "לטפוח בכפות הידיים עד ספיגה.")
    static let vitaminC = Product(id: "p3", name: "סרום ויטמין C 15%", brand: "Byeol", price: 98, category: "סרום", shape: .dropper, tintHex: 0xE3D4C2, keyActive: "ויטמין C 15%", size: "30 מ״ל", rating: 5, reviews: 391, match: 94, why: "מבהיר ומאחיד את גוון העור. נבחר בגלל כתמים כהים קלים שזוהו בלחיים.", howTo: "2–3 טיפות, לחכות דקה לפני הקרם.")
    static let centellaCream = Product(id: "p4", name: "קרם לחות סנטלה", brand: "Soonsu", price: 85, category: "קרם", shape: .jar, tintHex: 0xE3E8E1, keyActive: "סנטלה וסרמידים", size: "50 מ״ל", rating: 5, reviews: 276, match: 91, why: "מחזק את מחסום העור ומרגיע אדמומיות.", howTo: "שכבה דקה, כולל צוואר.")
    static let spf = Product(id: "p5", name: "קרם הגנה SPF50", brand: "Haneul Lab", price: 64, category: "הגנה", shape: .tube, tintHex: 0xD9DFE2, keyActive: "SPF50 PA++++", size: "50 מ״ל", rating: 4, reviews: 505, match: 96, why: "הגנה יומית היא הבסיס לכל שגרה, במיוחד עם ויטמין C.", howTo: "2 אצבעות, תמיד אחרון. לחדש כל שעתיים בשמש.")
    static let niacinamide = Product(id: "p6", name: "סרום ניאצינאמיד 5%", brand: "Byeol", price: 89, category: "סרום", shape: .dropper, tintHex: 0xDDDBE2, keyActive: "ניאצינאמיד 5%", size: "30 מ״ל", rating: 4, reviews: 188, match: 96, why: "מאזן שומניות ומקטין את מראה הנקבוביות.", howTo: "2–3 טיפות בוקר וערב.")
    static let seaweedMask = Product(id: "p7", name: "מסכת בד אצות", brand: "Mori Skin", price: 12, category: "מסכות", shape: .mask, tintHex: 0xE3E8E1, keyActive: "אצות וחומצה היאלורונית", size: "יחידה", rating: 5, reviews: 97, match: 91, why: "תוספת לחות פעמיים בשבוע.", howTo: "15 דקות, לא לשטוף.")
    static let riceToner = Product(id: "p8", name: "טונר אורז קליל", brand: "Haneul Lab", price: 69, category: "טונר", shape: .pump, tintHex: 0xECE6DA, keyActive: "תמצית אורז", size: "150 מ״ל", rating: 4, reviews: 133, match: 88, why: "מרקם קליל במיוחד, לא דביק.", howTo: "לטפוח עד ספיגה.")
    static let eyeCream = Product(id: "p9", name: "קרם עיניים", brand: "Soonsu", price: 110, category: "קרמים", shape: .jar, tintHex: 0xE8DCD8, keyActive: "אדנוזין 0.04%", size: "20 מ״ל", rating: 4, reviews: 64, match: 74, why: "מרכך את מראה הקמטוטים סביב העיניים.", howTo: "נקודה קטנה, לטפוח בקמיצה.")
    static let pureC = Product(id: "p10", name: "סרום C טהור", brand: "Mori Skin", price: 76, category: "סרום", shape: .dropper, tintHex: 0xE6D8C6, keyActive: "ויטמין C 10%", size: "30 מ״ל", rating: 4, reviews: 120, match: 89, why: "", howTo: "")
    static let brightAmpoule = Product(id: "p11", name: "אמפולה הבהרה", brand: "Soonsu", price: 119, category: "סרום", shape: .dropper, tintHex: 0xE0D7CC, keyActive: "ויטמין C 20%", size: "30 מ״ל", rating: 5, reviews: 84, match: 86, why: "", howTo: "")
    static let bhaToner = Product(id: "p12", name: "טונר BHA עדין", brand: "Byeol", price: 79, category: "טונר", shape: .pump, tintHex: 0xDCE3E6, keyActive: "סליצילית 0.5%", size: "150 מ״ל", rating: 4, reviews: 156, match: 83, why: "", howTo: "")
    static let gelCream = Product(id: "p13", name: "ג׳ל־קרם מים", brand: "Haneul Lab", price: 78, category: "קרמים", shape: .jar, tintHex: 0xDDE6EA, keyActive: "חומצה היאלורונית", size: "50 מ״ל", rating: 4, reviews: 201, match: 87, why: "", howTo: "")
    static let mugwort = Product(id: "p14", name: "מסכת לענה מרגיעה", brand: "Mori Skin", price: 89, category: "מסכות", shape: .jar, tintHex: 0xD9E1D3, keyActive: "לענה", size: "100 מ״ל", rating: 5, reviews: 77, match: 90, why: "", howTo: "")

    static let catalog: [Product] = [niacinamide, seaweedMask, riceToner, eyeCream, vitaminC, centellaCream, spf, riceCleanser, plumToner, pureC, brightAmpoule, bhaToner, gelCream, mugwort]

    static let shopCategories = ["מתאים לי", "סרומים", "טונרים", "הגנה", "מסכות", "קרמים"]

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

    // MARK: Program

    static let stages: [Stage] = [
        Stage(id: 1, name: "איזון", weeks: 4, goal: "ניקוי עדין, לחות והגנה. בסיס יציב לעור.", status: .done(stars: 5), reward: .points(100), price: 239),
        Stage(id: 2, name: "הרגעה", weeks: 6, goal: "מרגיע אדמומיות ומחזק את מחסום העור.", status: .done(stars: 4), reward: .discount(10), price: 284),
        Stage(id: 3, name: "הבהרה", weeks: 8, goal: "מבהיר כתמים ומאחיד את הגוון.", status: .current, reward: .gift, price: 378),
        Stage(id: 4, name: "מחסום עור", weeks: 6, goal: "מחזק את העור לפני חומרים פעילים חזקים יותר.", status: .locked, reward: .freeShipping, price: 296),
        Stage(id: 5, name: "מיצוק", weeks: 8, goal: "מרקם חלק וגמישות.", status: .locked, reward: .discount(15), price: 342),
        Stage(id: 6, name: "תחזוקה", weeks: 4, goal: "שומרים על מה שעובד.", status: .locked, reward: .giftSet, price: 219),
    ]

    // MARK: People

    static let maya = Person(id: "u1", name: "מאיה לוי", handle: "maya.skin", face: 0, skin: ["עור מעורב", "אדמומיות"], followers: 48_000, following: 210, streak: 61, isCreator: true)
    static let shira = Person(id: "u2", name: "שירה כהן", handle: "shira.glow", face: 2, skin: ["עור יבש", "רגישות", "שגרה 7 שלבים"], followers: 1_240, following: 86, streak: 34)
    static let dana = Person(id: "u3", name: "דנה", handle: "dana.k", face: 3, skin: ["עור שמן"], followers: 320, following: 140, streak: 12)
    static let adi = Person(id: "u4", name: "עדי", handle: "adi.dew", face: 4, skin: ["עור רגיש"], followers: 95, following: 60, streak: 5)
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
