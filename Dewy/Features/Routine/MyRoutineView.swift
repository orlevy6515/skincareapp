import SwiftUI

/// "השגרה שלי": the daily-use screen for products the user already owns.
struct MyRoutineView: View {
    @Environment(AppModel.self) private var model
    @State private var showSuccess = false
    @State private var selectedStep: RoutineStep?
    @State private var showStageStart = false

    var body: some View {
        NavigationStack {
            Group {
                if model.packageState == .awaitingDelivery {
                    ShippingView { showStageStart = true }
                } else if model.dayInStage >= model.currentStage.plannedDays && model.readiness.isReady {
                    StageCompleteView()
                } else {
                    routine
                }
            }
            .dewyBackground()
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showSuccess) { SuccessSheet() }
            .sheet(item: $selectedStep) { step in
                StepDetailSheet(step: step).presentationDetents([.medium])
            }
            .fullScreenCover(isPresented: $showStageStart) { StageStartView() }
        }
    }

    private var routine: some View {
        @Bindable var model = model
        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("שלב \(model.currentStage.id) · \(model.currentStage.name)").captionStyle()
                        HStack(spacing: 8) {
                            Text("השגרה שלי").font(Theme.display(34))
                            GlyphView(glyph: model.daypart == .evening ? .moon : .sun, size: 26, weight: 2, accent: true)
                                .foregroundStyle(Theme.iris)
                                .id(model.daypart)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        HStack(alignment: .firstTextBaseline, spacing: 1) {
                            Text("\(model.dayInStage)").font(Theme.display(30))
                            Text("/\(model.currentStage.plannedDays)").captionStyle()
                        }
                        .environment(\.layoutDirection, .leftToRight)
                        Text("ימים בחבילה").font(.dewy(10.5)).foregroundStyle(Theme.muted)
                    }
                }
                .padding(.top, 8)

                ProgressView(value: Double(model.dayInStage), total: Double(model.currentStage.plannedDays))
                    .tint(Theme.iris)
                Text("החבילה הגיעה ב־\(model.packageArrivedOn) · עוד \(model.daysLeft) ימים לסיום השלב")
                    .font(.dewy(11))
                    .foregroundStyle(Theme.muted)

                WeekStrip(days: model.lastWeek)
                    .padding(.vertical, 4)

                Picker("זמן", selection: $model.daypart) {
                    ForEach(Daypart.allCases) { part in
                        Text("\(part.rawValue) · \(model.doneCount(for: part))/\(model.steps(for: part).count)").tag(part)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.vertical, 4)
                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: model.daypart)

                if model.daypart == .evening && model.nightMode == .auto {
                    Text("מצב לילה: מסך כהה ורגוע לשגרת הערב")
                        .font(.dewy(11))
                        .foregroundStyle(Theme.muted)
                        .transition(.opacity)
                }

                Color.clear.frame(height: 0)
                    .sensoryFeedback(.success, trigger: partComplete(model.daypart)) { _, now in now }
                if partComplete(model.daypart) {
                    Label {
                        Text("שגרת ה\(model.daypart.rawValue) הושלמה · סומנה בהתקדמות היומית")
                    } icon: {
                        GlyphView(glyph: .sparkle, size: 18, accent: true)
                    }
                        .font(.dewy(13, .medium))
                        .foregroundStyle(Theme.sageText)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }

                VStack(spacing: 2) {
                    let steps = model.steps(for: model.daypart)
                    ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                        stepRow(step, number: index + 1)
                        if index < steps.count - 1 { Divider().overlay(Theme.line) }
                    }
                }

                OwnProductPrompt()

                successCard

                if model.readiness.daysDone && !model.readiness.isReady {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("השלב הבא עוד נעול").font(Theme.headline(19))
                        ReadinessRows(readiness: model.readiness)
                        GuruCard(title: "למה מחכים", text: Guru.notReady(model.readiness))
                    }
                    .dewyCard()
                } else if model.daysLeft <= 7 {
                    endingSoonCard
                }

                Button("הדגמה: לדלג לסוף השלב") { model.jumpToStageEnd() }
                    .font(.dewy(13))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    private func partComplete(_ part: Daypart) -> Bool {
        let log = model.dayLog[DayKey.key()]
        return part == .morning ? (log?.morning ?? false) : (log?.evening ?? false)
    }

    /// Tapping anywhere on the row ticks the step; only the small info button opens the details.
    private func stepRow(_ step: RoutineStep, number: Int) -> some View {
        let done = model.doneSteps.contains(step.id)
        return HStack(spacing: 10) {
            Button {
                withAnimation(.snappy) { model.toggleStep(step) }
            } label: {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(done ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Color.clear))
                            .overlay(Circle().stroke(done ? Color.clear : Theme.chipBorder, lineWidth: 1.2))
                            .shadow(color: Theme.accentColors[1].opacity(done ? 0.4 : 0), radius: 6, y: 2)
                        if done {
                            GlyphView(glyph: .check, size: 16, weight: 3)
                                .foregroundStyle(.white)
                                .transition(.scale(scale: 0.3).combined(with: .opacity))
                        } else {
                            Text("\(number)").font(.dewy(12, .medium))
                        }
                    }
                    .frame(width: 28, height: 28)
                    .pop(on: done)

                    ProductTile(product: step.product, size: 42, corner: 9)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(step.slot) · \(step.product.name)")
                            .font(.dewy(14, .semibold))
                            .foregroundStyle(done ? Theme.sageText : Theme.ink)
                        Text(step.amount).font(.dewy(11)).foregroundStyle(Theme.muted)
                        if model.ownItem(for: step) != nil {
                            Label { Text("מהמדף שלך") } icon: { GlyphView(glyph: .jar, size: 11, weight: 1.6) }
                                .font(.dewy(10.5, .semibold))
                                .foregroundStyle(Theme.accentText)
                                .padding(.horizontal, 6).padding(.vertical, 1.5)
                                .background(Capsule().fill(Theme.iris.opacity(0.12)))
                                .padding(.vertical, 1)
                        }
                        if let found = ActiveFamily.of(step.product) {
                            let level = model.ladders[found.family]?.level ?? 1
                            Text("\(found.family.short) · רמה \(level) מתוך \(found.family.levels.count) · \(found.family.level(level).frequency)")
                                .font(.dewy(10.5)).foregroundStyle(Theme.sageText)
                        }
                        if model.ownItem(for: step) == nil, let supply = model.supply(for: step.product) {
                            Text(supply.shouldReorder ? "● \(supply.note) · להזמין שוב" : supply.note)
                                .font(.dewy(10.5))
                                .foregroundStyle(supply.shouldReorder ? Theme.rose : Theme.muted)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .foregroundStyle(Theme.ink)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.selection, trigger: done)
            .accessibilityLabel("\(step.slot), \(step.product.name)")
            .accessibilityValue(done ? "בוצע" : "לא בוצע")
            .accessibilityHint("הקשה מסמנת את השלב")

            Button { selectedStep = step } label: {
                Image(systemName: "info.circle")
                    .font(.dewy(18))
                    .foregroundStyle(Theme.muted)
                    .frame(width: 40, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("פרטים על \(step.product.name)")
        }
        .padding(.vertical, 8)
        // Done steps turn iris on a lavender band (no strike-through line).
        .padding(.leading, 8)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(done ? Theme.sage : .clear))
        .animation(.snappy, value: done)
    }

    private var successCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("שמת לב לשינוי?").font(.dewy(14, .semibold))
                Text("סמני הצלחה ותעדי אותה").font(.dewy(12)).foregroundStyle(Theme.sageText)
            }
            Spacer()
            Button("+ הצלחה") { showSuccess = true }
                .font(.dewy(13, .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(Capsule().fill(Theme.accentGradient))
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))
        .padding(.top, 6)
    }

    @ViewBuilder
    private var endingSoonCard: some View {
        if let next = model.nextStage {
            VStack(alignment: .leading, spacing: 4) {
                Text("שלב ה\(model.currentStage.name) מסתיים בעוד \(model.daysLeft) ימים").font(.dewy(14, .semibold))
                Text("הבא בתור: \(next.name). \(next.goal) אפשר להזמין מראש כדי שהחבילה תגיע בזמן.")
                    .captionStyle()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .dewyCard()
        }
    }
}

struct StepDetailSheet: View {
    let step: RoutineStep

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ProductTile(product: step.product, size: 64, corner: 12)
                VStack(alignment: .leading, spacing: 2) {
                    Text(step.product.brand).captionStyle()
                    Text(step.product.name).font(.dewy(18, .semibold))
                    Chip(title: step.product.keyActive, kind: .plain)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("איך משתמשים").font(.dewy(14, .semibold))
                Text(step.amount)
            }
            if !step.product.why.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Label { Text("למה זה בשגרה שלך") } icon: { GlyphView(glyph: .sparkle, size: 18, accent: true) }
                        .font(.dewy(14, .semibold))
                        .foregroundStyle(Theme.sageText)
                    Text(step.product.why)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))
            }
            Spacer()
        }
        .font(.dewy(15))
        .padding(24)
        .dewyBackground()
    }
}
