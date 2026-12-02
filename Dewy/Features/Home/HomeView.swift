import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @State private var showSuccess = false
    @State private var showIrritation = false
    @State private var selectedStage: Stage?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    todayCard
                    StageMapView(stages: model.stages, currentWeek: model.dayInStage / 7 + 1) { stage in
                        selectedStage = stage
                    }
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
            .contentMargins(.bottom, 32, for: .scrollContent)
            .background(Theme.porcelain)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Person.self) { person in
                PublicProfileView(person: person)
            }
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
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            VStack(spacing: 0) {
                Text(model.points, format: .number)
                    .font(.system(size: 15, weight: .medium))
                    .monospacedDigit()
                Text("נקודות").font(.system(size: 10)).opacity(0.75)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(LinearGradient(colors: [Theme.aurora[0], Theme.aurora[2]], startPoint: .leading, endPoint: .trailing)))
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
            HStack(spacing: 12) {
                ProgressRing(progress: Double(model.dayInStage) / Double(model.currentStage.plannedDays))
                    .frame(width: 46, height: 46)
                    .overlay(Text("\(model.dayInStage)").font(.system(size: 15, weight: .light)).monospacedDigit())
                VStack(alignment: .leading, spacing: 2) {
                    Text("היום: שגרת בוקר \(model.doneCount(for: .morning))/\(model.morning.count) · ערב \(model.doneCount(for: .evening))/\(model.evening.count)")
                        .font(.system(size: 14, weight: .semibold))
                    Text("יום \(model.dayInStage) מתוך \(model.currentStage.plannedDays) · עוד \(model.daysLeft) ימים לסיום השלב")
                        .captionStyle()
                }
                Spacer()
                Image(systemName: "chevron.forward").font(.caption).foregroundStyle(Theme.faint)
            }
            .foregroundStyle(Theme.ink)
            .dewyCard()
        }
        .buttonStyle(.plain)
    }

    private var followingStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("במעקב").font(.system(size: 15, weight: .semibold))
                Spacer()
                Button("סימון הצלחה") { showSuccess = true }
                    .font(.footnote)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(Mock.following) { person in
                        NavigationLink(value: person) {
                            VStack(spacing: 4) {
                                FaceAvatar(index: person.face, size: 50, ring: person.streak > 30)
                                Text(person.name.components(separatedBy: " ").first ?? person.name)
                                    .font(.caption)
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
            }
            Spacer()
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.porcelain)
    }
}

struct IrritationSheet: View {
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
                        Text("נשהה את החומר הפעיל החדש ביותר (סרום ויטמין C) ל־3 עד 7 ימים. בינתיים: ניקוי עדין, קרם לחות סנטלה ו־SPF. אחר כך נחזור בהדרגה.")
                    } else {
                        Text("אם יש נפיחות, פריחה, או שהתגובה נמשכת יותר משבוע: הפסיקי את השימוש ופני לרופא/ת עור.")
                            .foregroundStyle(Theme.rose)
                    }
                }
                .font(.subheadline)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(level < 2 ? Theme.sage : Theme.warm))
                Spacer()
                Button("שמירה") { dismiss() }.buttonStyle(.dewyPrimary)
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
