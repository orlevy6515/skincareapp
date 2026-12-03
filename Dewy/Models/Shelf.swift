import Foundation

// MARK: - What a product is

/// The kind of product, as the routine uses it.
enum ShelfKind: String, Codable, CaseIterable, Identifiable {
    case cleanser, toner, essence, serum, moisturizer, spf, exfoliant, mask, eye
    var id: String { rawValue }

    var title: String {
        switch self {
        case .cleanser: "ניקוי"
        case .toner: "טונר"
        case .essence: "אסנס"
        case .serum: "סרום"
        case .moisturizer: "קרם לחות"
        case .spf: "קרם הגנה"
        case .exfoliant: "פילינג"
        case .mask: "מסכה"
        case .eye: "קרם עיניים"
        }
    }

    /// The step name in the routine.
    var slot: String {
        switch self {
        case .cleanser: "ניקוי"
        case .toner: "טונר"
        case .essence: "אסנס"
        case .serum: "סרום"
        case .moisturizer: "קרם"
        case .spf: "SPF"
        case .exfoliant: "פילינג"
        case .mask: "מסכה"
        case .eye: "עיניים"
        }
    }

    var category: String {
        switch self {
        case .cleanser: "ניקוי"
        case .toner, .exfoliant: "טונר"
        case .essence: "אסנס"
        case .serum: "סרום"
        case .moisturizer: "קרם"
        case .spf: "הגנה"
        case .mask: "מסכות"
        case .eye: "עיניים"
        }
    }

    var shape: BottleShape {
        switch self {
        case .cleanser, .spf, .eye: .tube
        case .toner, .essence, .exfoliant: .pump
        case .serum: .dropper
        case .moisturizer: .jar
        case .mask: .mask
        }
    }

    var tintHex: UInt32 {
        switch self {
        case .cleanser: 0xE6EEF6
        case .toner, .essence: 0xEFE3F4
        case .serum: 0xF6E2D3
        case .moisturizer: 0xE3F0E6
        case .spf: 0xFBEFC9
        case .exfoliant: 0xF3DCE4
        case .mask: 0xDDEBF3
        case .eye: 0xEDE6F6
        }
    }

    var amount: String {
        switch self {
        case .cleanser: "כמות של אפונה, לעסות דקה ולשטוף"
        case .toner, .essence: "לטפוח בכפות הידיים עד ספיגה"
        case .serum: "2–3 טיפות, לחכות דקה לפני הקרם"
        case .moisturizer: "שכבה דקה, כולל צוואר"
        case .spf: "2 אצבעות, אחרון תמיד"
        case .exfoliant: "על פד, בלי לשפשף. לא באותו ערב עם רטינול"
        case .mask: "פעם-פעמיים בשבוע, במקום הסרום"
        case .eye: "כמות של אורז, לטפוח סביב העין"
        }
    }

    static func of(category: String) -> ShelfKind {
        switch category {
        case "ניקוי": .cleanser
        case "טונר": .toner
        case "אסנס": .essence
        case "קרם": .moisturizer
        case "הגנה": .spf
        case "מסכות": .mask
        case "עיניים": .eye
        default: .serum
        }
    }

    /// Words on a pack that give the kind away, strongest first.
    fileprivate var keywords: [String] {
        switch self {
        case .spf: ["spf", "sun", "sunscreen", "uv", "pa++", "הגנה"]
        case .cleanser: ["cleans", "cleanser", "foam", "wash", "balm", "micellar", "ניקוי"]
        case .exfoliant: ["exfoliat", "peel", "peeling", "liquid", "pad"]
        case .eye: ["eye"]
        case .mask: ["mask", "sheet", "מסכה"]
        case .serum: ["serum", "ampoule", "ampule", "booster", "drop", "סרום"]
        case .essence: ["essence", "first treatment"]
        case .toner: ["toner", "tonic", "skin softener", "טונר"]
        case .moisturizer: ["cream", "moistur", "lotion", "emulsion", "gel", "קרם"]
        }
    }
}

/// Active ingredients that decide where a product can go.
enum ShelfActive: String, Codable, CaseIterable, Identifiable {
    case retinoid, vitc, aha, bha, azelaic, niacinamide, brightening, centella, hyaluronic, ceramide, peptide, teaTree
    var id: String { rawValue }

    var title: String {
        switch self {
        case .retinoid: "רטינול"
        case .vitc: "ויטמין C"
        case .aha: "חומצות AHA"
        case .bha: "חומצה סליצילית"
        case .azelaic: "חומצה אזלאית"
        case .niacinamide: "ניאצינמיד"
        case .brightening: "מבהירים"
        case .centella: "סנטלה"
        case .hyaluronic: "היאלורונית"
        case .ceramide: "סרמידים"
        case .peptide: "פפטידים"
        case .teaTree: "עץ התה"
        }
    }

    /// The recommender's tag for the same ingredient.
    var tag: String {
        switch self {
        case .retinoid: "retinoid"
        case .vitc: "vitc"
        case .aha: "aha"
        case .bha: "bha"
        case .azelaic: "azelaic"
        case .niacinamide: "niacinamide"
        case .brightening: "arbutin"
        case .centella: "centella"
        case .hyaluronic: "hyaluronic"
        case .ceramide: "ceramide"
        case .peptide: "peptide"
        case .teaTree: "tea_tree"
        }
    }

    /// Strong actives go through the ladder and never pile up.
    var family: ActiveFamily? {
        switch self {
        case .retinoid: .retinoid
        case .vitc: .vitaminC
        case .aha, .bha: .acids
        case .azelaic: .azelaic
        default: nil
        }
    }

    /// The area this ingredient mostly works on, to find the stage it belongs to.
    var concern: ConcernGroup {
        switch self {
        case .retinoid, .peptide: .aging
        case .vitc, .brightening: .pigment
        case .aha: .texture
        case .bha, .teaTree: .acne
        case .azelaic, .centella, .ceramide: .redness
        case .niacinamide: .texture
        case .hyaluronic: .hydration
        }
    }

    /// Strong actives are evening-only, apart from vitamin C (morning).
    var part: Daypart? {
        switch self {
        case .retinoid, .aha, .bha, .azelaic: .evening
        case .vitc: .morning
        default: nil
        }
    }

    fileprivate var keywords: [String] {
        switch self {
        case .retinoid: ["retinol", "retinal", "retinaldehyde", "retinoid", "רטינול"]
        case .vitc: ["vitamin c", "vita c", "vit c", "ascorb", "ויטמין c"]
        case .aha: ["aha", "glycolic", "lactic", "mandelic"]
        case .bha: ["bha", "salicylic", "salicylate", "willow bark"]
        case .azelaic: ["azelaic"]
        case .niacinamide: ["niacinamide", "נאיצינמיד", "ניאצינמיד"]
        case .brightening: ["arbutin", "tranexamic", "brightening", "whitening"]
        case .centella: ["centella", "cica", "madecass", "asiatica", "סנטלה"]
        case .hyaluronic: ["hyaluron", "hyaluronate"]
        case .ceramide: ["ceramide"]
        case .peptide: ["peptide"]
        case .teaTree: ["tea tree", "melaleuca"]
        }
    }
}

// MARK: - A product on the shelf

/// A product the person already owns: in the routine, or kept on her shelf for later.
struct ShelfItem: Codable, Identifiable, Hashable {
    enum Placement: String, Codable { case inRoutine, onShelf }

    var id = UUID().uuidString
    var name: String
    var brand: String
    var kind: ShelfKind
    var actives: Set<ShelfActive>
    var catalogID: String?
    var addedAt = Date()
    var placement: Placement = .onShelf
    /// Why it is where it is, in one line.
    var note = ""
    /// The stage where we will suggest it.
    var targetStageID: Int?
    var suggestionDismissed = false
    /// Routine steps it took over, with the product it replaced, so it can be taken out again.
    var replaced: [String: Product] = [:]
    /// Routine steps added for it.
    var addedSteps: [String] = []

    var title: String { brand.isEmpty ? name : "\(brand) · \(name)" }

    /// The product as the routine shows it.
    var product: Product {
        if let catalogID, let p = Catalog.all.first(where: { $0.id == catalogID }) { return p }
        return Product(id: "own-\(id)", name: name, brand: brand.isEmpty ? "מהמדף שלי" : brand, price: 0,
                       category: kind.category, shape: kind.shape, tintHex: kind.tintHex,
                       keyActive: actives.isEmpty ? kind.title : actives.map(\.title).sorted().joined(separator: ", "),
                       size: "", match: 0, why: "מוצר שכבר היה לך, שילבנו אותו בשגרה.", howTo: kind.amount,
                       tags: Set(actives.map(\.tag)), time: actives.compactMap(\.part).first.map { $0 == .evening ? UseTime.pm : UseTime.am } ?? UseTime.both)
    }
}

// MARK: - Recognising it from the pack

enum ProductRecognizer {
    struct Result {
        var name: String
        var brand: String
        var kind: ShelfKind
        var actives: Set<ShelfActive>
        var match: Product?
    }

    /// Reads the text found on the pack: first a product from our catalogue, then the kind and the actives from keywords.
    static func recognize(_ lines: [String]) -> Result {
        let text = lines.joined(separator: " ").lowercased()
        let words = Set(text.split(whereSeparator: { !$0.isLetter && !$0.isNumber && $0 != "+" }).map(String.init))

        func found(_ keyword: String) -> Bool {
            // Short keys (aha, bha, spf, uv) must be whole words, longer ones may be part of a word.
            keyword.count <= 3 ? words.contains(keyword) : text.contains(keyword)
        }

        if let match = bestMatch(text: text, words: words) {
            var actives = Set(ShelfActive.allCases.filter { match.tags.contains($0.tag) })
            actives.formUnion(ShelfActive.allCases.filter { $0.keywords.contains(where: found) })
            return Result(name: match.name, brand: match.brand, kind: ShelfKind.of(category: match.category), actives: actives, match: match)
        }

        let actives = Set(ShelfActive.allCases.filter { $0.keywords.contains(where: found) })
        let priority: [ShelfKind] = [.spf, .cleanser, .exfoliant, .eye, .mask, .serum, .essence, .toner, .moisturizer]
        var kind = priority.first { $0.keywords.contains(where: found) } ?? .serum
        if kind == .toner && (actives.contains(.aha) || actives.contains(.bha)) { kind = .exfoliant }

        // The biggest line is usually the brand, the next one the product name.
        let clean = lines.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { $0.count >= 3 && $0.rangeOfCharacter(from: .letters) != nil }
        let brand = clean.first.map { $0.capitalized } ?? ""
        let name = clean.dropFirst().first { line in
            !line.lowercased().contains("ml") && line.count <= 40
        }.map { $0.capitalized } ?? kind.title
        return Result(name: name, brand: brand, kind: kind, actives: actives, match: nil)
    }

    /// The catalogue product whose brand and name words show on the pack.
    private static func bestMatch(text: String, words: Set<String>) -> Product? {
        func tokens(_ s: String) -> [String] {
            s.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init).filter { $0.count >= 3 }
        }
        var best: (Product, Double)?
        for p in Catalog.all {
            let brandTokens = tokens(p.brand)
            guard !brandTokens.isEmpty, brandTokens.allSatisfy({ text.contains($0) }) else { continue }
            let nameTokens = tokens(p.name)
            guard !nameTokens.isEmpty else { continue }
            let hits = nameTokens.filter { words.contains($0) || text.contains($0) }.count
            let score = Double(hits) / Double(nameTokens.count)
            if score >= 0.5, score > (best?.1 ?? 0) { best = (p, score) }
        }
        return best?.0
    }
}

// MARK: - Where it goes

/// Decides whether a product the person owns fits today's routine, and if not, which stage it belongs to.
enum ShelfAdvisor {
    struct Verdict {
        enum Action {
            /// Use it instead of these steps.
            case replace([String])
            /// Add it as a new step.
            case add(Daypart)
            /// Keep it on the shelf, suggested again at this stage (if any).
            case shelve(stageID: Int?)
        }
        let action: Action
        let title: String
        let detail: String

        var fitsNow: Bool {
            if case .shelve = action { return false }
            return true
        }
    }

    static func verdict(for item: ShelfItem, model: AppModel) -> Verdict {
        let routine = model.morning + model.evening
        let stage = model.currentStage
        let futureStages = model.stages.dropFirst(model.currentStageIndex + 1)
        let sensitive = Recommender.profile(model.quiz).verySensitive
        let families = Set(item.actives.compactMap(\.family))
        let routineFamilies = Set(routine.compactMap { ActiveFamily.of($0.product)?.family })

        func stageFor(_ concerns: [ConcernGroup]) -> Stage? {
            futureStages.first { s in s.focus.map { concerns.contains($0) } ?? false }
        }
        func shelve(_ title: String, _ detail: String, concerns: [ConcernGroup]) -> Verdict {
            if let later = stageFor(concerns) {
                return Verdict(action: .shelve(stageID: later.id), title: title,
                               detail: detail + " נזכיר לך אותו בשלב \(later.id), \(later.name).")
            }
            return Verdict(action: .shelve(stageID: nil), title: title, detail: detail + " הוא מחכה במדף שלך.")
        }
        let concerns = item.actives.map(\.concern)

        // Strong actives: one of each family, only when the stage and the skin are ready.
        if !families.isEmpty {
            // The same active is already in the routine: hers can take its place.
            let sameFamily = routine.filter { step in ActiveFamily.of(step.product).map { families.contains($0.family) } ?? false }
            if !sameFamily.isEmpty {
                let names = Set(sameFamily.map(\.product.name)).joined(separator: ", ")
                return Verdict(action: .replace(sameFamily.map(\.id)), title: "נכנס לשגרה במקום מוצר דומה",
                               detail: "יש בו את אותו חומר פעיל כמו \(names), אז נשתמש בשלך במקומו ובאותה תדירות.")
            }
            if families.contains(.retinoid) && routineFamilies.contains(.acids) || families.contains(.acids) && routineFamilies.contains(.retinoid) {
                return shelve("נשמר במדף בינתיים", "רטינול וחומצות לא נכנסים יחד לאותה שגרה בשלב הזה.", concerns: concerns)
            }
            if sensitive && stage.focus == .redness {
                return shelve("נשמר במדף בינתיים", "העור עכשיו בשלב הרגעה, וחומר פעיל חזק יחכה עד שהמחסום יתחזק.", concerns: concerns)
            }
            if let focus = stage.focus, concerns.contains(focus) {
                let part = item.actives.compactMap(\.part).first ?? .evening
                return Verdict(action: .add(part), title: "נכנס לשגרה עכשיו",
                               detail: "הוא עובד בדיוק על מה שהשלב הנוכחי מטפל בו. נוסיף אותו לשגרת ה\(part.rawValue), ונתחיל בעדינות.")
            }
            return shelve("נשמר במדף", "זה חומר פעיל חזק, ובשלב הנוכחי לא מכניסים עוד אחד.", concerns: concerns)
        }

        // Gentle products: they can take the place of the same kind of step.
        switch item.kind {
        case .cleanser, .toner, .essence, .moisturizer, .spf, .eye:
            let same = routine.filter { $0.slot == item.kind.slot }
            if !same.isEmpty {
                let names = Set(same.map(\.product.name)).joined(separator: ", ")
                return Verdict(action: .replace(same.map(\.id)), title: "נכנס לשגרה עכשיו",
                               detail: "נשתמש בו במקום \(names) עד שייגמר. אין בו חומרים שמתנגשים עם השגרה.")
            }
            let part: Daypart = item.kind == .spf ? .morning : (item.kind == .eye ? .evening : .morning)
            return Verdict(action: .add(part), title: "נכנס לשגרה עכשיו",
                           detail: "אין לו מקביל בשגרה שלך, אז נוסיף אותו כשלב חדש בשגרת ה\(part.rawValue).")
        case .serum:
            if let focus = stage.focus, concerns.contains(focus) {
                let part: Daypart = model.evening.count <= model.morning.count ? .evening : .morning
                return Verdict(action: .add(part), title: "נכנס לשגרה עכשיו",
                               detail: "הוא מתאים לשלב הנוכחי, אז נוסיף אותו לפני הקרם בשגרת ה\(part.rawValue).")
            }
            return shelve("נשמר במדף", "הסרום טוב, אבל הוא עובד על תחום אחר משלב ה\(stage.name).", concerns: concerns)
        case .exfoliant:
            return shelve("נשמר במדף", "פילינג נכנס רק כשהעור מוכן לזה.", concerns: [.texture, .acne])
        case .mask:
            return Verdict(action: .shelve(stageID: nil), title: "נשמר במדף",
                           detail: "מסכה לא צריכה מקום קבוע בשגרה. אפשר להשתמש בה פעם-פעמיים בשבוע, במקום הסרום.")
        }
    }

    /// Demo packs, for trying the flow without a real product (and on the simulator).
    static let demoPacks: [(title: String, lines: [String])] = [
        ("קרם לחות", ["ILLIYOON", "Ceramide Ato", "Concentrate Cream", "200 ml"]),
        ("סרום רטינול", ["The Ordinary", "Retinol 0.5% in Squalane", "30 ml"]),
        ("סרום ויטמין C", ["Glow Serum", "Vitamin C + Arbutin", "Brightening", "30ml"]),
    ]
}
