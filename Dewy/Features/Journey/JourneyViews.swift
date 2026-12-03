import SwiftUI

// MARK: - Streak and week

/// "12 days in a row", on Home and in the profile.
struct StreakBadge: View {
    let days: Int

    var body: some View {
        HStack(spacing: 4) {
            GlyphView(glyph: .flame, size: 18, accent: true)
            Text("\(days)").font(Theme.headline(16)).monospacedDigit()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .surfaceCard(corner: 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(days) ימים ברצף")
    }
}

/// The last seven days: full ring for a full day, half for morning or evening only.
struct WeekStrip: View {
    let days: [WeekDay]

    private static let weekday: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "he_IL")
        f.dateFormat = "EEEEE"
        return f
    }()

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days) { day in
                VStack(spacing: 4) {
                    ZStack {
                        Circle().stroke(Theme.track, lineWidth: 3)
                        Circle()
                            .trim(from: 0, to: day.log?.share ?? 0)
                            .stroke(Theme.accentGradient, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        if day.log?.isFull == true {
                            Circle().fill(Theme.accentGradient).padding(1)
                            GlyphView(glyph: .check, size: 13, weight: 3.2).foregroundStyle(.white)
                        }
                    }
                    .frame(width: 24, height: 24)
                    Text(DayKey.date(day.key).map { Self.weekday.string(from: $0) } ?? "")
                        .font(.dewy(10))
                        .foregroundStyle(day.key == DayKey.key() ? Theme.ink : Theme.muted)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - The guru

/// The program's explainer: a short, calm voice that says why.
struct GuruCard: View {
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ZStack {
                Circle().fill(Theme.accentGradient)
                GlyphView(glyph: .sparkle, size: 19).foregroundStyle(.white)
            }
            .frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.dewy(14, .semibold)).foregroundStyle(Theme.sageText)
                Text(text).font(.dewy(14)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.sage))
    }
}

// MARK: - Readiness

struct ReadinessRows: View {
    let readiness: Readiness

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            row(done: readiness.daysDone, title: "ימים בשלב",
                value: "\(min(readiness.dayInStage, readiness.plannedDays))/\(readiness.plannedDays)",
                progress: Double(readiness.dayInStage) / Double(max(1, readiness.plannedDays)))
            row(done: readiness.kept, title: "התמדה (לפחות 80%)", value: "\(readiness.adherencePercent)%",
                progress: readiness.adherence / Readiness.adherenceNeeded)
            row(done: readiness.calm, title: "בלי תגובה חזקה ב־14 ימים",
                value: readiness.calm ? "רגוע" : "עוד \(Readiness.calmDays - (readiness.daysSinceStrongReaction ?? 0)) ימים",
                progress: readiness.calm ? 1 : Double(readiness.daysSinceStrongReaction ?? 0) / Double(Readiness.calmDays))
        }
    }

    private func row(done: Bool, title: String, value: String, progress: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: done ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(done ? Theme.iris : Theme.faint)
                Text(title).font(.dewy(13))
                Spacer()
                Text(value).font(.dewy(12)).foregroundStyle(Theme.muted).monospacedDigit()
            }
            ProgressView(value: min(1, max(0, progress)))
                .tint(done ? Theme.iris : Theme.aurora[2])
        }
    }
}

/// On Home: the next stage is locked until the skin is ready, and why the order matters.
struct NextStageGateCard: View {
    @Environment(AppModel.self) private var model
    @State private var showWhy = false

    var body: some View {
        if let next = model.nextStage {
            let readiness = model.readiness
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: readiness.isReady ? "lock.open.fill" : "lock.fill")
                        .foregroundStyle(readiness.isReady ? Theme.iris : Theme.muted)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(readiness.isReady ? "שלב ה\(next.name) מוכן להיפתח" : "שלב ה\(next.name) נעול")
                            .font(.dewy(15, .semibold))
                        Text("נפתח כשהעור מוכן · \(readiness.metCount) מתוך 3 תנאים").captionStyle()
                    }
                    Spacer()
                    Text(next.reward.title).font(.dewy(11, .medium)).foregroundStyle(Theme.sageText)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Capsule().fill(Theme.sage))
                }
                ReadinessRows(readiness: readiness)
                Button {
                    withAnimation(.snappy) { showWhy.toggle() }
                } label: {
                    Label { Text(showWhy ? "הסתרה" : "למה חייבים את הסדר?") } icon: { GlyphView(glyph: .sparkle, size: 16, accent: true) }
                        .font(.dewy(13, .medium))
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.sageText)
                if showWhy {
                    GuruCard(title: "הגורו מסביר", text: Guru.whyOrder(next, after: model.currentStage))
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .dewyCard()
        }
    }
}

// MARK: - Dose ladders

/// "Retinol: level 2 of 4", drawn as segments; levels above the safe cap are hatched out.
struct LadderBar: View {
    let level: Int
    let total: Int
    let cap: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...max(1, total), id: \.self) { i in
                Capsule()
                    .fill(i <= level ? AnyShapeStyle(LinearGradient(colors: [Theme.aurora[0], Theme.iris], startPoint: .leading, endPoint: .trailing))
                          : AnyShapeStyle(i > cap ? Theme.line.opacity(0.5) : Theme.track))
                    .overlay {
                        if i > cap { Image(systemName: "lock.fill").font(.system(size: 6)).foregroundStyle(Theme.faint) }
                    }
                    .frame(height: 8)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct ActiveLaddersCard: View {
    @Environment(AppModel.self) private var model
    @State private var checking: ActiveFamily?
    @State private var leveledUp: ActiveFamily?

    var body: some View {
        let items = model.activeLadders
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    GlyphView(glyph: .flask, size: 22, accent: true).foregroundStyle(Theme.iris)
                    Text("החומרים הפעילים שלי").font(Theme.headline(19))
                    Spacer()
                    Text("עולים רמה רק כשהעור רגוע").captionStyle()
                }
                ForEach(items) { item in
                    ladderRow(item.family, item.progress, cap: item.cap)
                    if item.family != items.last?.family { Divider().overlay(Theme.line) }
                }
            }
            .dewyCard()
            .sheet(item: $checking) { family in
                ToleranceCheckSheet(family: family).presentationDetents([.large])
            }
            .alert(item: $leveledUp) { family in
                let level = family.level(model.ladders[family]?.level ?? 1)
                return Alert(title: Text("עלית לרמה \(model.ladders[family]?.level ?? 1) ב\(family.title)"),
                             message: Text("\(level.strength), \(level.frequency). אם המוצר מתחלף, נציע אותו בחבילה הבאה או בחנות. שום דבר לא נשלח בלי שתבחרי."),
                             dismissButton: .default(Text("הבנתי")))
            }
        }
    }

    private func ladderRow(_ family: ActiveFamily, _ progress: ActiveProgress, cap: Int) -> some View {
        let level = family.level(progress.level)
        let blocker = model.levelUpBlocker(family)
        let ready = blocker == nil
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(family.title).font(.dewy(14, .semibold))
                Spacer()
                Text("רמה \(progress.level) מתוך \(family.levels.count)").font(.dewy(13, .medium)).monospacedDigit()
            }
            LadderBar(level: progress.level, total: family.levels.count, cap: cap)
            Text("\(level.strength) · \(level.frequency)").captionStyle()
            if cap < family.levels.count {
                Text("התקרה הבטוחה בשבילך: רמה \(cap)").font(.dewy(11)).foregroundStyle(Theme.muted)
            }
            if progress.steppedDownAt.map({ DayKey.daysBetween($0, .now) < 14 }) == true {
                Label("ירדנו רמה בגלל גירוי. נעלה שוב רק אחרי כמה שבועות רגועים.", systemImage: "arrow.down.circle")
                    .font(.dewy(12)).foregroundStyle(Theme.rose)
            }
            if ready {
                Button("העור רגוע: לעלות לרמה \(progress.level + 1)") {
                    model.levelUp(family)
                    leveledUp = family
                }
                .buttonStyle(.dewyPrimary)
            } else if progress.checkDue {
                Button("בדיקת סבילות שבועית · 20 שניות") { checking = family }
                    .buttonStyle(.dewySecondary)
            } else if let blocker {
                Text(blocker).font(.dewy(12))
                    .foregroundStyle(progress.level >= cap ? Theme.sageText : Theme.muted)
            }
        }
    }
}

/// Weekly tolerance check for one active: redness, peeling, stinging.
struct ToleranceCheckSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let family: ActiveFamily

    @State private var redness = 0
    @State private var peeling = 0
    @State private var stinging = 0
    @State private var result: ToleranceCheck?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("השבוע עם \(family.short)").font(Theme.display(24))
                    Text("ענו לפי השבוע האחרון. זה קובע אם עולים רמה, נשארים או יורדים.").captionStyle()
                    if let result {
                        outcome(result)
                    } else {
                        question("אדמומיות אחרי השימוש", $redness)
                        question("קילוף או יובש", $peeling)
                        question("עקצוץ או צריבה", $stinging)
                        Button("שמירה") {
                            let check = ToleranceCheck(date: .now, redness: redness, peeling: peeling, stinging: stinging)
                            model.recordTolerance(check, for: family)
                            withAnimation { result = check }
                        }
                        .buttonStyle(.dewyPrimary)
                    }
                }
                .padding(20)
            }
            .dewyBackground()
            .navigationTitle("בדיקת סבילות")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(result == nil ? "ביטול" : "סגירה") { dismiss() } }
            }
        }
    }

    private func question(_ title: String, _ value: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.dewy(15, .medium))
            HStack(spacing: 6) {
                ForEach(Array(["בכלל לא", "קצת", "הרבה"].enumerated()), id: \.offset) { i, label in
                    let on = value.wrappedValue == i
                    Button { value.wrappedValue = i } label: {
                        Text(label)
                            .font(.dewy(14, on ? .semibold : .regular))
                            .foregroundStyle(on ? Color.white : Theme.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(on ? Theme.iris : Theme.card))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private func outcome(_ check: ToleranceCheck) -> some View {
        let progress = model.ladders[family]
        if check.isRough {
            GuruCard(title: "יורדים רמה, וזה בסדר",
                     text: "העור הגיב חזק, אז חזרנו לרמה \(progress?.level ?? 1): \(family.level(progress?.level ?? 1).frequency). בינתיים לחות עשירה ו־SPF. אם יש נפיחות, פריחה או תגובה שנמשכת יותר משבוע, הפסיקי ופני לרופא/ת עור.")
        } else if check.isCalm {
            GuruCard(title: "שבוע רגוע",
                     text: model.levelUpBlocker(family) == nil
                        ? "העור מוכן לעלות רמה. הכפתור מחכה לך בעמוד הבית ובכרטיס החומרים הפעילים בפרופיל."
                        : "כל שבוע רגוע מקרב את הרמה הבאה. " + (model.levelUpBlocker(family) ?? ""))
        } else {
            GuruCard(title: "נשארים ברמה הזו",
                     text: "יש סימנים קלים. נשארים באותה רמה ובאותה תדירות, ובודקים שוב בעוד שבוע.")
        }
    }
}

// MARK: - Reorder

/// Products running low at the person's real pace, with one tap to reorder.
struct ReorderCard: View {
    @Environment(AppModel.self) private var model
    var title = "כדאי להזמין שוב"
    /// In the profile the card stays, and says when the next product runs out.
    var showsWhenEmpty = false

    /// Read from the cart itself, so every copy of this card agrees.
    private func inCart(_ p: Product) -> Bool { model.cart.contains { $0.product.id == p.id } }

    var body: some View {
        let list = model.reorderList
        if list.isEmpty, showsWhenEmpty, let next = model.nextToRunOut {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.seal").foregroundStyle(Theme.iris)
                VStack(alignment: .leading, spacing: 2) {
                    Text("אין מה להזמין כרגע").font(.dewy(14, .semibold))
                    Text("הבא שייגמר: \(next.product.name), \(next.note). נזכיר \(Supply.reorderWithinDays) ימים לפני.")
                        .font(.dewy(12)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
            }
            .dewyCard()
        } else if !list.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label { Text(title) } icon: { GlyphView(glyph: .bell, size: 20, accent: true) }.font(Theme.headline(18))
                    Spacer()
                    Text("לפי קצב השימוש שלך").captionStyle()
                }
                ForEach(list, id: \.product.id) { supply in
                    HStack(spacing: 10) {
                        ProductTile(product: supply.product, size: 40, corner: 9)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(supply.product.name).font(.dewy(13, .semibold)).lineLimit(1)
                            ProgressView(value: supply.percentLeft).tint(supply.daysLeft <= 5 ? Theme.rose : Theme.aurora[1])
                            Text(supply.note).font(.dewy(11)).foregroundStyle(supply.daysLeft <= 5 ? Theme.rose : Theme.muted)
                        }
                        Button(inCart(supply.product) ? "בסל ✓" : "לסל · \(shekels(supply.product.price))") {
                            model.addToCart(supply.product)
                        }
                        .font(.dewy(12, .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Capsule().fill(inCart(supply.product) ? Theme.sageDeep : Theme.iris))
                        .disabled(inCart(supply.product))
                    }
                }
                Text("החישוב: גודל האריזה, כמה יוצא בכל שימוש, כמה פעמים בשבוע, והימים שבאמת סימנת שגרה. נזכיר כ־\(Supply.reorderWithinDays) ימים לפני שנגמר.")
                    .font(.dewy(11)).foregroundStyle(Theme.muted)
            }
            .dewyCard()
        }
    }
}

// MARK: - Reminders prompt

struct ReminderPromptCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if !model.reminders.asked {
            VStack(alignment: .leading, spacing: 8) {
                Label { Text("תזכורת לבוקר ולערב?") } icon: { GlyphView(glyph: .bell, size: 20, accent: true) }.font(Theme.headline(18))
                Text("שגרה עובדת רק כשהיא קבועה. נזכיר ב־8:00 וב־21:30, ואפשר לשנות בהגדרות.")
                    .font(.dewy(13)).foregroundStyle(Theme.muted)
                HStack(spacing: 8) {
                    Button("להפעיל") { Task { await model.enableReminders() } }
                        .buttonStyle(.dewyPrimary)
                    Button("לא עכשיו") {
                        model.reminders.asked = true
                        model.save()
                    }
                    .buttonStyle(.dewySecondary)
                }
            }
            .dewyCard()
        }
    }
}

// MARK: - Rewards

/// Benefits grow with every stage; points need activity to stay alive.
struct RewardsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(model.points, format: .number).font(Theme.display(44)).monospacedDigit()
                    Text("נקודות · שווה \(shekels(model.points / 10)) בקופה").captionStyle()
                    let left = Rewards.pointsExpireAfterDays - model.daysSinceActive
                    Text(model.daysSinceActive >= Rewards.warnAfterDays
                         ? "הנקודות יפוגו בעוד \(max(0, left)) ימים. מספיק לסמן שגרה אחת כדי לשמור עליהן."
                         : "הנקודות נשמרות כל עוד את פעילה. אחרי \(Rewards.pointsExpireAfterDays) ימים בלי פעילות הן פגות.")
                        .font(.dewy(12))
                        .foregroundStyle(model.daysSinceActive >= Rewards.warnAfterDays ? Theme.rose : Theme.muted)
                }

                Text("ההטבות גדלות בכל שלב").font(Theme.headline(19)).padding(.top, 6)
                VStack(spacing: 0) {
                    ForEach(Array(model.stages.enumerated()), id: \.element.id) { i, stage in
                        rewardRow(stage, isCurrent: i == model.currentStageIndex)
                        if i < model.stages.count - 1 { Divider().overlay(Theme.line) }
                    }
                }
                .dewyCard(padding: 4)

                Text("איך צוברים").font(Theme.headline(19)).padding(.top, 6)
                VStack(alignment: .leading, spacing: 8) {
                    earnRow("checkmark.circle", "שגרת בוקר או ערב שלמה", "+\(Rewards.pointsPerRoutine)")
                    earnRow("star", "שבוע מושלם (7 ימים, בוקר וערב)", "+\(Rewards.pointsPerfectWeek)")
                    earnRow("shippingbox", "חבילה שהגיעה", "+150")
                    earnRow("bag", "כל שקל בקנייה", "+1")
                }
                .dewyCard()

                if !model.perfectWeeks.isEmpty {
                    Text("תגים").font(Theme.headline(19)).padding(.top, 6)
                    HStack(spacing: 10) {
                        PerfectWeekBadge(size: 56)
                        Text("שבוע מושלם × \(model.perfectWeeks.count)").font(.dewy(15, .medium))
                    }
                }
            }
            .padding(16)
        }
        .dewyBackground()
        .navigationTitle("נקודות והטבות")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }

    private func rewardRow(_ stage: Stage, isCurrent: Bool) -> some View {
        let unlocked: Bool = {
            if case .done = stage.status { return true }
            return isCurrent && model.packageState == .active
        }()
        return HStack(spacing: 10) {
            ZStack {
                Circle().fill(unlocked ? Theme.iris : Theme.track).frame(width: 30, height: 30)
                Image(systemName: unlocked ? "gift.fill" : "lock.fill").font(.dewy(12)).foregroundStyle(unlocked ? .white : Theme.faint)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text("שלב \(stage.id) · \(stage.name)").font(.dewy(13, .semibold))
                Text(stage.reward.title).font(.dewy(12)).foregroundStyle(unlocked ? Theme.sageText : Theme.muted)
            }
            Spacer()
            if isCurrent { Text(model.packageState == .active ? "פעילה עכשיו" : "נפתחת כשהחבילה מגיעה").captionStyle() }
        }
        .padding(10)
    }

    private func earnRow(_ icon: String, _ title: String, _ value: String) -> some View {
        HStack {
            Image(systemName: icon).frame(width: 22).foregroundStyle(Theme.muted)
            Text(title).font(.dewy(14))
            Spacer()
            Text(value).font(.dewy(14, .medium)).foregroundStyle(Theme.sageText)
        }
    }
}

struct PerfectWeekBadge: View {
    var size: CGFloat = 96

    var body: some View {
        ZStack {
            Circle().fill(AngularGradient(colors: Theme.aurora + [Theme.aurora[0]], center: .center))
            Circle().fill(.white.opacity(0.25)).padding(size * 0.1)
            VStack(spacing: 0) {
                Text("7").font(.dewy(size * 0.36, .semibold))
                Text("ימים").font(.dewy(size * 0.13))
            }
            .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .shadow(color: Theme.iris.opacity(0.25), radius: 12, y: 6)
    }
}

struct PerfectWeekSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var shown = false

    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            PerfectWeekBadge().scaleEffect(shown ? 1 : 0.5).opacity(shown ? 1 : 0)
            Text("שבוע מושלם").font(Theme.display(28))
            Text("שבעה ימים ברצף, בוקר וערב. ככה העור באמת משתנה.").captionStyle().multilineTextAlignment(.center)
            Text("+\(Rewards.pointsPerfectWeek) נקודות").font(.dewy(16, .medium)).foregroundStyle(Theme.sageText)
            Spacer()
            Button("תודה") { dismiss() }.buttonStyle(.dewyPrimary)
        }
        .padding(24)
        .dewyBackground()
        .onAppear { withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { shown = true } }
    }
}

// MARK: - Sharing a finished stage

/// The image people share when they finish a stage. No face photo, only progress.
struct StageShareCard: View {
    let stage: Stage
    let days: Int
    let adherence: Int
    let stageNumber: Int
    let stageCount: Int

    var body: some View {
        ZStack {
            AuroraBackground(animated: false)
            VStack(spacing: 14) {
                DewyWordmark(size: 40, color: .white, written: 1)
                Text("סיימתי את שלב ה\(stage.name)").font(Theme.display(34)).foregroundStyle(.white)
                Text("\(days) ימים · \(adherence)% התמדה").font(.dewy(18)).foregroundStyle(.white.opacity(0.9))
                Text("שלב \(stageNumber) מתוך \(stageCount)").font(.dewy(15)).foregroundStyle(.white.opacity(0.8))
            }
            .padding(30)
        }
        .frame(width: 360, height: 450)
        .environment(\.layoutDirection, .rightToLeft)
    }
}


// MARK: - Skin profile

/// The person's skin profile on the profile page, kept short. It follows the scan, every re-fit
/// questionnaire and the program's progress: what was improved, what is being treated now, what is next.
struct SkinProfileCard: View {
    @Environment(AppModel.self) private var model

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "he_IL")
        f.dateFormat = "d.M"
        return f
    }()

    /// Days done across the whole program, against all planned days.
    private var programProgress: Double {
        let total = model.stages.reduce(0) { $0 + $1.plannedDays }
        let done = model.stages.prefix(model.currentStageIndex).reduce(0) { $0 + $1.plannedDays }
            + min(model.dayInStage, model.currentStage.plannedDays)
        return total > 0 ? Double(done) / Double(total) : 0
    }

    /// Everything marked as improved in the stage check-ins, newest first, without repeats.
    private var improved: [String] {
        var seen = Set<String>()
        return model.checkIns.reversed().flatMap(\.improvements).filter { seen.insert($0).inserted }
    }

    var body: some View {
        let quiz = model.quiz
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("פרופיל העור שלי").font(Theme.headline(19))
                Spacer()
                Text(model.profileUpdatedAt.map { "עודכן \(Self.dateFormatter.string(from: $0))" } ?? "נתוני הדגמה").captionStyle()
            }

            HStack(spacing: 6) {
                Chip(title: "עור \(quiz.effectiveSkinType)", kind: .ai)
                if let sensitivity = quiz.sensitivityText { Chip(title: sensitivity) }
                Spacer(minLength: 0)
                Text("\(Int((programProgress * 100).rounded()))% מהתוכנית").font(.dewy(12, .medium)).foregroundStyle(Theme.sageText)
            }

            ProgressView(value: programProgress).tint(Theme.iris)

            // One line: done, now, next.
            HStack(spacing: 10) {
                if model.currentStageIndex > 0 {
                    status("checkmark.circle.fill", model.stages.prefix(model.currentStageIndex).map(\.name).joined(separator: ", "), Theme.iris)
                }
                status("circle.inset.filled", "עכשיו: \(model.currentStage.name)", Theme.iris)
                if let next = model.nextStage {
                    status("circle", "הבא: \(next.name)", Theme.faint)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.85)

            if !improved.isEmpty {
                Text("השתפר: " + improved.prefix(3).joined(separator: ", "))
                    .font(.dewy(12)).foregroundStyle(Theme.muted).lineLimit(2)
            }

            if let last = model.scans.last, let first = model.scans.first {
                let gain = last.skinScore - first.skinScore
                HStack(spacing: 12) {
                    SkinScoreRing(score: last.skinScore, size: 62, lineWidth: 7, caption: nil)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ציון העור שלי").font(Theme.headline(15))
                        Text(model.scans.count > 1 && gain != 0
                             ? "\(gain > 0 ? "עלה" : "ירד") ב־\(abs(gain)) מאז הסריקה הראשונה"
                             : "לפי הסריקה האחרונה")
                            .font(.dewy(12)).foregroundStyle(gain > 0 ? Theme.sageText : Theme.muted)
                    }
                }
                .padding(.top, 2)
            }
        }
        .dewyCard()
    }

    private func status(_ icon: String, _ text: String, _ color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.dewy(11)).foregroundStyle(color)
            Text(text).font(.dewy(12))
        }
    }
}

// MARK: - Skin score

/// The new skin score after a scan, and how much it went up: a moment of success, no photos.
struct SkinScoreCard: View {
    let before: ScanRecord
    let after: ScanRecord
    /// The very first scan, for "since you started".
    var first: ScanRecord? = nil
    /// Seconds before the count-up starts: longer right after the scan, so the camera screen has slid away first.
    var delay: Double = 0.4
    @State private var shown: Int?
    @State private var celebrate = false

    private var gain: Int { after.skinScore - before.skinScore }

    var body: some View {
        let sinceStart = first.map { after.skinScore - $0.skinScore }
        let best = ScanChange.between(before, after).first { $0.improved }
        VStack(spacing: 10) {
            Text(gain > 0 ? "ציון העור שלך עלה!" : gain == 0 ? "ציון העור שלך יציב" : "ציון העור שלך")
                .font(.dewy(16, .semibold))
            // The score fills a ring as it counts up.
            ZStack {
                Circle().stroke(Theme.track, lineWidth: 12)
                Circle()
                    .trim(from: 0, to: Double(shown ?? before.skinScore) / 100)
                    .stroke(AngularGradient(colors: Theme.accentColors + [Theme.accentColors[0]], center: .center),
                            style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: Theme.accentColors[1].opacity(0.35), radius: 6)
                VStack(spacing: -4) {
                    Text("\(shown ?? before.skinScore)")
                        .font(Theme.display(50))
                        .contentTransition(.numericText(value: Double(shown ?? before.skinScore)))
                    Text("מתוך 100").font(.dewy(11)).foregroundStyle(Theme.muted)
                }
            }
            .frame(width: 150, height: 150)
            .overlay(alignment: .topTrailing) {
                if gain > 0 {
                    Text("+\(gain)")
                        .font(Theme.headline(16))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Capsule().fill(Theme.accentGradient))
                        .shadow(color: Theme.accentColors[2].opacity(0.4), radius: 8, y: 4)
                        .scaleEffect(celebrate ? 1 : 0.4)
                        .opacity(celebrate ? 1 : 0)
                        .offset(x: 18, y: -4)
                }
            }
            .monospacedDigit()
            .environment(\.layoutDirection, .leftToRight)
            .padding(.vertical, 4)

            Text(message(sinceStart: sinceStart))
                .font(.dewy(13))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
            if gain > 0, let best {
                Label { Text("השיפור הכי גדול: \(best.sign.title)") } icon: { GlyphView(glyph: .sparkle, size: 16, accent: true) }
                    .font(.dewy(12, .medium))
                    .foregroundStyle(Theme.sageText)
            }
            if after.isDemo == true {
                Text("תוצאת הדגמה: אין מצלמה במכשיר הזה.").font(.dewy(11)).foregroundStyle(Theme.faint)
            }
        }
        .frame(maxWidth: .infinity)
        .dewyCard()
        .sensoryFeedback(.success, trigger: celebrate) { _, on in on && gain > 0 }
        .task {
            // Count up point by point (about a second in all), then pop the badge.
            guard shown == nil else { return }
            shown = before.skinScore
            try? await Task.sleep(for: .seconds(delay))
            let distance = after.skinScore - before.skinScore
            let steps = max(1, abs(distance))
            let pause = min(0.25, 1.2 / Double(steps))
            for step in 1...steps {
                withAnimation(.snappy) { shown = before.skinScore + (distance == 0 ? 0 : distance.signum() * step) }
                try? await Task.sleep(for: .seconds(pause))
            }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { celebrate = true }
        }
    }

    private func message(sinceStart: Int?) -> String {
        if gain > 0 {
            var text = "מ־\(before.skinScore) ל־\(after.skinScore) מאז הסריקה הקודמת. ההתמדה שלך עובדת."
            if let sinceStart, sinceStart > gain { text += " מאז שהתחלת: \(sinceStart) נקודות." }
            return text
        }
        if gain == 0 { return "העור שומר על ההישג. לפעמים השינוי מתגלה רק בשלב הבא." }
        return "ירידה קטנה מאז הסריקה הקודמת. זה קורה כשמכניסים חומרים חדשים, או בתאורה שונה. השלב הבא יותאם לזה."
    }
}

// MARK: - Level-up nudge

/// On Home: after weeks at the same level, ask for the weekly check, then push to the next level once the skin is ready.
/// Never pushes a level the skin isn't ready for; "not now" brings it back later, a little firmer each time.
struct LevelUpNudgeCard: View {
    @Environment(AppModel.self) private var model
    @Binding var checking: ActiveFamily?
    @State private var leveled: (family: ActiveFamily, level: Int)?

    var body: some View {
        if let leveled {
            celebration(leveled.family, leveled.level)
        } else if let nudge = model.levelUpNudge {
            card(nudge)
        }
    }

    private func card(_ nudge: LevelUpNudge) -> some View {
        let family = nudge.family
        let now = family.level(nudge.progress.level)
        let next = family.level(nudge.progress.level + 1)
        let weeks = nudge.weeksAtLevel
        let weeksText = weeks == 1 ? "שבוע" : "\(weeks) שבועות"
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Label(nudge.ready ? "הגיע הזמן לעלות רמה" : "בדיקה שבועית · \(family.short)",
                      systemImage: nudge.ready ? "arrow.up.circle.fill" : "checklist")
                    .font(.dewy(15, .semibold))
                    .foregroundStyle(nudge.ready ? Theme.iris : Theme.ink)
                Spacer()
                Text("רמה \(nudge.progress.level) מתוך \(nudge.cap)").font(.dewy(12, .medium)).monospacedDigit()
            }
            LadderBar(level: nudge.progress.level, total: family.levels.count, cap: nudge.cap)

            if nudge.ready {
                Text("\(weeksText) על \(now.strength), \(now.frequency), והעור רגוע. כשנשארים באותה רמה העור מתרגל והשיפור נעצר. הרמה הבאה: \(next.strength), \(next.frequency).")
                    .font(.dewy(13))
                if nudge.postponed >= 2 {
                    GuruCard(title: "כבר דחית פעמיים",
                             text: "העור שלך עמד בכל התנאים כבר כמה שבועות. רוב מי שעולה רמה בשלב הזה רואה את השינוי הבא תוך חודש. אם משהו מדאיג אותך, אפשר לעשות קודם בדיקה שבועית.")
                }
                Button("לעלות לרמה \(nudge.progress.level + 1) · +\(Rewards.pointsLevelUp) נקודות") {
                    let level = nudge.progress.level + 1
                    withAnimation {
                        model.levelUp(family)
                        leveled = (family, level)
                    }
                }
                .buttonStyle(.dewyPrimary)
                Button("עוד שבוע באותה רמה") { withAnimation { model.snoozeLevelUp(nudge) } }
                    .buttonStyle(.dewySecondary)
            } else {
                Text("\(weeksText) על \(now.strength). בדיקה של 20 שניות: כל שבוע רגוע מקרב אותך לרמה הבאה. \(model.levelUpBlocker(family) ?? "")")
                    .font(.dewy(13))
                Button("לבדיקה השבועית") { checking = family }
                    .buttonStyle(.dewyPrimary)
                Button("אחר כך") { withAnimation { model.snoozeLevelUp(nudge) } }
                    .font(.dewy(13))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
            }
        }
        .dewyCard()
    }

    private func celebration(_ family: ActiveFamily, _ level: Int) -> some View {
        let now = family.level(level)
        return VStack(alignment: .leading, spacing: 8) {
            Label { Text("עלית לרמה \(level) ב\(family.title)!") } icon: { GlyphView(glyph: .sparkle, size: 18, accent: true) }
                .font(.dewy(16, .semibold)).foregroundStyle(Theme.iris)
            Text("+\(Rewards.pointsLevelUp) נקודות. מעכשיו: \(now.strength), \(now.frequency). אם המוצר מתחלף, נציע אותו בחבילה הבאה או בחנות. שום דבר לא נשלח בלי שתבחרי. אם העור מגיב חזק, נרד רמה בלי בעיה.")
                .font(.dewy(13))
            Button("מעולה") { withAnimation { leveled = nil } }
                .buttonStyle(.dewySecondary)
        }
        .dewyCard()
    }
}
