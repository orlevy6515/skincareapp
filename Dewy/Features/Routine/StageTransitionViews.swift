import SwiftUI

// MARK: - Package on the way

/// Shown while the next package is awaiting delivery. The day counter only starts on "arrived".
struct ShippingView: View {
    @Environment(AppModel.self) private var model
    var onArrived: () -> Void

    /// Steps follow the real order time: shipped the next business day, delivered 2–3 business days later.
    private var steps: [(String, String, Int)] {
        let ordered = model.purchasedAt ?? .now
        let shipDate = Self.businessDays(1, after: ordered)
        let shipped = Date.now >= shipDate
        let arrivalFrom = Self.businessDays(3, after: ordered)
        let arrivalTo = Self.businessDays(4, after: ordered)
        return [
            ("ההזמנה התקבלה", Self.when(ordered, withTime: true), 1),
            ("נשלחה מהמחסן", Self.when(shipDate, withTime: false), shipped ? 1 : 2),
            ("בדרך אלייך", "צפי: \(Self.dayFormatter.string(from: arrivalFrom))–\(Self.dayFormatter.string(from: arrivalTo))", shipped ? 2 : 0),
            ("הגיעה", "", 0),
        ]
    }

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "he_IL")
        f.dateFormat = "EEEE d.M"
        return f
    }()

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "he_IL")
        f.dateFormat = "HH:mm"
        return f
    }()

    private static func when(_ date: Date, withTime: Bool) -> String {
        let calendar = Calendar.current
        let day: String
        if calendar.isDateInToday(date) { day = "היום" }
        else if calendar.isDateInYesterday(date) { day = "אתמול" }
        else if calendar.isDateInTomorrow(date) { day = "מחר" }
        else { day = dayFormatter.string(from: date) }
        return withTime ? "\(day), \(timeFormatter.string(from: date))" : day
    }

    /// Israeli business days: Sunday to Thursday.
    private static func businessDays(_ count: Int, after date: Date) -> Date {
        let calendar = Calendar.current
        var day = calendar.startOfDay(for: date)
        var added = 0
        while added < count {
            day = calendar.date(byAdding: .day, value: 1, to: day) ?? day
            let weekday = calendar.component(.weekday, from: day)   // 1 = Sunday
            if weekday <= 5 { added += 1 }
        }
        return calendar.date(byAdding: .hour, value: 9, to: day) ?? day
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("שלב \(model.currentStage.id) · \(model.currentStage.name)").captionStyle()
                    Text("החבילה בדרך").font(.dewy(26, .semibold))
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, item in
                        HStack(alignment: .top, spacing: 10) {
                            VStack(spacing: 0) {
                                dot(state: item.2)
                                if index < steps.count - 1 {
                                    Rectangle().fill(item.2 == 1 ? Theme.ink : Theme.line).frame(width: 1, height: 30)
                                }
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text(item.0)
                                    .font(.dewy(14, item.2 == 2 ? .semibold : .regular))
                                    .foregroundStyle(item.2 == 0 ? Theme.faint : Theme.ink)
                                if !item.1.isEmpty { Text(item.1).font(.dewy(11)).foregroundStyle(Theme.muted) }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .dewyCard(padding: 14)

                Text("ספירת \(model.currentStage.plannedDays) הימים של שלב ה\(model.currentStage.name) תתחיל רק כשתסמני שהחבילה הגיעה. עד אז ממשיכים עם המוצרים שנשארו: ניקוי, לחות ו־SPF.")
                    .font(.dewy(13))
                    .foregroundStyle(Theme.sageText)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))

                Button("החבילה הגיעה · להתחיל את השלב") {
                    model.markPackageArrived()
                    onArrived()
                }
                .buttonStyle(.dewyPrimary)

                Text("תזכורת תישלח ביום ההגעה הצפוי")
                    .captionStyle()
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 16)
        }
    }

    @ViewBuilder
    private func dot(state: Int) -> some View {
        switch state {
        case 1:
            Image(systemName: "checkmark").font(.dewy(9, .bold)).foregroundStyle(.white)
                .frame(width: 19, height: 19).background(Circle().fill(Theme.ink))
        case 2:
            Circle().stroke(Theme.ink, lineWidth: 1.5).frame(width: 19, height: 19)
        default:
            Circle().stroke(Theme.chipBorder, lineWidth: 1).frame(width: 19, height: 19)
        }
    }
}

// MARK: - Stage complete

/// End of a stage. The next stage opens only when the skin is ready; then a short check-in,
/// the guru's explanation of what changed and why now, and what carries over into the next package.
struct StageCompleteView: View {
    @Environment(AppModel.self) private var model
    @State private var change: StageCheckIn.Change?
    @State private var improvements: Set<String> = []
    @State private var feel = ""
    @State private var reaction = ""
    @State private var lifeChange = "שום דבר לא השתנה"
    @State private var nextFocus: ConcernGroup?
    @State private var shareImage: Image?
    @State private var scanSkipped = false
    @State private var pendingScan: PendingScan?

    private struct PendingScan { let analysis: FaceAnalysis? }

    private let improvementOptions = ["פחות אדמומיות", "עור זוהר יותר", "פחות פצעונים", "נקבוביות קטנות", "גוון אחיד", "פחות שומני", "פחות יובש"]

    var body: some View {
        let readiness = model.readiness
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(spacing: 8) {
                    ZStack(alignment: .bottomLeading) {
                        Circle().stroke(Theme.ink, lineWidth: 1.2).frame(width: 118, height: 118)
                        FaceAvatar(index: 1, size: 100).padding(9)
                        Image(systemName: readiness.isReady ? "checkmark" : "hourglass").font(.dewy(12, .bold)).foregroundStyle(.white)
                            .frame(width: 28, height: 28).background(Circle().fill(readiness.isReady ? Theme.iris : Theme.muted))
                            .overlay(Circle().stroke(Theme.porcelain, lineWidth: 2))
                            .offset(x: 6, y: -4)
                    }
                    Text("יום \(model.dayInStage) מתוך \(model.currentStage.plannedDays)").captionStyle()
                    Text(readiness.isReady ? "סיימת את שלב ה\(model.currentStage.name)" : "העור עוד לא מוכן לשלב הבא")
                        .font(Theme.display(26)).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 24)

                if !readiness.isReady {
                    notReady(readiness)
                } else if let checkIn = model.currentCheckIn {
                    ready(readiness, checkIn: checkIn)
                } else if model.stageScan == nil && !scanSkipped {
                    scanStep
                } else {
                    checkInForm
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 90)
        }
        .onAppear {
            guard let pending = pendingScan else { return }
            pendingScan = nil
            Task {
                // Let the camera screen finish sliding away first.
                try? await Task.sleep(for: .seconds(0.5))
                withAnimation { model.recordStageScan(pending.analysis) }
            }
        }
    }

    // Not ready: what is missing and why waiting is worth it.
    private func notReady(_ readiness: Readiness) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ReadinessRows(readiness: readiness).dewyCard()
            GuruCard(title: "למה מחכים", text: Guru.notReady(readiness))
            Button("להמשיך עוד שבוע בשלב הנוכחי") { model.extendStage(days: 7) }
                .buttonStyle(.dewyPrimary)
        }
    }

    // Face scan between stages: measured numbers next to the answers, so the next stage is more precise.
    private var scanStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            GuruCard(title: "סריקת פנים לפני השלב הבא",
                     text: "צילום אחד, ואנחנו מעדכנים את ציון העור שלך לעומת הסריקה הקודמת. מה שהסריקה מודדת מדייק את השלב הבא, יחד עם השאלון הקצר שאחריה.")
            VStack(alignment: .leading, spacing: 6) {
                Label("באותו מקום ובאותה תאורה כמו בפעם הקודמת, כדי שההשוואה תהיה הוגנת", systemImage: "sun.max")
                Label("פנים נקיות, בלי איפור ובלי קרם", systemImage: "drop")
                if let last = model.scans.last {
                    Label("הסריקה הקודמת: לפני \(DayKey.daysBetween(last.date, .now)) ימים", systemImage: "calendar")
                }
            }
            .font(.dewy(13))
            .foregroundStyle(Theme.muted)
            .dewyCard()

            NavigationLink {
                // Kept until this screen is visible again, so the score card appears (and counts up) in view.
                CaptureView(path: .constant([]), onAnalysis: { analysis in
                    pendingScan = PendingScan(analysis: analysis)
                })
            } label: {
                Label("לסריקת הפנים", systemImage: "camera.viewfinder")
            }
            .buttonStyle(.dewyPrimary)

            Button("לדלג, רק שאלון") { withAnimation { scanSkipped = true } }
                .buttonStyle(.dewySecondary)
        }
    }

    // Re-fit questionnaire between stages: characterise the skin again, so the next stage fits what it needs now.
    private var checkInForm: some View {
        VStack(alignment: .leading, spacing: 12) {
            let changes = model.scanChanges
            GuruCard(title: "שאלון התאמה לפני השלב הבא",
                     text: changes.isEmpty
                        ? "העור השתנה במהלך השלב. כמה שאלות קצרות, ולפיהן נבנה את השלב הבא מחדש."
                        : "הסריקה נשמרה ועדכנה את פרופיל העור. עכשיו כמה שאלות קצרות על מה שהמצלמה לא רואה.")
            if let before = model.previousScan, let after = model.stageScan {
                SkinScoreCard(before: before, after: after, first: model.scans.first, delay: 0.8)
            }

            SubTitle("1. איך העור עכשיו, לעומת תחילת השלב?")
            VStack(spacing: 6) {
                ForEach(StageCheckIn.Change.allCases.reversed(), id: \.self) { option in
                    pill(option.title, on: change == option) { change = option }
                }
            }

            SubTitle("2. מה השתפר? (לא חובה)")
            FlowLayout {
                ForEach(improvementOptions, id: \.self) { option in
                    ToggleChip(title: option, isOn: Binding(
                        get: { improvements.contains(option) },
                        set: { on in if on { improvements.insert(option) } else { improvements.remove(option) } }))
                }
            }

            SubTitle("3. איך העור מרגיש שעה אחרי ניקוי?")
            SingleChoice(options: ["מתוח ויבש", "נוח, לפעמים קצת יבש", "רגיל, בלי תחושה מיוחדת", "שומני באזור T עד הצהריים", "שומני בכל הפנים"],
                         selection: $feel)

            SubTitle("4. איך העור הגיב לחומרים הפעילים בשלב הזה?")
            SingleChoice(options: ["רגישה מאוד, נוטה לפצעונים או לגירוי", "לפעמים מגורה בהתחלה, אבל מסתדרת", "מסתגלת בקלות למוצרים חדשים", "סובלת הכל, אף פעם לא מגיבה"],
                         selection: $reaction)

            let options = focusOptions
            if !options.isEmpty {
                SubTitle("5. על מה הכי חשוב לך לעבוד עכשיו?")
                if let suggested = model.scanSuggestedFocus, options.contains(suggested) {
                    Label("לפי הסריקה, \(suggested.rawValue) הכי בולט עכשיו", systemImage: "camera.viewfinder")
                        .font(.dewy(12)).foregroundStyle(Theme.sageText)
                }
                FlowLayout {
                    ForEach(options) { group in
                        Button { nextFocus = group } label: {
                            Chip(title: group.rawValue, kind: nextFocus == group ? .selected : .plain, systemImage: group.icon)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            SubTitle("\(options.isEmpty ? 5 : 6). השתנה משהו מאז הסריקה?")
            SingleChoice(options: ["שום דבר לא השתנה", "בהריון", "מניקה", "מנסה להיכנס להריון", "כבר לא בהריון ולא מניקה"],
                         selection: $lifeChange, columns: 2)

            Button("לבניית השלב הבא") {
                guard let change else { return }
                withAnimation {
                    model.applyRefit(StageCheckIn(stageID: model.currentStage.id, change: change,
                                                  improvements: improvementOptions.filter { improvements.contains($0) }),
                                     feel: feel, reaction: reaction, nextFocus: nextFocus, lifeChange: lifeChange)
                }
            }
            .buttonStyle(.dewyPrimary)
            .disabled(change == nil)
        }
        .onAppear {
            if feel.isEmpty { feel = model.quiz.feelAfterCleansing }
            if reaction.isEmpty { reaction = model.quiz.reactionToActives }
            if nextFocus == nil {
                let suggested = model.scanSuggestedFocus
                nextFocus = suggested.flatMap { focusOptions.contains($0) ? $0 : nil } ?? model.nextStage?.focus
            }
            // What the scan measured as better starts ticked; the person can untick it.
            if improvements.isEmpty {
                for change in model.scanChanges where change.improved && improvementOptions.contains(change.sign.improvement) {
                    improvements.insert(change.sign.improvement)
                }
            }
        }
    }

    /// Areas the next stage could work on: what's left of the person's ranking first, then the rest.
    private var focusOptions: [ConcernGroup] {
        guard let next = model.nextStage, next.name != "תחזוקה" else { return [] }
        let done = model.doneFocus
        let ranked = model.quiz.ranking
        let planned = model.stages.dropFirst(model.currentStageIndex + 1).compactMap(\.focus)
        // Never offer an area a finished stage (or this one) already covered.
        var seen = done
        return (ranked + planned + ConcernGroup.allCases).filter { seen.insert($0).inserted }
    }

    private func pill(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.dewy(15, on ? .semibold : .regular))
                .foregroundStyle(on ? Color.white : Theme.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Capsule().fill(on ? Theme.iris : Theme.card))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // Ready: the guru explains, the next package builds on this one.
    @ViewBuilder
    private func ready(_ readiness: Readiness, checkIn: StageCheckIn) -> some View {
        let stage = model.currentStage
        GuruCard(title: "מה השתנה", text: Guru.whatChanged(stage: stage, checkIn: checkIn, readiness: readiness,
                                                            score: model.previousScan.flatMap { b in model.stageScan.map { (b.skinScore, $0.skinScore) } }))
        if let before = model.previousScan, let after = model.stageScan {
            SkinScoreCard(before: before, after: after, first: model.scans.first)
        }

        if let shareImage {
            ShareLink(item: shareImage, preview: SharePreview("סיימתי את שלב ה\(stage.name)", image: shareImage)) {
                Label("לשתף את סיום השלב", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.dewySecondary)
        }

        if let next = model.nextStage, let routine = model.nextRoutine() {
            if checkIn.change == .worse {
                GuruCard(title: "ההמלצה שלי", text: "כדאי להאריך את השלב בשבועיים לפני שעוברים לשלב ה\(next.name). חומרים חדשים על עור שעוד לא רגוע יגרו אותו.")
                Button("להאריך בשבועיים") { model.extendStage(days: 14) }
                    .buttonStyle(.dewyPrimary)
            } else {
                GuruCard(title: "למה עכשיו עוברים לשלב ה\(next.name)", text: Guru.whyNow(next: next, kept: routine.keptProducts.count))
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text("השלב הבא · \(next.name)").font(.dewy(17, .semibold))
                    Spacer()
                    Text("\(next.weeks) שבועות").captionStyle()
                }
                Text(next.goal).font(.dewy(13)).foregroundStyle(Theme.muted)
                Label("פותח: \(next.reward.title)", systemImage: "gift").font(.dewy(12, .medium)).foregroundStyle(Theme.sageText)
                if !routine.keptProducts.isEmpty {
                    Text("ממשיכים איתך").font(.dewy(12, .semibold)).padding(.top, 4)
                    productRow(routine.keptProducts)
                }
                Text("חדש בשלב").font(.dewy(12, .semibold)).padding(.top, 4)
                productRow(routine.newProducts)
            }
            .dewyCard()

            if checkIn.change == .worse {
                NavigationLink("לעבור בכל זאת לשלב ה\(next.name)") { ProductFeedbackView() }
                    .buttonStyle(.dewySecondary)
            } else {
                NavigationLink("לחבילת ה\(next.name)") { ProductFeedbackView() }
                    .buttonStyle(.dewyPrimary)
            }

            Button("להמשיך עוד שבוע בשלב הנוכחי") { model.extendStage(days: 7) }
                .buttonStyle(.dewySecondary)
        } else {
            GuruCard(title: "סיימת את התוכנית", text: "מכאן ממשיכים בשגרת תחזוקה קצרה. סריקה חוזרת כל שלושה חודשים תגיד אם צריך שלב נוסף.")
        }
        Color.clear.frame(height: 1).onAppear { renderShareImage(readiness) }
    }

    private func productRow(_ products: [Product]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(products) { p in
                    VStack(spacing: 3) {
                        ProductTile(product: p, size: 56, corner: 12)
                        Text(p.category).font(.dewy(10)).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
    }

    @MainActor
    private func renderShareImage(_ readiness: Readiness) {
        guard shareImage == nil else { return }
        let card = StageShareCard(stage: model.currentStage, days: model.dayInStage, adherence: readiness.adherencePercent,
                                  stageNumber: model.currentStage.id, stageCount: model.stages.count)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        if let ui = renderer.uiImage { shareImage = Image(uiImage: ui) }
    }
}

// MARK: - Feedback on carried-over products

/// Before the next package: the products that carry over, liked or swapped, and what is new.
struct ProductFeedbackView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var disliked: Set<String> = []
    @State private var reasons: Set<String> = []

    var body: some View {
        let base = model.nextRoutine()
        let routine = model.nextRoutine(avoid: disliked)
        let price = routine?.packagePrice ?? 0
        let discount = model.discount(on: price)
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("השלב הבא נבנה על הנוכחי").font(Theme.display(22))
                Text("מוצרי הבסיס ממשיכים איתך ומתחלף רק מה שצריך. ספרי לנו מה עבד.").captionStyle()

                if let base {
                    ForEach(base.keptProducts) { product in
                        card(for: product, base: base, routine: routine)
                    }
                }

                if let routine, !routine.newProducts.isEmpty {
                    Text("חדש בחבילה").font(.dewy(15, .semibold)).padding(.top, 6)
                    ForEach(routine.newProducts) { p in
                        HStack(spacing: 10) {
                            ProductTile(product: p, size: 40)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(p.brand).captionStyle()
                                Text(p.name).font(.dewy(13, .semibold)).lineLimit(1)
                            }
                            Spacer()
                            Text(shekels(p.price)).font(.dewy(13)).monospacedDigit()
                        }
                    }
                    .dewyCard(padding: 10)
                }

                VStack(spacing: 6) {
                    row("מוצרים חדשים ומילוי SPF", shekels(price))
                    if discount > 0, let benefit = model.currentBenefit {
                        row("הטבת השלב הנוכחי (\(benefit.title))", "−\(shekels(discount))").foregroundStyle(Theme.sageText)
                    }
                    Divider()
                    row("לתשלום", shekels(price - discount)).fontWeight(.semibold)
                }
                .font(.dewy(14))
                .dewyCard()

                if let next = model.nextStage {
                    Text("ההטבה של שלב ה\(next.name) (\(next.reward.title)) נפתחת כשהחבילה מגיעה, וחלה על כל מה שתקני בשלב הזה.")
                        .captionStyle()
                }

                Label("כל תשובה מדייקת את ההמלצות הבאות שלך.", systemImage: "sparkles")
                    .font(.dewy(12))
                    .foregroundStyle(Theme.sageText)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))

                Text("הניתוח וההמלצות הם הכוונה קוסמטית בלבד ואינם ייעוץ רפואי.")
                    .font(.dewy(11)).foregroundStyle(Theme.muted)

                Button("רכישת החבילה · \(shekels(price - discount))") {
                    model.purchaseNextStage(routine: routine, paid: price - discount, disliked: disliked)
                    dismiss()
                }
                .buttonStyle(.dewyPrimary)
                Text("תשלום ב־Apple Pay או בכרטיס אשראי (בגרסת ההדגמה לא מתבצע חיוב)")
                    .captionStyle().frame(maxWidth: .infinity)
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationTitle("לפני השלב הבא")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack { Text(title); Spacer(); Text(value).monospacedDigit() }
    }

    private func card(for product: Product, base: Recommender.Routine, routine: Recommender.Routine?) -> some View {
        let isLiked = !disliked.contains(product.id)
        let slot = base.bySlot.first { $0.value.id == product.id }?.key
        let replacement = slot.flatMap { routine?.bySlot[$0] }.flatMap { $0.id == product.id ? nil : $0 }
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                ProductTile(product: product, size: 44)
                VStack(alignment: .leading, spacing: 1) {
                    Text(product.brand).captionStyle()
                    Text(product.name).font(.dewy(14, .semibold)).lineLimit(2)
                }
                Spacer(minLength: 0)
                if base.isRefill(product) { Text("מילוי חדש").font(.dewy(11)).foregroundStyle(Theme.sageText) }
            }
            HStack(spacing: 6) {
                Button { disliked.remove(product.id) } label: {
                    Chip(title: "אהבתי", kind: isLiked ? .selected : .plain).frame(maxWidth: .infinity)
                }
                Button { disliked.insert(product.id) } label: {
                    Chip(title: "לא התחברתי", kind: isLiked ? .plain : .selected).frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.plain)
            if isLiked {
                Text(base.isRefill(product) ? "ממשיך, עם בקבוק חדש בחבילה" : "ממשיך איתך, כבר יש לך אותו בבית")
                    .font(.dewy(11)).foregroundStyle(Theme.muted)
            } else {
                Divider()
                FlowLayout {
                    ForEach(["דביק מדי", "ריח חזק", "בלי שינוי", "גרם לגירוי", "יקר מדי"], id: \.self) { r in
                        ToggleChip(title: r, isOn: Binding(
                            get: { reasons.contains(r) },
                            set: { on in if on { reasons.insert(r) } else { reasons.remove(r) } }))
                    }
                }
                if let replacement {
                    HStack(spacing: 8) {
                        ProductTile(product: replacement, size: 32, corner: 7)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("נחליף ב־").font(.dewy(11)).foregroundStyle(Theme.muted)
                            Text("\(replacement.name) · \(replacement.brand)").font(.dewy(12.5, .semibold)).lineLimit(2)
                        }
                        Spacer()
                        Text(shekels(replacement.price)).font(.dewy(12)).monospacedDigit()
                    }
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 9).fill(Theme.warm))
                } else {
                    Text("נוריד אותו מהשגרה בשלב הבא.").font(.dewy(12)).foregroundStyle(Theme.muted)
                }
            }
        }
        .dewyCard(padding: 10)
    }
}

// MARK: - Stage started celebration

struct StageStartView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var animate = false

    var body: some View {
        ZStack {
            Theme.porcelain.ignoresSafeArea()
            ConfettiView(animate: animate)
            VStack(spacing: 10) {
                Spacer().frame(height: 30)
                Circle().stroke(Theme.ink, lineWidth: 1.2)
                    .frame(width: 96, height: 96)
                    .overlay(Text("\(model.currentStage.id)").font(.dewy(44, .ultraLight)))
                    .scaleEffect(animate ? 1 : 0.6)
                Text("יום 1 מתוך \(model.currentStage.plannedDays)").captionStyle().padding(.top, 8)
                Text("התחלת את שלב ה\(model.currentStage.name)").font(Theme.display(28)).multilineTextAlignment(.center)
                Text("החבילה הגיעה. מכאן העור רק משתפר.").captionStyle()

                VStack(alignment: .leading, spacing: 4) {
                    Text("פתחת הטבה חדשה").captionStyle()
                    Text(model.currentStage.reward.title).font(Theme.display(22))
                    Text("ההטבה מופעלת אוטומטית בקופה").font(.dewy(12)).foregroundStyle(Color(hex: 0x5A5550))
                    Divider().padding(.vertical, 4)
                    HStack {
                        Text("+150 נקודות")
                        Spacer()
                        Text("יתרה ").foregroundStyle(Theme.muted) + Text(model.points, format: .number).bold()
                    }
                    .font(.dewy(13))
                }
                .dewyCard()
                .padding(.top, 14)

                GuruCard(title: "מה עושים בשלב הזה",
                         text: model.currentStageIndex == 0
                            ? model.currentStage.goal + " זה הבסיס שכל השלבים הבאים נשענים עליו."
                            : model.currentStage.goal + " " + Guru.whyNow(next: model.currentStage, kept: 0))

                if let next = model.nextStage {
                    Label("בשלב הבא, \(next.name), ההטבה גדלה: \(next.reward.title)", systemImage: "gift")
                        .font(.dewy(12))
                        .foregroundStyle(Theme.sageText)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))
                }
                Spacer()
                Button("לשגרה של היום") { dismiss() }
                    .buttonStyle(.dewyPrimary)
            }
            .padding(20)
        }
        .onAppear {
            withAnimation(.spring(duration: 0.8)) { animate = true }
        }
    }
}

struct ConfettiView: View {
    let animate: Bool
    private let colors: [Color] = [Theme.ink, Color(hex: 0x8EA596), Theme.rose, Theme.chipBorder]

    var body: some View {
        GeometryReader { geo in
            ForEach(0..<24, id: \.self) { k in
                let r = Double((k * 7919 + 13) % 97) / 97
                let q = Double((k * 104729 + 7) % 89) / 89
                RoundedRectangle(cornerRadius: k % 3 == 0 ? 1 : 3)
                    .fill(colors[k % colors.count])
                    .frame(width: k % 3 == 0 ? 9 : 5, height: k % 3 == 0 ? 1.5 : 5)
                    .rotationEffect(.degrees(Double(k * 37)))
                    .position(x: geo.size.width * (r < 0.5 ? 0.03 + r * 0.4 : 0.57 + r * 0.4),
                              y: geo.size.height * (0.03 + q * 0.22) + (animate ? 10 : -30))
                    .opacity(animate ? 1 : 0)
                    .animation(.easeOut(duration: 1.2).delay(Double(k % 7) * 0.08), value: animate)
            }
        }
        .allowsHitTesting(false)
        .environment(\.layoutDirection, .leftToRight)
    }
}
