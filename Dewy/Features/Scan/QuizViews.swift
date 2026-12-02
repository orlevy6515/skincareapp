import SwiftUI

/// The questionnaire, one question per screen. Prefilled from the photo analysis; the user's answer always wins.
enum QuizStep: Int, CaseIterable {
    case gender, age, skinType, feel, aiConfirm, ranking, followUp, severity,
         reactions, currentRoutine, health, climate, lifestyle, routineStyle

    var heroIndex: Int { rawValue % Photos.faces.count }
}

/// All questions live in one screen with its own back button, so going back always moves exactly one question.
struct QuizStepView: View {
    @Environment(AppModel.self) private var model
    @Binding var path: [ScanStep]

    private var index: Int { min(max(model.quizIndex, 0), QuizStep.allCases.count - 1) }
    private var step: QuizStep { QuizStep.allCases[index] }
    private var quiz: QuizAnswers { model.quiz }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hero
                VStack(alignment: .leading, spacing: 12) {
                    GrabHandle().padding(.top, -6)
                    QuizProgress(current: index, total: QuizStep.allCases.count) { i in
                        withAnimation(.snappy) { model.quizIndex = i }
                    }
                    content.riseIn(delay: 0.05)
                }
                .padding(16)
                .padding(.bottom, 8)
                .background(
                    UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32, style: .continuous)
                        .fill(Theme.porcelain)
                )
                .offset(y: -24)
                .padding(.bottom, -24)
            }
        }
        .id(index)
        .background(Theme.porcelain)
        .ignoresSafeArea(edges: .top)
        .safeAreaInset(edge: .bottom) { footer }
        .navigationTitle("שאלה \(index + 1) מתוך \(QuizStep.allCases.count)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { back() } label: {
                    Image(systemName: "chevron.backward")
                        .font(.system(size: 15, weight: .semibold))
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(.ultraThinMaterial))
                }
                .foregroundStyle(Theme.ink)
                .accessibilityLabel("חזרה")
            }
        }
    }

    // MARK: Hero photo (a calm photo above a card)

    private var hero: some View {
        Color.clear
            .frame(height: 210)
            .overlay {
                AssetPhoto(name: "quiz_\(step.rawValue)") {
                    AssetPhoto(name: Photos.face(step.heroIndex)) {
                        AuroraBackground()
                            .overlay(alignment: .bottom) {
                                GlassTile(corner: 24) {
                                    Image(systemName: heroSymbol)
                                        .font(.system(size: 30, weight: .light))
                                        .foregroundStyle(.white)
                                        .frame(width: 76, height: 76)
                                }
                                .padding(.bottom, 52)
                            }
                    }
                }
            }
            .clipped()
    }

    private var heroSymbol: String {
        switch step {
        case .gender, .age: "person"
        case .skinType, .feel: "drop"
        case .aiConfirm: "sparkles"
        case .ranking: "list.number"
        case .followUp, .severity: "viewfinder"
        case .reactions: "exclamationmark.shield"
        case .currentRoutine: "list.bullet"
        case .health: "heart"
        case .climate: "sun.max"
        case .lifestyle: "moon.zzz"
        case .routineStyle: "clock"
        }
    }

    // MARK: Footer

    private var footer: some View {
        VStack(spacing: 6) {
            if step == .age && quiz.isChild {
                Button("לחשבון ההורה") { path = [] }
                    .buttonStyle(.dewyPrimary)
            } else {
                Button(index == QuizStep.allCases.count - 1 ? "לסיכום הפרופיל" : "הבא") { next() }
                    .buttonStyle(.dewyPrimary)
                    .disabled(step == .ranking && quiz.ranking.isEmpty)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    private func next() {
        if index + 1 < QuizStep.allCases.count {
            withAnimation(.snappy) { model.quizIndex = index + 1 }
        } else {
            path.append(.summary)
        }
    }

    private func back() {
        if index > 0 {
            withAnimation(.snappy) { model.quizIndex = index - 1 }
        } else if !path.isEmpty {
            path.removeLast()
        }
    }

    // MARK: Content per step

    @ViewBuilder
    private var content: some View {
        @Bindable var quiz = model.quiz
        switch step {
        case .gender:
            QuizTitle("נעים להכיר", "איך לפנות אלייך? זה משפיע רק על הניסוח באפליקציה.")
            SingleChoice(options: ["אישה", "גבר", "מעדיפ/ה לא לומר"], selection: $quiz.gender)

        case .age:
            QuizTitle("מה הגיל שלך?", "הגיל משנה את מה שהעור צריך, ומה שעדיף לו לא לקבל.")
            SingleChoice(options: ["מתחת ל־13", "13–17", "18–24", "25–34", "35–44", "45–54", "55+"], selection: $quiz.ageBand, columns: 2)
            if quiz.isChild {
                InfoNote(title: "פרופיל ילד בחשבון של הורה", text: "מתחת לגיל 13 אין סריקה ואין תמונות. ההורה מוסיף פרופיל ילד מתוך החשבון שלו ומקבל שגרה בסיסית: ניקוי עדין, לחות והגנה. זה כל מה שעור של ילד צריך.")
            } else if quiz.isTeen {
                InfoNote(title: "שגרה עדינה לגיל ההתבגרות", text: "ניקוי, לחות והגנה, ולאקנה חומרים עדינים בלבד. בלי רטינול ואנטי־אייג׳ינג. החשבון יקושר להורה שמאשר הסכמה ורכישות. התמונות נשארות פרטיות.")
            }

        case .skinType:
            QuizTitle("מה סוג העור שלך?", "מילאנו מראש לפי הסריקה. אפשר לשנות.")
            IconGrid(options: [("יבש", "sun.dust"), ("שמן", "drop.fill"), ("מעורב", "circle.lefthalf.filled"), ("רגיל", "circle"), ("רגיש", "hand.raised"), ("לא יודעת", "questionmark.circle")],
                     selection: $quiz.skinType, aiPick: quiz.photoAnalysis?.suggestedSkinType ?? "מעורב")
            if let a = quiz.photoAnalysis, quiz.skinType == "יבש", a.metric("shine") >= 0.45 {
                InfoNote(title: "בתמונה ראינו ברק באזור T", text: "ייתכן שהעור יבש בלחיים ושומני במצח ובאף, כלומר מעורב. השאלה הבאה תעזור לנו להחליט.")
            } else if let a = quiz.photoAnalysis, quiz.skinType == "שמן", a.metric("shine") < 0.2 {
                InfoNote(title: "בתמונה העור נראה די מט", text: "אולי צילמת מיד אחרי ניקוי. השאלה הבאה תעזור לנו להחליט.")
            }

        case .feel:
            QuizTitle("איך העור מרגיש שעה אחרי הניקוי?", quiz.skinType == "לא יודעת" ? "התשובה תעזור לנו לקבוע את סוג העור שלך." : "בלי קרם, בלי איפור.")
            SingleChoice(options: ["מתוח ויבש", "נוח, לפעמים קצת יבש", "רגיל, בלי תחושה מיוחדת", "שומני באזור T עד הצהריים", "שומני בכל הפנים"], selection: $quiz.feelAfterCleansing)

        case .aiConfirm:
            QuizTitle("זה מה שהסריקה ראתה", "אשרי או תקני. התשובה שלך תמיד קובעת.")
            AIConfirmList(quiz: quiz)

        case .ranking:
            QuizTitle("על מה הכי דחוף לך לעבוד?", "לחצי לפי סדר הדחיפות, עד \(QuizAnswers.maxRanked). כל תחום יהיה שלב בתוכנית, לפי הסדר שבחרת.")
            RankingPicker(quiz: quiz)

        case .followUp:
            FollowUpView(quiz: quiz)

        case .severity:
            QuizTitle("עד כמה זה מורגש?", "סמני רק את מה שרלוונטי לך. האפשרויות שסומנו כבר הגיעו מהסריקה.")
            SeverityGrid(quiz: quiz)

        case .reactions:
            QuizTitle("איך העור שלך מגיב לחומרים פעילים?", nil)
            SingleChoice(options: ["רגישה מאוד, נוטה לפצעונים או לגירוי", "לפעמים מגורה בהתחלה, אבל מסתדרת", "מסתגלת בקלות למוצרים חדשים", "סובלת הכל, אף פעם לא מגיבה"], selection: $quiz.reactionToActives)
            SubTitle("היו לך תגובות לאחד מאלה?")
            MultiChips(options: ["רטינול", "חומצות (AHA/BHA)", "ויטמין C", "בנזואיל פרוקסיד", "בישום", "שמנים אתריים", "אלכוהול", "לא ידוע לי"], selection: $quiz.reactedTo)
            TextField("אלרגיות ידועות (לא חובה)", text: $quiz.allergies)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(.white))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: Theme.hairline))

        case .currentRoutine:
            QuizTitle("במה את משתמשת היום?", "כדי שלא נכפיל מוצרים ולא נשלב חומרים שמתנגשים.")
            MultiChips(options: ["ניקוי", "טונר", "סרום", "קרם לחות", "קרם הגנה", "רטינול", "חומצות", "מסכות", "שום דבר קבוע"], selection: $quiz.currentProducts)
            SubTitle("טיפול במרשם רופא?")
            MultiChips(options: ["טרטינואין (רטין־A)", "אדפלן (דיפרין)", "אנטיביוטיקה למריחה", "רואקוטן", "קרם סטרואידים", "אין"], selection: $quiz.prescriptions)
            if quiz.prescriptions.contains("רואקוטן") {
                InfoNote(title: "בזמן טיפול ברואקוטן", text: "העור יבש ורגיש מאוד. נבנה רק שגרת לחות והגנה, בלי חומרים פעילים, עד שהרופא/ה יאשרו.")
            }

        case .health:
            QuizTitle("כמה שאלות בריאות", "כדי לשמור עלייך. התשובות פרטיות.")
            SubTitle("הריון או הנקה")
            SingleChoice(options: ["לא", "בהריון", "מניקה", "מנסה להיכנס להריון"], selection: $quiz.pregnancy, columns: 2)
            SubTitle("אובחנת באחד מאלה?")
            MultiChips(options: ["רוזציאה", "אקזמה", "פסוריאזיס", "דרמטיטיס סבוראית", "אף אחד"], selection: $quiz.conditions)
            if quiz.isPregnant {
                InfoNote(title: "שגרה בטוחה להריון ולהנקה", text: "נוריד רטינואידים מכל סוג, ונמליץ להתייעץ לפני סליצילית בריכוז גבוה או חומצה טרנקסמית.")
            }

        case .climate:
            QuizTitle("נתאים את השגרה למזג האוויר שלך", "קרינת UV, לחות וזיהום אוויר משנים את המרקמים, ההגנה והניקוי שנמליץ עליהם.")
            LocalClimateView(quiz: quiz)
            SubTitle("מה הכי מתאר אותך מול השמש?")
            SingleChoice(options: ["הרבה בחוץ, אורח חיים פעיל", "מורחת קרם הגנה בבוקר ולא מחדשת", "מקפידה לחדש כל כמה שעות", "לא משתמשת בקרם הגנה"], selection: $quiz.sunHabit)

        case .lifestyle:
            QuizTitle("קצת על השגרה שלך", "דברים קטנים שמשפיעים על העור.")
            SubTitle("שתיית מים")
            SingleChoice(options: ["שוכחת לשתות", "משתדלת, לא תמיד מצליחה", "שותה הרבה כל היום"], selection: $quiz.water)
            SubTitle("שינה בלילה")
            SingleChoice(options: ["פחות מ־6 שעות", "6–7 שעות", "8 שעות ומעלה"], selection: $quiz.sleep, columns: 3)
            SubTitle("איפור")
            SingleChoice(options: ["כמעט אף פעם", "לפעמים", "כל יום"], selection: $quiz.makeup, columns: 3)

        case .routineStyle:
            QuizTitle("איזו שגרה מתאימה לך?", nil)
            OptionCard(title: "מינימליסטית", subtitle: "ניקוי, טיפול אחד, קרם והגנה", icon: "3.circle", isSelected: quiz.routineStyle == "מינימליסטית") { quiz.routineStyle = "מינימליסטית" }
            OptionCard(title: "שגרה מאוזנת", subtitle: "4–5 שלבים, בוקר וערב", icon: "5.circle", isSelected: quiz.routineStyle == "שגרה מאוזנת") { quiz.routineStyle = "שגרה מאוזנת" }
            OptionCard(title: "טקס מלא", subtitle: "7 שלבים ויותר, בסגנון קוריאני", icon: "7.circle", isSelected: quiz.routineStyle == "טקס מלא") { quiz.routineStyle = "טקס מלא" }
            SubTitle("תקציב לשלב (4–8 שבועות)")
            Slider(value: $quiz.budget, in: 150...700, step: 10).tint(Theme.iris)
            HStack {
                Text("₪150").captionStyle()
                Spacer()
                Text("עד \(shekels(Int(quiz.budget)))").font(.system(size: 15, weight: .semibold)).monospacedDigit()
                Spacer()
                Text("₪700").captionStyle()
            }
            Toggle("רק מוצרים בלי בישום", isOn: $quiz.fragranceFree).tint(Theme.sageDeep)

        }
    }
}

// MARK: - Building blocks

struct QuizProgress: View {
    let current: Int
    let total: Int
    var onJump: ((Int) -> Void)? = nil

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<total, id: \.self) { i in
                Capsule()
                    .fill(i <= current ? AnyShapeStyle(Theme.auroraText) : AnyShapeStyle(Theme.track))
                    .frame(height: 3)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                    .onTapGesture { onJump?(i) }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("שאלה \(current + 1) מתוך \(total)")
    }
}

struct QuizTitle: View {
    let title: String
    let subtitle: String?

    init(_ title: String, _ subtitle: String?) {
        self.title = title
        self.subtitle = subtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(Theme.display(30)).fixedSize(horizontal: false, vertical: true)
            if let subtitle { Text(subtitle).font(.system(size: 16)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true) }
        }
        .padding(.bottom, 4)
    }
}

struct SubTitle: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text).font(.system(size: 15, weight: .semibold)).padding(.top, 8)
    }
}

struct InfoNote: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 13, weight: .semibold))
            Text(text).font(.system(size: 12.5))
        }
        .foregroundStyle(Theme.sageText)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))
    }
}

struct OptionCard: View {
    let title: String
    var subtitle: String? = nil
    var icon: String? = nil
    var badge: String? = nil
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .light))
                        .frame(width: 36, height: 36)
                        .foregroundStyle(isSelected ? Theme.iris : Theme.ink)
                        .background(Circle().fill(.white))
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.system(size: 15, weight: isSelected ? .semibold : .regular))
                    if let subtitle { Text(subtitle).captionStyle() }
                }
                Spacer(minLength: 4)
                if let badge { Chip(title: badge, kind: .ai, systemImage: "sparkles") }
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isSelected ? Theme.iris : Theme.chipBorder)
                    .contentTransition(.symbolEffect(.replace))
            }
            .foregroundStyle(Theme.ink)
            .multilineTextAlignment(.leading)
            .dewyCard(padding: 12, highlighted: isSelected)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct SingleChoice: View {
    let options: [String]
    @Binding var selection: String
    var columns = 1

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
            ForEach(options, id: \.self) { option in
                if columns == 1 {
                    OptionCard(title: option, isSelected: selection == option) { selection = option }
                } else {
                    Button { selection = option } label: {
                        Text(option)
                            .font(.system(size: 14, weight: selection == option ? .semibold : .regular))
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)
                            .frame(maxWidth: .infinity, minHeight: 22)
                            .padding(.vertical, 12)
                            .padding(.horizontal, 6)
                            .foregroundStyle(selection == option ? .white : Theme.ink)
                            .background(RoundedRectangle(cornerRadius: 12).fill(selection == option ? Theme.iris : Theme.card))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: Theme.hairline))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct MultiChips: View {
    let options: [String]
    @Binding var selection: Set<String>

    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(options, id: \.self) { option in
                ToggleChip(title: option, isOn: Binding(
                    get: { selection.contains(option) },
                    set: { on in
                        // "None" style answers clear the others, and vice versa.
                        let exclusive: Set<String> = ["אין", "אף אחד", "שום דבר קבוע", "לא ידוע לי"]
                        if on {
                            if exclusive.contains(option) { selection = [option] }
                            else { selection.subtract(exclusive); selection.insert(option) }
                        } else {
                            selection.remove(option)
                        }
                    }))
            }
        }
    }
}

struct IconGrid: View {
    let options: [(String, String)]
    @Binding var selection: String
    var aiPick: String? = nil

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
            ForEach(options.indices, id: \.self) { i in
                let option = options[i]
                let on = selection == option.0
                Button { selection = option.0 } label: {
                    VStack(spacing: 8) {
                        Image(systemName: option.1).font(.system(size: 26, weight: .light))
                        Text(option.0).font(.system(size: 14, weight: on ? .semibold : .regular))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .foregroundStyle(on ? .white : Theme.ink)
                    .background(RoundedRectangle(cornerRadius: 14).fill(on ? Theme.iris : Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: Theme.hairline))
                    .overlay(alignment: .topTrailing) {
                        if option.0 == aiPick {
                            Text("AI").font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .foregroundStyle(Theme.sageText)
                                .background(Capsule().fill(Theme.sage))
                                .padding(6)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Confirms what the AI saw: high-confidence findings are prefilled, mid-confidence ones are asked.
struct AIConfirmList: View {
    @Bindable var quiz: QuizAnswers

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(quiz.aiFindings.filter(\.isPrefilled)) { f in
                if let c = Taxonomy.concern(f.concernID) {
                    let on = (quiz.severity[f.concernID] ?? 0) > 0
                    HStack(spacing: 10) {
                        Image(systemName: "sparkles").foregroundStyle(Theme.sageDeep)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(c.title).font(.system(size: 14, weight: .semibold))
                            Text("\(f.region) · \(SeverityLevel.titles[f.severity]) · ביטחון \(Int(f.confidence * 100))%").captionStyle()
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { on },
                            set: { quiz.severity[f.concernID] = $0 ? f.severity : 0 }))
                            .labelsHidden()
                            .tint(Theme.sageDeep)
                    }
                    .dewyCard(padding: 10)
                }
            }

            let questions = quiz.aiFindings.filter(\.isQuestion)
            if !questions.isEmpty {
                SubTitle("כאן נשמח לעזרה שלך")
                ForEach(questions) { f in
                    if let c = Taxonomy.concern(f.concernID) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("ייתכן שאנחנו רואים \(c.title) ב\(f.region). זה נכון?")
                                .font(.system(size: 14))
                            HStack(spacing: 6) {
                                ForEach(AIAnswer.allCases, id: \.self) { answer in
                                    Button {
                                        quiz.aiAnswers[f.concernID] = answer
                                        quiz.severity[f.concernID] = answer == .yes ? f.severity : 0
                                    } label: {
                                        Chip(title: answer.rawValue, kind: quiz.aiAnswers[f.concernID] == answer ? .selected : .plain)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .dewyCard(padding: 12)
                    }
                }
            }
            Text("הסריקה מזהה רק מה שרואים במצלמה. בשאלות הבאות נשאל על מה שלא רואים.")
                .font(.system(size: 11)).foregroundStyle(Theme.muted)
        }
    }
}

/// Branching follow-up questions for the main concern (like the Promise flow, but deeper).
struct FollowUpView: View {
    @Bindable var quiz: QuizAnswers

    var body: some View {
        switch quiz.mainConcernGroup {
        case .acne:
            QuizTitle("ספרי לנו על הפצעונים", "סוג הפצעון קובע איזה חומר פעיל יעבוד.")
            ConcernPicker(quiz: quiz, group: .acne)
            SubTitle("באיזו תדירות?")
            SingleChoice(options: ["כל הזמן", "כמה פעמים בחודש", "לפני המחזור", "לעיתים רחוקות"], selection: $quiz.acneFrequency, columns: 2)
            SubTitle("מה מחמיר?")
            MultiChips(options: ["לחץ", "מחזור", "איפור", "ספורט וזיעה", "מסכה", "חלב או סוכר", "לא יודעת"], selection: $quiz.acneTrigger)
        case .pigment:
            QuizTitle("ספרי לנו על הכתמים", "הסיבה לכתמים משנה את הטיפול.")
            SubTitle("מה לדעתך גרם להם?")
            SingleChoice(options: ["שמש", "סימנים מפצעונים", "הורמונלי (הריון, גלולות)", "גיל", "לא יודעת"], selection: $quiz.pigmentCause, columns: 2)
            ConcernPicker(quiz: quiz, group: .pigment)
        case .aging:
            QuizTitle("איפה את רואה את השינוי?", nil)
            MultiChips(options: ["סביב העיניים", "מצח", "בין הגבות", "סביב הפה", "קו הלסת", "צוואר"], selection: $quiz.agingArea)
            ConcernPicker(quiz: quiz, group: .aging)
        case .redness:
            QuizTitle("ספרי לנו על האדמומיות", nil)
            ConcernPicker(quiz: quiz, group: .redness)
            SubTitle("מה מעורר אותה?")
            MultiChips(options: ["חום ושמש", "אוכל חריף", "אלכוהול", "ספורט", "מוצרים חדשים", "לחץ", "קור ורוח"], selection: $quiz.rednessTriggers)
        case .hydration:
            QuizTitle("ספרי לנו על הלחות בעור", nil)
            ConcernPicker(quiz: quiz, group: .hydration)
            SubTitle("מתי זה הכי מורגש?")
            SingleChoice(options: ["כל השנה", "בחורף", "בקיץ ובמזגן", "אחרי ניקוי"], selection: $quiz.dryWhen, columns: 2)
        case .texture:
            QuizTitle("נקבוביות ומרקם", nil)
            ConcernPicker(quiz: quiz, group: .texture)
        case .eyes:
            QuizTitle("אזור העיניים", nil)
            ConcernPicker(quiz: quiz, group: .eyes)
        }
        if Taxonomy.inGroup(quiz.mainConcernGroup).contains(where: { $0.referToDoctor && (quiz.severity[$0.id] ?? 0) > 0 }) {
            InfoNote(title: "כדאי להראות לרופא/ת עור", text: "פצעונים עמוקים או צלקות שקועות מגיבים טוב יותר לטיפול רפואי. נבנה לך בינתיים שגרה עדינה שלא תזיק.")
        }
    }
}

/// Pick concerns in a group, each with its own severity.
struct ConcernPicker: View {
    @Bindable var quiz: QuizAnswers
    let group: ConcernGroup

    var body: some View {
        VStack(spacing: 8) {
            ForEach(Taxonomy.inGroup(group)) { c in
                SeverityRow(concern: c, value: Binding(
                    get: { quiz.severity[c.id] ?? 0 },
                    set: { quiz.severity[c.id] = $0 }),
                    fromAI: quiz.aiFindings.contains { $0.concernID == c.id && $0.isPrefilled })
            }
        }
    }
}

struct SeverityRow: View {
    let concern: Concern
    @Binding var value: Int
    var fromAI = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(concern.title).font(.system(size: 14, weight: .semibold))
                    Text(concern.hint).captionStyle()
                }
                Spacer()
                if fromAI { Chip(title: "AI", kind: .ai, systemImage: "sparkles") }
            }
            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { level in
                    Button { value = level } label: {
                        VStack(spacing: 4) {
                            SeverityDots(level: level, active: value == level)
                            Text(SeverityLevel.titles[level]).font(.system(size: 11))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .foregroundStyle(value == level ? .white : Theme.ink)
                        .background(RoundedRectangle(cornerRadius: 9).fill(value == level ? Theme.iris : Theme.card))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .dewyCard(padding: 10, highlighted: value > 0)
    }
}

/// Small visual scale (0 to 3 dots), a stand-in for the illustrated severity pictures.
struct SeverityDots: View {
    let level: Int
    let active: Bool

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(i < level ? (active ? Color.white : Theme.ink) : (active ? Color.white.opacity(0.3) : Theme.chipBorder))
                    .frame(width: 5, height: 5)
            }
        }
    }
}

/// All groups, so the user can add what the camera cannot see.
struct SeverityGrid: View {
    @Bindable var quiz: QuizAnswers
    @State private var expanded: Set<ConcernGroup> = []

    var body: some View {
        VStack(spacing: 8) {
            ForEach(ConcernGroup.allCases.filter { $0 != quiz.mainConcernGroup }) { group in
                let count = Taxonomy.inGroup(group).filter { (quiz.severity[$0.id] ?? 0) > 0 }.count
                VStack(alignment: .leading, spacing: 8) {
                    Button {
                        withAnimation(.snappy) {
                            if expanded.contains(group) { expanded.remove(group) } else { expanded.insert(group) }
                        }
                    } label: {
                        HStack {
                            Image(systemName: group.icon).frame(width: 24)
                            Text(group.rawValue).font(.system(size: 15, weight: .medium))
                            Spacer()
                            if count > 0 { Chip(title: "\(count) נבחרו", kind: .selected) }
                            Image(systemName: expanded.contains(group) ? "chevron.up" : "chevron.down").font(.caption)
                        }
                        .foregroundStyle(Theme.ink)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(.white))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: Theme.hairline))
                    }
                    .buttonStyle(.plain)
                    if expanded.contains(group) {
                        ConcernPicker(quiz: quiz, group: group)
                    }
                }
            }
        }
        .onAppear {
            // Open the groups the AI already filled in.
            expanded = Set(ConcernGroup.allCases.filter { g in
                g != quiz.mainConcernGroup && Taxonomy.inGroup(g).contains { (quiz.severity[$0.id] ?? 0) > 0 }
            })
        }
    }
}

/// Asks for location permission (the system prompt) and works out the city, weather and air quality by itself.
/// Nothing is asked by hand: without permission we fall back to typical Israeli values.
struct LocalClimateView: View {
    @Bindable var quiz: QuizAnswers
    @State private var service = LocationService()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            switch service.state {
            case .locating, .loading:
                HStack(spacing: 10) {
                    ProgressView().tint(Theme.iris)
                    Text(service.state == .locating ? "מאתרים את האזור שלך..." : "בודקים מזג אוויר וזיהום אוויר...")
                        .font(.system(size: 14))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .dewyCard(padding: 14)
            case .denied:
                InfoNote(title: "בלי גישה למיקום", text: "נשתמש בממוצע לישראל: שמש חזקה רוב השנה ולחות בינונית. אפשר לאשר מיקום בהגדרות בכל רגע.")
            case .failed(let text):
                InfoNote(title: "לא הצלחנו לבדוק את מזג האוויר", text: text)
                Button("לנסות שוב") { load() }.buttonStyle(.dewySecondary)
            case .idle, .done:
                EmptyView()
            }

            if quiz.localEnvironment == nil && service.state == .idle {
                Button { load() } label: { Label("אישור גישה למיקום", systemImage: "location.fill") }
                    .buttonStyle(.dewyPrimary)
            }

            ClimateCard(climate: quiz.cityClimate, place: quiz.localEnvironment?.city ?? "ממוצע לישראל")

            Label("המיקום משמש רק לנתוני מזג אוויר. נשלח מיקום מעוגל לקילומטר, והוא לא נשמר.", systemImage: "lock")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.muted)
        }
        .task { if quiz.localEnvironment == nil { load() } }
    }

    private func load() {
        Task {
            if let env = await service.fetch() {
                withAnimation(.snappy) {
                    quiz.localEnvironment = env
                    quiz.city = env.city
                }
            }
        }
    }
}

struct ClimateCard: View {
    let climate: Climate
    var place: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(place, systemImage: climate.isLive ? "location.fill" : "map")
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                if climate.isLive { Chip(title: "נתונים של היום", kind: .ai, systemImage: "dot.radiowaves.left.and.right") }
            }
            HStack(spacing: 0) {
                if let t = climate.temperature {
                    metric("thermometer.medium", "\(t)°", "טמפרטורה")
                    Divider().frame(height: 36)
                }
                metric("sun.max", "\(climate.uv)", "UV מקסימלי")
                Divider().frame(height: 36)
                metric("humidity", "\(climate.humidity)%", "לחות")
                Divider().frame(height: 36)
                metric("aqi.medium", climate.pollution.title, climate.aqi.map { "זיהום · AQI \($0)" } ?? "זיהום אוויר")
            }
            Label(climate.note, systemImage: "sparkles")
                .font(.system(size: 12))
                .foregroundStyle(Theme.sageText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .dewyCard(padding: 12)
    }

    private func metric(_ icon: String, _ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Image(systemName: icon).foregroundStyle(Theme.muted)
            Text(value).font(.system(size: 18, weight: .light)).monospacedDigit()
            Text(label).font(.system(size: 10.5)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Rank areas by urgency: tap in order, a number appears on each card. Each area becomes a stage.
struct RankingPicker: View {
    @Bindable var quiz: QuizAnswers

    var body: some View {
        VStack(spacing: 8) {
            ForEach(ConcernGroup.allCases) { group in
                let rank = quiz.ranking.firstIndex(of: group)
                let full = rank == nil && quiz.ranking.count >= QuizAnswers.maxRanked
                let seen = quiz.aiFindings.contains { f in f.isPrefilled && Taxonomy.concern(f.concernID)?.group == group }
                Button { withAnimation(.snappy) { quiz.toggleRank(group) } } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(rank != nil ? AnyShapeStyle(Theme.iris) : AnyShapeStyle(Color.white)).frame(width: 34, height: 34)
                            if let rank {
                                Text("\(rank + 1)").font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                            } else {
                                Image(systemName: group.icon).font(.system(size: 15, weight: .light))
                            }
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(group.rawValue).font(.system(size: 15, weight: rank != nil ? .semibold : .regular))
                            if let rank {
                                Text("שלב \(rank + 1) · \(Program.name(group))").captionStyle()
                            }
                        }
                        Spacer(minLength: 4)
                        if seen { Chip(title: "זוהה בסריקה", kind: .ai, systemImage: "sparkles") }
                    }
                    .foregroundStyle(Theme.ink)
                    .dewyCard(padding: 12, highlighted: rank != nil)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(full)
                .opacity(full ? 0.5 : 1)
                .accessibilityAddTraits(rank != nil ? .isSelected : [])
            }
            if !quiz.ranking.isEmpty {
                Button("לנקות את הבחירה") { withAnimation(.snappy) { quiz.ranking = [] } }
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

// MARK: - Summary

struct QuizSummaryView: View {
    @Environment(AppModel.self) private var model
    @Binding var path: [ScanStep]

    var body: some View {
        let quiz = model.quiz
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    FacePhoto(index: 1, photoName: "face_scan")
                        .frame(width: 72, height: 72)
                        .clipShape(Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text("פרופיל העור שלך").captionStyle()
                        Text("עור \(quiz.skinType)").font(Theme.display(26))
                    }
                }

                Text(quiz.profileLine)
                    .font(.subheadline)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Theme.stone))

                SubTitle("סדר העדיפות שלך")
                ForEach(Array(quiz.ranking.enumerated()), id: \.element) { i, group in
                    let id = quiz.goal(for: group)
                    Button {
                        model.quizIndex = QuizStep.ranking.rawValue
                        path.removeLast()
                    } label: {
                        HStack {
                            Text("\(i + 1)").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                                .frame(width: 24, height: 24).background(Circle().fill(Theme.ink))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(group.rawValue).font(.system(size: 14, weight: .semibold))
                                Text(Taxonomy.concern(id)?.title ?? "").captionStyle()
                            }
                            Spacer()
                            SeverityDots(level: quiz.severity[id] ?? 1, active: false)
                            Text(SeverityLevel.titles[quiz.severity[id] ?? 1]).captionStyle()
                        }
                        .foregroundStyle(Theme.ink)
                    }
                    .buttonStyle(.plain)
                }

                if let analysis = quiz.photoAnalysis {
                    SubTitle("מה ראינו בתמונה")
                    PhotoFindingsSummary(analysis: analysis)
                }

                SubTitle("מה עוד לקחנו בחשבון")
                FlowLayout(spacing: 6) {
                    Chip(title: quiz.ageBand)
                    Chip(title: quiz.localEnvironment?.city ?? "ישראל", systemImage: "location")
                    Chip(title: "UV \(quiz.cityClimate.uv)", systemImage: "sun.max")
                    Chip(title: "זיהום \(quiz.cityClimate.pollution.title)", systemImage: "aqi.medium")
                    Chip(title: quiz.routineStyle)
                    Chip(title: "עד \(shekels(Int(quiz.budget)))")
                    if quiz.fragranceFree { Chip(title: "בלי בישום") }
                    ForEach(Array(quiz.reactedTo.filter { $0 != "לא ידוע לי" }).sorted(), id: \.self) { Chip(title: "בלי \($0)") }
                }

                let flags = quiz.safetyFlags
                if !flags.isEmpty {
                    SubTitle("כללי בטיחות שהפעלנו")
                    ForEach(flags.indices, id: \.self) { i in
                        Label(flags[i].text, systemImage: flags[i].icon)
                            .font(.system(size: 13))
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.sage))
                            .foregroundStyle(Theme.sageText)
                    }
                }

                Text("זו הכוונה קוסמטית בלבד ולא אבחנה רפואית. אפשר לשנות כל תשובה בכל רגע מהפרופיל.")
                    .font(.system(size: 11)).foregroundStyle(Theme.muted)

                Button("לבניית השגרה שלי") { path.append(.offer) }
                    .buttonStyle(.dewyPrimary)
                Button("לתקן תשובות") {
                    model.quizIndex = 0
                    path.removeLast()
                }
                    .buttonStyle(.dewySecondary)
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationTitle("סיכום")
        .navigationBarTitleDisplayMode(.inline)
    }
}
