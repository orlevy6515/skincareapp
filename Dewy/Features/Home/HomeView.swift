import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @State private var showSuccess = false
    @State private var showIrritation = false
    @State private var selectedStage: Stage?
    @State private var toleranceCheck: ActiveFamily?

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if let expired = model.expiredPoints {
                        InfoNote(title: "\(expired.formatted()) נקודות פגו",
                                 text: "עברו יותר מ־\(Rewards.pointsExpireAfterDays) ימים בלי פעילות. מהיום כל שגרה צוברת מחדש.")
                            .onTapGesture { model.expiredPoints = nil }
                    }
                    todayCard
                    VStack(alignment: .leading, spacing: 8) {
                        Text("המפה שלי").font(.dewy(15, .semibold))
                        StageMapView(stages: model.stages, currentWeek: model.currentWeek) { stage in
                            selectedStage = stage
                        }
                    }
                    LevelUpNudgeCard(checking: $toleranceCheck)
                    ReminderPromptCard()
                    Button {
                        showIrritation = true
                    } label: {
                        Label("העור שלי מגיב", systemImage: "exclamationmark.circle")
                    }
                    .buttonStyle(.dewySecondary)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            // Room for the tab bar, so the last button is never hidden behind it.
            .safeAreaPadding(.bottom, 80)
            .background(Theme.porcelain)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Person.self) { person in
                PublicProfileView(person: person)
            }
            .navigationDestination(for: String.self) { _ in RewardsView() }
            .sheet(isPresented: $model.celebratePerfectWeek) { PerfectWeekSheet().presentationDetents([.medium]) }
            .sheet(isPresented: $showSuccess) { SuccessSheet() }
            .sheet(isPresented: $showIrritation) { IrritationSheet() }
            .sheet(item: $toleranceCheck) { family in
                ToleranceCheckSheet(family: family).presentationDetents([.large])
            }
            .sheet(item: $selectedStage) { stage in
                StageDetailSheet(stage: stage)
                    .presentationDetents(stage.status == .locked ? [.medium] : [.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                (Text(greeting + ", ") + Text(model.me.name).foregroundStyle(Theme.auroraText))
                    .font(Theme.display(32))
                Text("שלב \(model.currentStage.id) מתוך \(model.stages.count) · \(model.currentStage.name) · שבוע \(model.currentWeek)")
                    .font(.dewy(14))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            StreakBadge(days: model.streak)
            NavigationLink(value: "rewards") {
                VStack(spacing: 0) {
                    Text(model.points, format: .number)
                        .font(.dewy(15, .medium))
                        .monospacedDigit()
                    Text("נקודות").font(.dewy(10)).opacity(0.75)
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(LinearGradient(colors: [Theme.aurora[0], Theme.aurora[2]], startPoint: .leading, endPoint: .trailing)))
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 8)
        .riseIn()
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<12: return "בוקר טוב"
        case 12..<17: return "צהריים טובים"
        case 17..<21: return "ערב טוב"
        default: return "לילה טוב"
        }
    }

    private var todayCard: some View {
        Button {
            model.selectedTab = .routine
        } label: {
            VStack(spacing: 12) {
            HStack(spacing: 12) {
                ProgressRing(progress: Double(model.dayInStage) / Double(model.currentStage.plannedDays))
                    .frame(width: 46, height: 46)
                    .overlay(Text("\(model.dayInStage)").font(.dewy(15, .light)).monospacedDigit())
                VStack(alignment: .leading, spacing: 2) {
                    Text("היום: שגרת בוקר \(model.doneCount(for: .morning))/\(model.morning.count) · ערב \(model.doneCount(for: .evening))/\(model.evening.count)")
                        .font(.dewy(14, .semibold))
                    Text("יום \(model.dayInStage) מתוך \(model.currentStage.plannedDays) · עוד \(model.daysLeft) ימים לסיום השלב")
                        .captionStyle()
                }
                Spacer()
                Image(systemName: "chevron.forward").font(.dewy(12)).foregroundStyle(Theme.faint)
            }
            WeekStrip(days: model.lastWeek)
            }
            .foregroundStyle(Theme.ink)
            .dewyCard()
        }
        .buttonStyle(.plain)
    }
}

struct ProgressRing: View {
    let progress: Double
    var lineWidth: CGFloat = 4
    @State private var shown = 0.0

    var body: some View {
        ZStack {
            Circle().stroke(Theme.track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(1, max(0, progress)) * shown)
                .stroke(AngularGradient(colors: Theme.aurora + [Theme.aurora[0]], center: .center),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .onAppear { withAnimation(.easeOut(duration: 0.9)) { shown = 1 } }
    }
}

struct StageDetailSheet: View {
    @Environment(AppModel.self) private var model
    let stage: Stage

    var body: some View {
        ScrollView {
        VStack(alignment: .leading, spacing: 12) {
            Text("שלב \(stage.id)").captionStyle()
            Text(stage.name).font(Theme.display(28))
            Text(stage.goal)
            HStack {
                Chip(title: "\(stage.weeks) שבועות · \(stage.plannedDays) ימים")
                Chip(title: stage.reward.title, kind: .ai, systemImage: "gift")
            }
            switch stage.status {
            case .done(let stars):
                HStack { Text("הושלם"); StarsView(rating: stars, size: 13) }
                if let scan = model.scans.last(where: { $0.stageID == stage.id }) {
                    Label("ציון עור בסוף השלב: \(scan.skinScore)", systemImage: "sparkles")
                        .font(.dewy(13, .medium)).foregroundStyle(Theme.sageText)
                }
                routineSection
            case .current:
                Text("השלב הנוכחי שלך").foregroundStyle(Theme.sageDeep)
                routineSection
            case .locked:
                Text("ייפתח אחרי סיום השלב הקודם, עם 80% התמדה ובלי גירוי חזק ב־14 הימים האחרונים.")
                    .captionStyle()
                let previous = model.stages.first { $0.id == stage.id - 1 }
                GuruCard(title: "למה דווקא בסדר הזה?", text: Guru.whyOrder(stage, after: previous))
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.porcelain)
    }

    /// The routine of this stage: morning and evening, with what carried on to the next stage.
    @ViewBuilder
    private var routineSection: some View {
        if let routine = model.routine(for: stage) {
            let nextStage = model.stages.first { $0.id == stage.id + 1 }
            let carriedOn = nextStage.flatMap { model.routine(for: $0)?.productIDs } ?? []
            let isCurrent = stage.id == model.currentStage.id
            Text(isCurrent ? "השגרה שלי עכשיו" : "השגרה שלי בשלב הזה")
                .font(.dewy(17, .semibold))
                .padding(.top, 6)
            routineList("בוקר", icon: "sun.max", steps: routine.morning, carriedOn: isCurrent ? [] : carriedOn)
            routineList("ערב", icon: "moon", steps: routine.evening, carriedOn: isCurrent ? [] : carriedOn)
            if !isCurrent && !carriedOn.isEmpty, let nextStage {
                Text("\"ממשיך הלאה\": המוצר נשאר איתך גם בשלב ה\(nextStage.name).").captionStyle()
            }
        }
    }

    private func routineList(_ title: String, icon: String, steps: [RoutineStep], carriedOn: Set<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon).font(.dewy(14, .semibold))
            ForEach(steps) { step in
                HStack(spacing: 10) {
                    ProductTile(product: step.product, size: 40)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(step.slot + " · " + step.product.brand).captionStyle()
                        Text(step.product.name).font(.dewy(13)).lineLimit(2)
                    }
                    Spacer(minLength: 4)
                    if carriedOn.contains(step.product.id) {
                        Text("ממשיך הלאה")
                            .font(.dewy(11, .medium))
                            .foregroundStyle(Theme.sageText)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Capsule().fill(Theme.sage))
                    }
                }
            }
        }
        .dewyCard(padding: 12)
    }
}

struct IrritationSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var level = 0

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("מה קורה לעור?").font(Theme.display(24))
                Picker("עוצמה", selection: $level) {
                    Text("קל").tag(0)
                    Text("בינוני").tag(1)
                    Text("חזק").tag(2)
                }
                .pickerStyle(.segmented)
                Group {
                    if level < 2 {
                        Text(level == 0
                             ? "נמשיך באותה רמה ונבדוק שוב בעוד שבוע. אם זה מחמיר, עדכני כאן."
                             : "נשהה את החומר הפעיל החדש ביותר ל־3 עד 7 ימים, ונספור מחדש את השבועות הרגועים לפני עלייה ברמה. בינתיים: ניקוי עדין, קרם לחות ו־SPF.")
                    } else {
                        Text("ירדנו רמה אחת בכל החומרים הפעילים, והשלב הבא ייפתח רק אחרי שבועיים רגועים. אם יש נפיחות, פריחה, או שהתגובה נמשכת יותר משבוע: הפסיקי את השימוש ופני לרופא/ת עור.")
                            .foregroundStyle(Theme.rose)
                    }
                }
                .font(.dewy(15))
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(level < 2 ? Theme.sage : Theme.warm))
                Spacer()
                Button("שמירה") {
                    model.reportIrritation(level: level)
                    dismiss()
                }
                .buttonStyle(.dewyPrimary)
            }
            .padding(20)
            .background(Theme.porcelain)
            .navigationTitle("העור שלי מגיב")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("ביטול") { dismiss() } }
            }
        }
    }
}
