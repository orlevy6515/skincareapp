import SwiftUI

/// Sales and decision screen shown after the scan: the person's own stage plan (from their ranking),
/// each stage's routine, alternatives and price.
struct RoutineOfferView: View {
    @Environment(AppModel.self) private var model
    var onDone: () -> Void

    @State private var part: Daypart = .morning
    @State private var stageIndex = 0
    @State private var chosen: [String: Product] = [:]   // step id → swapped product
    @State private var showCheckout = false
    @State private var addMasks = false
    @State private var program: [Stage] = []

    private var stage: Stage? { program.indices.contains(stageIndex) ? program[stageIndex] : nil }
    private var routine: Recommender.Routine { Recommender.routine(for: model.quiz, focus: stage?.focus) }
    private var steps: [RoutineStep] { part == .morning ? routine.morning : routine.evening }

    /// Swaps are kept per product slot (morning and evening share a product).
    private func key(_ step: RoutineStep) -> String { String(step.id.split(separator: "-").dropLast().joined(separator: "-")) }

    private func applied(_ list: [RoutineStep]) -> [RoutineStep] {
        list.map { step in
            guard let p = chosen[key(step)] else { return step }
            var s = step
            s.product = p
            s.amount = p.howTo
            s.reason = Recommender.reason(for: p, slot: step.slot, q: model.quiz, focus: stage?.focus)
            return s
        }
    }

    private var total: Int {
        var seen = Set<String>()
        let products = applied(routine.morning + routine.evening).map(\.product).filter { seen.insert($0.id).inserted }
        return products.reduce(0) { $0 + $1.price } + (addMasks ? 24 : 0)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if let stage {
                    Text("שלב \(stage.id) מתוך \(program.count) · \(stage.name) · \(stage.weeks) שבועות").captionStyle()
                }
                Text(stageIndex == 0 ? "השגרה המומלצת לך" : "תצוגה מקדימה: שלב \(stageIndex + 1)").font(.system(size: 26, weight: .semibold))

                timeline

                if let stage {
                    Label(stage.goal + " " + basis, systemImage: "sparkles")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.sageText)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.sage))
                }

                Picker("זמן", selection: $part) {
                    ForEach(Daypart.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                HStack(alignment: .firstTextBaseline) {
                    Text("\(steps.count) שלבים · תקציב עד \(shekels(Int(model.quiz.budget)))").captionStyle()
                    Spacer()
                    Text("סה״כ לשלב ").captionStyle()
                    Text(shekels(total)).font(.system(size: 18, weight: .medium)).monospacedDigit()
                }

                if let over = routine.minimumOverBudget {
                    InfoNote(title: "השגרה הבטוחה הכי זולה עוברת את התקציב ב־\(shekels(over))",
                             text: "לא ויתרנו על ניקוי, טיפול, קרם והגנה. אפשר להגדיל את התקציב או לבחור חלופות זולות יותר למטה.")
                }

                ForEach(Array(applied(steps).enumerated()), id: \.element.id) { index, step in
                    stepCard(step, original: steps[index], number: index + 1)
                }

                Toggle(isOn: $addMasks) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("תוספת: מסכת בד ×2 בשבוע").font(.system(size: 13, weight: .semibold))
                        Text("לא חובה · +₪24").captionStyle()
                    }
                }
                .tint(Theme.sageDeep)
                .dewyCard(padding: 10)

                Text("ההמלצות הן הכוונה קוסמטית בלבד ואינן ייעוץ רפואי. מומלץ לבצע בדיקת רגישות לפני שימוש במוצר חדש. המחירים משוערים.")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted)

                if stageIndex == 0 {
                    Button("רכישת שלב 1 · \(shekels(total))") { showCheckout = true }
                        .buttonStyle(.dewyPrimary)
                } else {
                    Text("השלב הזה ייפתח אחרי שתסיימי את השלב הקודם. המוצרים יכולים להשתנות לפי ההתקדמות שלך.").captionStyle()
                    Button("חזרה לשלב 1") { withAnimation { stageIndex = 0; chosen = [:] } }
                        .buttonStyle(.dewySecondary)
                }
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationTitle("התוכנית שלך")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if program.isEmpty { program = Program.stages(for: model.quiz) } }
        .sheet(isPresented: $showCheckout) {
            CheckoutSheet(title: "חבילת שלב \(stage?.name ?? "")", total: total) {
                var stages = program
                if !stages.isEmpty { stages[0].price = total }
                model.startProgram(stages, morning: applied(routine.morning), evening: applied(routine.evening), paid: total)
                onDone()
                model.selectedTab = .routine
            }
            .presentationDetents([.medium])
        }
    }

    private var basis: String {
        let ranked = model.quiz.ranking.map(\.rawValue)
        return ranked.isEmpty ? "" : "לפי סדר העדיפות שלך: " + ranked.joined(separator: " ← ")
    }

    private var timeline: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(program.enumerated()), id: \.element.id) { i, stage in
                    Button {
                        withAnimation { stageIndex = i; chosen = [:] }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(stage.id). \(stage.name)").font(.system(size: 12, weight: .semibold))
                            Text("\(stage.weeks) שב׳ · \(shekels(i == stageIndex ? total : stage.price))").font(.system(size: 10.5)).foregroundStyle(Theme.muted)
                        }
                        .padding(.horizontal, 10).padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 10).fill(i == stageIndex ? Theme.stone : .white))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(i == stageIndex ? Theme.ink : Theme.line, lineWidth: i == stageIndex ? 1 : Theme.hairline))
                        .foregroundStyle(Theme.ink)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(1)
        }
    }

    private func stepCard(_ step: RoutineStep, original: RoutineStep, number: Int) -> some View {
        let product = step.product
        let swapped = chosen[key(step)] != nil
        let fit = Recommender.fit(product, model.quiz)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                ProductTile(product: product, size: 52, corner: 12)
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(number). \(step.slot) · \(product.brand)").captionStyle()
                    Text(product.name).font(.system(size: 15, weight: .bold)).lineLimit(2)
                    Text(product.keyActive + (fit.map { " · התאמה \($0)%" } ?? "")).font(.system(size: 11)).foregroundStyle(Theme.muted).lineLimit(2)
                }
                Spacer(minLength: 4)
                Text(shekels(product.price)).font(.system(size: 14, weight: .medium)).monospacedDigit()
            }
            if let reason = step.reason, !reason.isEmpty {
                Label(reason, systemImage: "sparkles")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.sageText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(step.amount).font(.system(size: 11.5)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
            if !original.alternatives.isEmpty {
                Text("חלופות").font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                if swapped {
                    altRow(step: step, product: original.product, tradeOff: "ההמלצה המקורית")
                }
                ForEach(original.alternatives.filter { $0.product.id != product.id }) { alt in
                    altRow(step: step, product: alt.product, tradeOff: alt.tradeOff)
                }
            }
        }
        .dewyCard(padding: 10, highlighted: swapped)
    }

    private func altRow(step: RoutineStep, product: Product, tradeOff: String) -> some View {
        Button {
            withAnimation {
                let k = key(step)
                let originalID = (routine.morning + routine.evening).first { key($0) == k }?.product.id
                chosen[k] = product.id == originalID ? nil : product
            }
        } label: {
            HStack(spacing: 8) {
                ProductTile(product: product, size: 32, corner: 7)
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(product.brand) · \(product.name)").font(.system(size: 12, weight: .semibold)).lineLimit(1)
                    Text(tradeOff).font(.system(size: 11)).foregroundStyle(Theme.muted).lineLimit(2)
                }
                Spacer(minLength: 4)
                Text(shekels(product.price)).font(.system(size: 12)).monospacedDigit()
                Image(systemName: "arrow.left.arrow.right").font(.system(size: 11)).foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.warm))
            .foregroundStyle(Theme.ink)
        }
        .buttonStyle(.plain)
    }
}

/// Mock checkout. Real payments go through Apple Pay / cards via a payment provider (never In-App Purchase).
struct CheckoutSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let title: String
    let total: Int
    var onPaid: () -> Void
    @State private var paid = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if paid {
                Spacer()
                Image(systemName: "checkmark.circle").font(.system(size: 48, weight: .thin)).frame(maxWidth: .infinity)
                Text("ההזמנה התקבלה").font(Theme.display(24)).frame(maxWidth: .infinity)
                Text("ספירת הימים תתחיל כשתסמני שהחבילה הגיעה.").captionStyle().frame(maxWidth: .infinity)
                Spacer()
                Button("סגירה") { dismiss(); onPaid() }.buttonStyle(.dewyPrimary)
            } else {
                Text(title).font(.system(size: 18, weight: .semibold))
                row("סכום ביניים", shekels(total))
                row("משלוח", "חינם")
                row("נקודות שיצברו", "+\(total)")
                Divider()
                row("לתשלום (כולל מע״מ)", shekels(total)).fontWeight(.semibold)
                Text("גרסת הדגמה: לא מתבצע חיוב אמיתי.").captionStyle()
                Spacer()
                Button {
                    withAnimation { paid = true }
                    model.points += total
                } label: {
                    Label("לתשלום עם Apple Pay", systemImage: "apple.logo")
                }
                .buttonStyle(.dewyPrimary)
            }
        }
        .padding(24)
        .background(Theme.porcelain)
    }

    private func row(_ a: String, _ b: String) -> some View {
        HStack { Text(a); Spacer(); Text(b).monospacedDigit() }.font(.subheadline)
    }
}
