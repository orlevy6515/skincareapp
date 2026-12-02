import Foundation

/// Mock rule-based recommender. The real engine lives on the server (spec section 5);
/// this one only makes the demo routine react to the questionnaire.
enum Recommender {
    struct Routine {
        var morning: [RoutineStep]
        var evening: [RoutineStep]

        var uniqueProducts: [Product] {
            var seen = Set<String>()
            return (morning + evening).map(\.product).filter { seen.insert($0.id).inserted }
        }
        var total: Int { uniqueProducts.reduce(0) { $0 + $1.price } }
    }

    static func routine(for q: QuizAnswers) -> Routine {
        let goals = q.goals.isEmpty ? q.selectedConcerns.prefix(3).map(\.id) : q.goals
        let has: (String) -> Bool = { id in goals.contains(id) || (q.severity[id] ?? 0) >= 2 }
        let sensitive = q.reactionToActives.hasPrefix("רגישה") || has("redness") || has("rosacea") || has("compromised_barrier")
        let oily = q.skinType == "שמן" || q.skinType == "מעורב" || has("oiliness")
        let humid = q.cityClimate.humidity >= 60
        let group = q.mainConcernGroup

        func title(_ id: String) -> String { Taxonomy.concern(id)?.title ?? "" }
        func goalFor(_ ids: [String]) -> String? { ids.first { goals.contains($0) }.map(title) }

        // Cleanser
        let cleanser = step("c", "ניקוי", Mock.riceCleanser, "כמות של אפונה, לעסות דקה ולשטוף",
                            reason: sensitive ? "ניקוי עדין בלי סבון חריף, כי העור שלך מגיב בקלות." : "ניקוי עדין ששומר על מחסום העור.")

        // Toner
        var toner: RoutineStep?
        if (group == .acne || group == .texture || has("acne_comedonal_closed") || has("acne_comedonal_open")) && !sensitive {
            toner = step("t", "טונר", Mock.bhaToner, "על פד, בערב בלבד, 3 פעמים בשבוע",
                         reason: "סליצילית 0.5% פותחת נקבוביות סתומות. מתחילים 3 פעמים בשבוע. " + (goalFor(["acne_comedonal_closed", "acne_comedonal_open", "enlarged_pores"]).map { "יעד: \($0)." } ?? ""))
        } else if sensitive {
            toner = step("t", "טונר", Mock.plumToner, "לטפוח בכפות הידיים עד ספיגה", reason: "פנתנול מרגיע ומחזק עור רגיש.")
        } else {
            toner = step("t", "טונר", Mock.riceToner, "לטפוח עד ספיגה", reason: "לחות קלה שמכינה את העור לסרום.")
        }

        // Serums
        var amSerum: RoutineStep?
        var pmSerum: RoutineStep?
        switch group {
        case .pigment:
            let c = sensitive ? Mock.pureC : Mock.vitaminC
            amSerum = step("s1", "סרום", c, "2–3 טיפות, לחכות דקה לפני הקרם",
                           reason: "ויטמין C מבהיר כתמים ומגן מפני השמש. " + (goalFor(["solar_lentigines", "pih", "melasma", "dullness"]).map { "יעד: \($0)." } ?? "") + (sensitive ? " בחרנו ריכוז עדין כי העור שלך רגיש." : ""))
            pmSerum = step("s2", "סרום", Mock.niacinamide, "2–3 טיפות", reason: "ניאצינאמיד מאחיד את הגוון בלילה ולא מתנגש עם ויטמין C.")
        case .acne, .texture:
            amSerum = step("s1", "סרום", Mock.niacinamide, "2–3 טיפות בוקר וערב",
                           reason: "ניאצינאמיד 5% מאזן שומניות ומרגיע פצעונים. " + (goalFor(["acne_inflammatory", "oiliness", "enlarged_pores"]).map { "יעד: \($0)." } ?? ""))
            pmSerum = amSerum.map { var s = $0; s.id = "s2"; return s }
        case .aging:
            amSerum = sensitive ? nil : step("s1", "סרום", Mock.vitaminC, "2–3 טיפות", reason: "נוגדן חמצון שמגן מפני הזדקנות מהשמש.")
            pmSerum = step("s2", "עיניים", Mock.eyeCream, "נקודה קטנה, לטפוח בקמיצה", reason: "אדנוזין מרכך קמטוטים. רטינול נוסיף רק בשלב הבא, בהדרגה.")
        case .redness:
            pmSerum = step("s2", "מסכה", Mock.mugwort, "פעמיים בשבוע, 10 דקות", reason: "לענה מרגיעה אדמומיות. בלי חומצות בשלב הזה.")
        case .hydration:
            amSerum = step("s1", "סרום", oily ? Mock.niacinamide : Mock.seaweedMask, oily ? "2–3 טיפות" : "פעמיים בשבוע",
                           reason: oily ? "מאזן שומן בלי לייבש." : "לחות עמוקה לעור יבש.")
        case .eyes:
            pmSerum = step("s2", "עיניים", Mock.eyeCream, "נקודה קטנה, לטפוח בקמיצה", reason: "מטפל בעיגולים ובנפיחות מתחת לעיניים.")
        }

        // Moisturizer
        let cream = (oily || humid)
            ? step("m", "קרם", Mock.gelCream, "שכבה דקה", reason: humid ? "מרקם ג׳ל קליל, מתאים ללחות ב\(q.city)." : "לחות קלה שלא משמינה.")
            : step("m", "קרם", Mock.centellaCream, "שכבה דקה, כולל צוואר", reason: "סנטלה וסרמידים מחזקים את מחסום העור.")

        let sun = step("spf", "SPF", Mock.spf, "2 אצבעות, אחרון תמיד",
                       reason: q.sunHabit.contains("לא משתמשת") ? "הצעד הכי חשוב בשגרה. בלי הגנה, כתמים ואדמומיות חוזרים." : "מדד UV \(q.cityClimate.uv) ב\(q.city). לחדש כל שעתיים בחוץ.")

        var am: [RoutineStep] = [cleanser]
        var pm: [RoutineStep] = [cleanser.with(id: "c2")]
        switch q.routineStyle {
        case "מינימליסטית":
            am += [cream, sun]
            pm += [cream.with(id: "m2")]
        default:
            if let toner, toner.product.id != Mock.bhaToner.id { am.append(toner) }
            if let amSerum { am.append(amSerum) }
            am += [cream, sun]
            if let toner { pm.append(toner.with(id: "t2")) }
            if let pmSerum { pm.append(pmSerum) }
            pm.append(cream.with(id: "m2"))
        }

        var routine = Routine(morning: am, evening: pm)
        fitBudget(&routine, budget: Int(q.budget))
        return routine
    }

    /// Swap to cheaper products in the same category, then drop optional steps, until the stage fits the budget.
    private static func fitBudget(_ r: inout Routine, budget: Int) {
        for product in r.uniqueProducts.sorted(by: { $0.price > $1.price }) where r.total > budget {
            if let cheaper = Mock.catalog.filter({ $0.category == product.category && $0.price < product.price }).min(by: { $0.price < $1.price }) {
                replace(&r, product.id, with: cheaper)
            }
        }
        for slot in ["עיניים", "מסכה", "טונר", "סרום"] where r.total > budget {
            r.morning.removeAll { $0.slot == slot }
            r.evening.removeAll { $0.slot == slot }
        }
    }

    private static func replace(_ r: inout Routine, _ id: String, with p: Product) {
        for i in r.morning.indices where r.morning[i].product.id == id { r.morning[i] = r.morning[i].swapped(to: p) }
        for i in r.evening.indices where r.evening[i].product.id == id { r.evening[i] = r.evening[i].swapped(to: p) }
    }

    private static func step(_ id: String, _ slot: String, _ p: Product, _ amount: String, reason: String) -> RoutineStep {
        RoutineStep(id: id, slot: slot, product: p, amount: amount, alternatives: alternatives(for: p), reason: reason)
    }

    /// Two alternatives from the same category, with a one-line trade-off each.
    static func alternatives(for p: Product) -> [Alternative] {
        Mock.catalog
            .filter { $0.id != p.id && ($0.category == p.category || ($0.category == "קרמים" && p.category == "קרם")) }
            .prefix(2)
            .map { alt in
                let trade = alt.price < p.price ? "זול יותר" : alt.price > p.price ? "עשיר יותר" : "מרקם אחר"
                return Alternative(product: alt, tradeOff: "\(trade), \(alt.keyActive)")
            }
    }
}

extension RoutineStep {
    func with(id: String) -> RoutineStep {
        var s = self
        s.id = id
        return s
    }

    func swapped(to p: Product) -> RoutineStep {
        var s = self
        s.product = p
        s.alternatives = Recommender.alternatives(for: p)
        s.reason = (reason ?? "") + " בחרנו חלופה שמתאימה לתקציב."
        return s
    }
}
