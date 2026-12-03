import Foundation

/// Mock rule-based recommender over the real catalog. The production engine lives on the server
/// (spec section 5); this one follows the same rules so the demo reacts to every answer:
/// hard safety exclusions first, then a fit score per product, then the budget.
enum Recommender {
    struct Routine {
        var morning: [RoutineStep]
        var evening: [RoutineStep]
        /// Set when even the cheapest safe routine costs more than the budget.
        var minimumOverBudget: Int? = nil
        /// The product in each slot, handed to the next stage so it builds on this one.
        var bySlot: [String: Product] = [:]
        /// Products the person already has from the previous stage and keeps using.
        var carried: Set<String> = []

        var uniqueProducts: [Product] {
            var seen = Set<String>()
            return (morning + evening).map(\.product).filter { seen.insert($0.id).inserted }
        }
        var total: Int { uniqueProducts.reduce(0) { $0 + $1.price } }
        var keptProducts: [Product] { uniqueProducts.filter { carried.contains($0.id) } }
        var newProducts: [Product] { uniqueProducts.filter { !carried.contains($0.id) } }
        /// Sunscreen runs out first, so a kept sunscreen is refilled in every package.
        func isRefill(_ p: Product) -> Bool { carried.contains(p.id) && p.id == bySlot["spf"]?.id }
        /// What the stage package costs: the new products plus refills.
        var packagePrice: Int { uniqueProducts.filter { !carried.contains($0.id) || isRefill($0) }.reduce(0) { $0 + $1.price } }
    }

    // MARK: - Profile

    /// Everything the recommender needs, derived once from the answers.
    struct Profile {
        let goals: [String]
        let weights: [String: Double]
        let mainIDs: Set<String>
        let skin: String
        let oily: Bool
        let dry: Bool
        let humid: Bool
        let sensitive: Bool
        let verySensitive: Bool
        let polluted: Bool
        let strongSun: Bool
    }

    /// `focus` is the area the stage treats; by default the person's most urgent one.
    static func profile(_ q: QuizAnswers, focus: ConcernGroup? = nil) -> Profile {
        let group = focus ?? q.mainConcernGroup
        var goals = q.effectiveGoals
        let focusGoal = q.goal(for: group)
        goals.removeAll { $0 == focusGoal }
        goals.insert(focusGoal, at: 0)

        var weights: [String: Double] = [:]
        for c in q.selectedConcerns { weights[c.id] = 0.6 * Double(q.severity[c.id] ?? 1) }
        let main = Taxonomy.inGroup(group).map(\.id)
        for id in main { weights[id, default: 0] += 0.8 }
        let rankWeights = [3.0, 2.0, 1.5, 1.0]
        for (i, id) in goals.enumerated() {
            weights[id, default: 0] += rankWeights[min(i, 3)] * (1 + 0.25 * Double(q.severity[id] ?? 1))
        }
        let mainGoals = goals.filter { main.contains($0) }

        let skin = q.effectiveSkinType
        let rosacea = q.conditions.contains("רוזציאה") || (q.severity["rosacea"] ?? 0) > 0
        let verySensitive = q.reactionToActives.hasPrefix("רגישה מאוד") || skin == "רגיש" || rosacea
            || (q.severity["compromised_barrier"] ?? 0) > 0
        let sensitive = verySensitive || q.reactionToActives.hasPrefix("לפעמים") || (q.severity["redness"] ?? 0) >= 2

        return Profile(
            goals: goals,
            weights: weights,
            mainIDs: Set(mainGoals.isEmpty ? main : mainGoals),
            skin: skin,
            oily: skin == "שמן" || skin == "מעורב" || (q.severity["oiliness"] ?? 0) >= 2,
            dry: skin == "יבש" || (q.severity["dryness"] ?? 0) >= 2,
            humid: q.cityClimate.humidity >= 60,
            sensitive: sensitive,
            verySensitive: verySensitive,
            polluted: q.cityClimate.pollution == .high,
            strongSun: q.cityClimate.uv >= 8 || q.sunHabit.hasPrefix("הרבה בחוץ")
        )
    }

    // MARK: - Safety (never learned away)

    /// Why this product must not be offered to this person, or nil when it is allowed.
    static func exclusion(_ p: Product, _ q: QuizAnswers) -> String? {
        let pr = profile(q)
        return exclusion(p, q, pr)
    }

    private static func exclusion(_ p: Product, _ q: QuizAnswers, _ pr: Profile) -> String? {
        var tags = p.tags
        if p.has("bha") && p.isStrong { tags.insert("bha_strong") }
        func hasAny(_ t: [String]) -> Bool { !tags.isDisjoint(with: t) }

        if q.isChild {
            let basics = ["ניקוי", "קרם", "הגנה"]
            if !basics.contains(p.category) || !p.has("gentle") || p.has("oil") { return "לילדים: רק ניקוי עדין, לחות והגנה" }
        }
        if q.isPregnant && hasAny(["retinoid", "bha_strong"]) { return "לא מומלץ בהריון ובהנקה" }
        if q.isTeen && hasAny(["retinoid", "strong"]) { return "חזק מדי לגיל 13–17" }
        if q.prescriptions.contains("רואקוטן") && hasAny(["retinoid", "aha", "bha", "pha", "strong", "vitc", "azelaic", "tea_tree"]) {
            return "בזמן טיפול ברואקוטן: רק לחות והגנה"
        }
        if (q.prescriptions.contains("טרטינואין (רטין־A)") || q.prescriptions.contains("אדפלן (דיפרין)")) && hasAny(["retinoid", "aha", "bha", "pha", "strong"]) {
            return "מתנגש עם הטיפול במרשם שלך"
        }
        if pr.verySensitive && hasAny(["retinoid", "strong", "aha", "bha", "pha", "vitc", "tea_tree", "alcohol"]) {
            return "חזק מדי לעור רגיש בשלב הזה"
        }
        if (pr.verySensitive || q.fragranceFree) && hasAny(["fragrance", "eo"]) { return "מכיל בישום, וביקשת בלי" }
        if q.conditions.contains("אקזמה") && hasAny(["fragrance", "eo", "alcohol"]) { return "לא מתאים לעור עם אקזמה" }

        let reacted: [(String, [String])] = [
            ("רטינול", ["retinoid"]), ("חומצות (AHA/BHA)", ["aha", "bha", "pha"]), ("ויטמין C", ["vitc"]),
            ("בישום", ["fragrance"]), ("שמנים אתריים", ["eo"]), ("אלכוהול", ["alcohol"]),
        ]
        for (answer, t) in reacted where q.reactedTo.contains(answer) && hasAny(t) {
            return "מכיל \(answer), שהעור שלך הגיב אליו"
        }
        return nil
    }

    // MARK: - Fit score

    private static func score(_ p: Product, _ pr: Profile) -> Double {
        var s = 0.0
        for c in p.concerns { s += pr.weights[c] ?? 0 }
        if !p.skinTypes.isEmpty { s += p.skinTypes.contains(pr.skin) ? 1.0 : -1.5 }
        if pr.verySensitive && p.skinTypes.contains("רגיש") { s += 1 }
        if pr.oily || pr.humid {
            if p.has("light") || p.has("gel") { s += 0.8 }
            if p.has("rich") { s -= 1.2 }
        }
        if pr.dry && !pr.humid {
            if p.has("rich") { s += 0.8 }
            if p.has("light") { s -= 0.3 }
        }
        if pr.sensitive {
            if p.has("gentle") { s += 0.6 }
            if p.isStrong { s -= 1.0 }
            if p.has("fragrance") { s -= 0.4 }
        }
        if pr.polluted && (p.has("vitc") || p.has("niacinamide")) { s += 0.6 }
        if pr.strongSun && p.category == "הגנה" && !p.keyActive.contains("50") { s -= 0.6 }
        s += 0.3 * Double(p.rating - 4) + min(log10(Double(max(p.reviews, 1))) / 10, 0.4)
        return s
    }

    private static func percent(_ s: Double) -> Int { Int(min(98, max(45, 60 + s * 6)).rounded()) }

    /// Personal fit percentage for the shop, or nil when the product is excluded for safety.
    static func fit(_ p: Product, _ q: QuizAnswers) -> Int? {
        let pr = profile(q)
        guard exclusion(p, q, pr) == nil else { return nil }
        return percent(score(p, pr))
    }

    /// Fit for every product at once (the shop grid), computing the profile only once.
    static func fits(_ q: QuizAnswers) -> [String: Int] {
        let pr = profile(q)
        var out: [String: Int] = [:]
        for p in Catalog.all where exclusion(p, q, pr) == nil { out[p.id] = percent(score(p, pr)) }
        return out
    }

    // MARK: - Routine

    private struct Slot {
        let key: String
        let title: String
        var product: Product
        let pool: [Product]       // safe candidates for this slot, best first
        let wantAM: Bool
        let wantPM: Bool
        let dropOrder: Int?       // nil = core step, never dropped

        func usable(_ p: Product) -> Bool { (wantAM && p.time.fits(.morning)) || (wantPM && p.time.fits(.evening)) }
    }

    private static let order = ["oil", "cleanser", "toner", "essence", "hero", "serum2", "eye", "cream", "spf", "mask"]

    /// Maps the steps of a routine the person already has back to slot keys, so the next stage can build on it.
    static func base(from steps: [RoutineStep]) -> [String: Product] {
        let byTitle = ["ניקוי שמן": "oil", "ניקוי": "cleanser", "טונר": "toner", "אסנס": "essence", "טיפול": "hero",
                       "סרום": "serum2", "עיניים": "eye", "קרם": "cream", "SPF": "spf", "מסכה": "mask"]
        var out: [String: Product] = [:]
        for step in steps {
            let prefix = String(step.id.split(separator: "-").first ?? "")
            let key = order.contains(prefix) ? prefix : (byTitle[step.slot] ?? "")
            if !key.isEmpty && out[key] == nil { out[key] = step.product }
        }
        return out
    }

    /// The routine for one stage. With `base` (the previous stage's products by slot), every product that is
    /// still safe and still fits is kept, so a stage builds on the one before it: the base stays and only the
    /// treatment changes. The previous treatment can stay on as the supporting serum. `avoid` holds products
    /// the person said didn't work for them. `levels` is where the person is on each active's dose ladder
    /// (level 1 when missing): stronger products wait until the skin has climbed to them.
    static func routine(for q: QuizAnswers, focus: ConcernGroup? = nil,
                        base: [String: Product] = [:], avoid: Set<String> = [],
                        levels: [ActiveFamily: Int] = [:]) -> Routine {
        let pr = profile(q, focus: focus)
        let caps = Dictionary(uniqueKeysWithValues: ActiveFamily.allCases.map { ($0, $0.cap(q)) })
        let derivativeOnly = ActiveFamily.isSensitive(q)
        func withinLadder(_ p: Product) -> Bool {
            if derivativeOnly && ActiveFamily.isPureVitaminC(p) { return false }
            guard let found = ActiveFamily.of(p) else { return true }
            return found.level <= max(1, min(levels[found.family] ?? 1, caps[found.family] ?? 1))
        }
        let safe = Catalog.all.filter { exclusion($0, q, pr) == nil && !avoid.contains($0.id) && withinLadder($0) }
        let keptIDs = Set(base.values.map(\.id))
        let scores = Dictionary(uniqueKeysWithValues: safe.map { ($0.id, score($0, pr)) })
        func ranked(_ cats: [String], _ keep: (Product) -> Bool = { _ in true }) -> [Product] {
            safe.filter { cats.contains($0.category) && keep($0) }
                .sorted { (scores[$0.id] ?? 0, -$0.price) > (scores[$1.id] ?? 0, -$1.price) }
        }

        let style = q.routineStyle
        let full = style == "טקס מלא"
        let minimal = style == "מינימליסטית"
        var slots: [Slot] = []
        func add(_ key: String, _ title: String, _ pool: [Product], am: Bool, pm: Bool, drop: Int?, keep: [Product?] = []) {
            var usablePool = pool.filter { (am && $0.time.fits(.morning)) || (pm && $0.time.fits(.evening)) }
            // Keep what the person already uses in this slot, when it is still safe and fits.
            for candidate in (keep.isEmpty ? [base[key]] : keep) {
                if let candidate, let i = usablePool.firstIndex(where: { $0.id == candidate.id }) {
                    usablePool.insert(usablePool.remove(at: i), at: 0)
                    break
                }
            }
            guard let first = usablePool.first else { return }
            slots.append(Slot(key: key, title: title, product: first, pool: usablePool, wantAM: am, wantPM: pm, dropOrder: drop))
        }

        // The main treatment ("hero") for the concern the person chose first.
        let focusGroup = focus ?? q.mainConcernGroup
        let heroScore: (Product) -> Double = { (scores[$0.id] ?? 0) + activeBonus($0, focusGroup) }
        let heroCandidates = safe
            .filter { ["סרום", "טיפול ממוקד"].contains($0.category) && !$0.has("patch") && !Set($0.concerns).isDisjoint(with: pr.mainIDs) }
            .sorted { (heroScore($0), -$0.price) > (heroScore($1), -$1.price) }
        let withActive = heroCandidates.filter { activeBonus($0, focusGroup) >= 1.5 }
        let heroPool = withActive.isEmpty ? heroCandidates : withActive
        let hero = heroPool.first
        let heroIsRetinoid = hero?.isRetinoid ?? false
        let heroIsExfoliant = hero?.isExfoliant ?? false

        // Cleansing
        if !q.isChild && (full || q.makeup == "כל יום" || (pr.polluted && !minimal)) {
            add("oil", "ניקוי שמן", ranked(["ניקוי"]) { $0.has("oil") }, am: false, pm: true, drop: 2)
        }
        add("cleanser", "ניקוי", ranked(["ניקוי"]) { !$0.has("oil") }, am: true, pm: true, drop: nil)

        // Toner: no acid toner on the same evenings as a retinoid or another acid.
        if !minimal && !q.isChild {
            let tonerPool = ranked(["טונר"]) { !(($0.isExfoliant) && (heroIsRetinoid || heroIsExfoliant)) }
            add("toner", "טונר", tonerPool, am: true, pm: true, drop: 6)
        }
        if full {
            add("essence", "אסנס", ranked(["אסנס"]), am: true, pm: true, drop: 3)
        }

        if let hero {
            slots.append(Slot(key: "hero", title: "טיפול", product: hero, pool: heroPool, wantAM: true, wantPM: true, dropOrder: nil))
        }

        // A second serum covers the part of the day the hero doesn't, or the next goal.
        if !minimal, !q.isChild {
            let heroBoth = hero?.time == .both
            if full || !heroBoth {
                let am = hero.map { !$0.time.fits(.morning) } ?? true || full
                let pm = hero.map { !$0.time.fits(.evening) } ?? true || full
                let pool = ranked(["סרום"]) { p in
                    p.id != hero?.id && !(heroIsRetinoid && (p.isExfoliant || p.isRetinoid)) && !(p.isStrong && (hero?.isStrong ?? false))
                }
                // The previous stage's treatment can stay on as support: the skin already knows it.
                add("serum2", "סרום", pool, am: am, pm: pm, drop: 5, keep: [base["hero"], base["serum2"]])
            }
        }

        let wantsEyes = full || focusGroup == .eyes || focusGroup == .aging
            || pr.goals.contains { Taxonomy.concern($0)?.group == .eyes }
        if wantsEyes && !minimal && !q.isChild && !q.isTeen {
            add("eye", "עיניים", ranked(["עיניים"]) { !(heroIsRetinoid && $0.isRetinoid) }, am: true, pm: true, drop: 4)
        }

        add("cream", "קרם", ranked(["קרם"]), am: true, pm: true, drop: nil)
        add("spf", "SPF", ranked(["הגנה"]), am: true, pm: false, drop: nil)

        if full && !q.isChild {
            add("mask", "מסכה", ranked(["מסכות"]) { !$0.id.contains("lip") }, am: false, pm: true, drop: 1)
        }

        // Budget: first cheaper products with the same purpose, then drop optional steps, then any safe cheaper product.
        let budget = Int(q.budget)
        // Only what has to be bought counts: kept products are already at home (sunscreen is refilled).
        func total() -> Int {
            var seen = Set<String>()
            return slots.filter { !keptIDs.contains($0.product.id) || $0.key == "spf" }
                .map(\.product).filter { seen.insert($0.id).inserted }.reduce(0) { $0 + $1.price }
        }
        func swapCheaper(tolerance: Double) {
            for i in slots.indices.sorted(by: { slots[$0].product.price > slots[$1].product.price })
            where total() > budget && (tolerance > 50 || !keptIDs.contains(slots[i].product.id)) {
                let current = slots[i].product
                let floor = (scores[slots[i].pool.first?.id ?? ""] ?? 0) - tolerance
                if let cheaper = slots[i].pool
                    .filter({ $0.price < current.price && (scores[$0.id] ?? 0) >= floor && slots[i].usable($0) })
                    .max(by: { (scores[$0.id] ?? 0) < (scores[$1.id] ?? 0) }) {
                    slots[i].product = cheaper
                }
            }
        }
        swapCheaper(tolerance: 2.5)
        while total() > budget, let i = slots.indices.filter({ slots[$0].dropOrder != nil }).min(by: { slots[$0].dropOrder! < slots[$1].dropOrder! }) {
            slots.remove(at: i)
        }
        swapCheaper(tolerance: 100)

        // Build the steps.
        let sorted = slots.sorted { (order.firstIndex(of: $0.key) ?? 99) < (order.firstIndex(of: $1.key) ?? 99) }
        func steps(_ part: Daypart) -> [RoutineStep] {
            sorted.filter { (part == .morning ? $0.wantAM : $0.wantPM) && $0.product.time.fits(part) }.map { slot in
                let p = slot.product
                return RoutineStep(
                    id: "\(slot.key)-\(part == .morning ? "am" : "pm")",
                    slot: slot.title,
                    product: p,
                    amount: p.howTo,
                    alternatives: alternatives(for: p, in: slot.pool, scores: scores),
                    reason: reason(for: p, slot: slot.title, q: q, pr: pr)
                )
            }
        }
        var routine = Routine(morning: steps(.morning), evening: steps(.evening))
        routine.bySlot = Dictionary(slots.map { ($0.key, $0.product) }, uniquingKeysWith: { a, _ in a })
        routine.carried = Set(routine.uniqueProducts.map(\.id)).intersection(keptIDs)
        if routine.packagePrice > budget { routine.minimumOverBudget = routine.packagePrice - budget }
        return routine
    }

    /// The main treatment should carry a proven active for its area, not just a soothing extract.
    private static func activeBonus(_ p: Product, _ group: ConcernGroup) -> Double {
        func tagged(_ tags: [String]) -> Bool { !p.tags.isDisjoint(with: tags) }
        switch group {
        case .acne: return tagged(["azelaic", "bha"]) ? 2.5 : tagged(["aha", "retinoid"]) ? 1.5 : p.has("niacinamide") ? 0.8 : 0
        case .pigment: return tagged(["arbutin", "tranexamic", "azelaic"]) ? 2 : tagged(["vitc", "niacinamide"]) ? 1.5 : 0
        case .aging: return tagged(["retinoid", "peptide"]) ? 2.5 : p.has("vitc") ? 1 : 0
        case .texture: return tagged(["aha", "bha", "retinoid"]) ? 2 : p.has("niacinamide") ? 1 : 0
        case .redness: return p.has("azelaic") ? 1.5 : p.has("gentle") ? 1 : 0
        case .hydration, .eyes: return 0
        }
    }

    // MARK: - Alternatives and reasons

    /// The next best product, plus a cheaper one with a similar fit when there is one.
    private static func alternatives(for p: Product, in pool: [Product], scores: [String: Double]) -> [Alternative] {
        let others = pool.filter { $0.id != p.id }
        guard let best = others.first else { return [] }
        let mine = scores[p.id] ?? 0
        let cheaper = others.filter { $0.id != best.id && $0.price < p.price && (scores[$0.id] ?? 0) >= mine - 2.5 }
            .min { $0.price < $1.price }
        let second = cheaper ?? others.dropFirst().first
        return [best, second].compactMap { $0 }.map { alt in
            Alternative(product: alt, tradeOff: tradeOff(alt, vs: p, fit: percent(scores[alt.id] ?? 0)))
        }
    }

    private static func tradeOff(_ alt: Product, vs p: Product, fit: Int) -> String {
        var parts = ["התאמה \(fit)%"]
        let diff = alt.price - p.price
        if diff < 0 { parts.append("זול ב־₪\(-diff)") } else if diff > 0 { parts.append("יקר ב־₪\(diff)") }
        if (alt.has("light") || alt.has("gel")) && !(p.has("light") || p.has("gel")) { parts.append("מרקם קליל יותר") }
        else if alt.has("rich") && !p.has("rich") { parts.append("עשיר יותר") }
        else if alt.has("gentle") && !p.has("gentle") { parts.append("עדין יותר") }
        else { parts.append(alt.keyActive) }
        return parts.joined(separator: " · ")
    }

    /// "Why this for you", written from the person's answers and the product's own tags.
    static func reason(for p: Product, slot: String, q: QuizAnswers, focus: ConcernGroup? = nil) -> String {
        reason(for: p, slot: slot, q: q, pr: profile(q, focus: focus))
    }

    private static func reason(for p: Product, slot: String, q: QuizAnswers, pr: Profile) -> String {
        var parts: [String] = []
        // Only what the person ranked counts as "treats"; the stage's preparatory focus is worded as such.
        let ranked = q.effectiveGoals
        let treats = ranked.filter { p.concerns.contains($0) }.compactMap { Taxonomy.concern($0)?.title }
        if !treats.isEmpty {
            parts.append("מטפל ב: " + treats.joined(separator: ", ") + ".")
        } else if let focusGoal = pr.goals.first, !ranked.contains(focusGoal), p.concerns.contains(focusGoal) {
            parts.append("מרגיע ומחזק את העור לפני הטיפול העיקרי.")
        }
        parts.append(p.why)
        switch slot {
        case "ניקוי" where pr.polluted:
            parts.append("זיהום האוויר ב\(q.city) גבוה היום, אז בערב מנקים פעמיים.")
        case "ניקוי שמן" where pr.polluted:
            parts.append("שמן ניקוי מסיר חלקיקי זיהום וקרם הגנה שנשארים על העור.")
        case "ניקוי" where pr.sensitive:
            parts.append("בחרנו ניקוי עדין כי העור שלך מגיב בקלות.")
        case "קרם" where pr.humid && (p.has("light") || p.has("gel")):
            parts.append("מרקם קליל שמתאים ללחות ב\(q.city).")
        case "קרם" where pr.dry && p.has("rich"):
            parts.append("עשיר מספיק לעור יבש.")
        case "SPF":
            parts.append(q.sunHabit.contains("לא משתמשת")
                         ? "הצעד הכי חשוב בשגרה: בלי הגנה, כתמים ואדמומיות חוזרים."
                         : "מדד UV \(q.cityClimate.uv) ב\(q.city). לחדש כל שעתיים בחוץ.")
        case "טיפול":
            parts.append("זה הטיפול המרכזי של השלב.")
        case "סרום" where pr.polluted && (p.has("vitc") || p.has("niacinamide")):
            parts.append("נוגדי חמצון עוזרים לעור מול זיהום האוויר.")
        default:
            break
        }
        if q.isPregnant && p.has("mineral") { parts.append("מסנן מינרלי, בחירה שקטה בהריון.") }
        return parts.joined(separator: " ")
    }
}

// MARK: - Program

/// The stage plan, built from the person's ranking: one area per stage, in their order.
enum Program {
    static func stages(for q: QuizAnswers) -> [Stage] { plan(for: q).map(\.stage) }

    /// Stages with their routines, each built on the one before it.
    static func plan(for q: QuizAnswers) -> [(stage: Stage, routine: Recommender.Routine)] {
        var focuses: [(ConcernGroup, String?, String?)] = []   // area, custom name, custom goal
        let pr = Recommender.profile(q)
        // Irritated skin first gets calm: actives work badly on a weak barrier.
        if pr.verySensitive && q.ranking.first != .redness {
            focuses.append((.redness, "מחסום עור", "מחזקים את העור לפני חומרים פעילים."))
        }
        let ranked = q.ranking.isEmpty ? [q.mainConcernGroup] : q.ranking
        for g in ranked where !(g == .redness && focuses.contains(where: { $0.0 == .redness })) { focuses.append((g, nil, nil)) }

        var plan: [(stage: Stage, routine: Recommender.Routine)] = []
        var base: [String: Product] = [:]
        for (i, f) in focuses.enumerated() {
            let level = q.severity[q.goal(for: f.0)] ?? 1
            var weeks = level >= 3 ? 8 : level == 2 ? 6 : 4
            if f.0 == .pigment || f.0 == .aging { weeks = max(weeks, 6) }
            if f.1 != nil { weeks = 4 }
            // Preview: about one level up the dose ladder per stage.
            let levels = Dictionary(uniqueKeysWithValues: ActiveFamily.allCases.map { ($0, 1 + i) })
            let routine = Recommender.routine(for: q, focus: f.0, base: base, levels: levels)
            let stage = Stage(id: i + 1, name: f.1 ?? name(f.0), weeks: weeks, goal: f.2 ?? goal(f.0),
                              status: i == 0 ? .current : .locked, reward: Rewards.forStage(i, of: focuses.count + 1),
                              price: i == 0 ? routine.total : routine.packagePrice, focus: f.0)
            plan.append((stage, routine))
            base = routine.bySlot
        }
        let topLevels = Dictionary(uniqueKeysWithValues: ActiveFamily.allCases.map { ($0, focuses.count) })
        let last = Recommender.routine(for: q, focus: ranked.first, base: base, levels: topLevels)
        plan.append((Stage(id: plan.count + 1, name: "תחזוקה", weeks: 4, goal: "שומרים על מה שעובד, עם שגרה קצרה יותר.",
                           status: .locked, reward: Rewards.forStage(plan.count, of: plan.count + 1),
                           price: last.packagePrice, focus: ranked.first), last))
        return plan
    }

    static func name(_ g: ConcernGroup) -> String {
        switch g {
        case .acne: "פצעונים"
        case .pigment: "הבהרה"
        case .aging: "מיצוק"
        case .texture: "מרקם ונקבוביות"
        case .hydration: "איזון לחות"
        case .redness: "הרגעה"
        case .eyes: "אזור העיניים"
        }
    }

    static func goal(_ g: ConcernGroup) -> String {
        switch g {
        case .acne: "מרגיעים פצעונים ומונעים חדשים."
        case .pigment: "מבהירים כתמים ומאחידים את הגוון."
        case .aging: "מרככים קמטוטים ומשפרים גמישות."
        case .texture: "מחליקים את המרקם ומהדקים את מראה הנקבוביות."
        case .hydration: "מאזנים בין לחות לשומניות."
        case .redness: "מרגיעים אדמומיות ומחזקים את מחסום העור."
        case .eyes: "מרעננים ומטפלים בעיגולים ובקמטוטים."
        }
    }
}

extension RoutineStep {
    func with(id: String) -> RoutineStep {
        var s = self
        s.id = id
        return s
    }
}
