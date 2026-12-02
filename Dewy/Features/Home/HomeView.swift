import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @State private var showSuccess = false
    @State private var showIrritation = false
    @State private var selectedStage: Stage?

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
                        StageMapView(stages: model.stages, currentWeek: model.dayInStage / 7 + 1) { stage in
                            selectedStage = stage
                        }
                    }
                    ReorderCard()
                    ReminderPromptCard()
                    followingStrip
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
            .sheet(item: $selectedStage) { stage in
                StageDetailSheet(stage: stage)
                    .presentationDetents([.medium])
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                (Text(greeting + ", ") + Text(Mock.me.name).foregroundStyle(Theme.auroraText))
                    .font(Theme.display(32))
                Text("שלב \(model.currentStage.id) מתוך \(model.stages.count) · \(model.currentStage.name) · שבוע \(model.dayInStage / 7 + 1)")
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

    private var followingStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("במעקב").font(.dewy(15, .semibold))
                Spacer()
                Button("סימון הצלחה") { showSuccess = true }
                    .font(.dewy(13))
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(Mock.following) { person in
                        NavigationLink(value: person) {
                            VStack(spacing: 4) {
                                FaceAvatar(index: person.face, size: 50, ring: person.streak > 30)
                                Text(person.name.components(separatedBy: " ").first ?? person.name)
                                    .font(.dewy(12))
                                    .foregroundStyle(Theme.ink)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
            }
        }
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
            case .current:
                Text("השלב הנוכחי שלך").foregroundStyle(Theme.sageDeep)
            case .locked:
                Text("ייפתח אחרי סיום השלב הקודם, עם 80% התמדה ובלי גירוי חזק ב־14 הימים האחרונים.")
                    .captionStyle()
                let previous = model.stages.first { $0.id == stage.id - 1 }
                GuruCard(title: "למה דווקא בסדר הזה?", text: Guru.whyOrder(stage, after: previous))
            }
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.porcelain)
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
