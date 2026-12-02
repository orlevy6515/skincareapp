import SwiftUI
import PhotosUI

enum ScanStep: Hashable {
    case consent, capture, analysis, quiz, summary, offer
}

/// Free AI scan: consent → selfie → annotated result → prefilled questionnaire → routine offer.
struct ScanFlowView: View {
    @State private var path: [ScanStep] = []

    var body: some View {
        NavigationStack(path: $path) {
            ScanIntroView(path: $path)
                .navigationDestination(for: ScanStep.self) { step in
                    switch step {
                    case .consent: ConsentView(path: $path)
                    case .capture: CaptureView(path: $path)
                    case .analysis: AnalysisView(path: $path)
                    case .quiz: QuizStepView(path: $path)
                    case .summary: QuizSummaryView(path: $path)
                    case .offer: RoutineOfferView(onDone: { path = [] })
                    }
                }
        }
    }
}

struct ScanIntroView: View {
    @Environment(AppModel.self) private var model
    @Binding var path: [ScanStep]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ZStack(alignment: .bottomLeading) {
                    AuroraBackground()
                    VStack(alignment: .leading, spacing: 10) {
                        GlassTile(corner: 22) {
                            Image(systemName: "viewfinder")
                                .font(.dewy(30, .light))
                                .foregroundStyle(.white)
                                .frame(width: 72, height: 72)
                        }
                        Spacer()
                        Text("סריקת עור חכמה").font(Theme.display(34)).foregroundStyle(.white)
                        Text("30 שניות · חינם · התמונה נשארת בטלפון").font(.dewy(15)).foregroundStyle(.white.opacity(0.9))
                    }
                    .padding(22)
                }
                .frame(height: 320)
                .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                .padding(.top, 8)
                .riseIn()

                VStack(alignment: .leading, spacing: 10) {
                    bullet("sparkles", "ניתוח לפי אזורי הפנים: ברק, אדמומיות, פצעונים, כתמים, מרקם ועיגולים")
                    bullet("list.bullet.clipboard", "שאלון קצר שכבר ממולא לפי הסריקה. את רק מאשרת או מתקנת")
                    bullet("drop", "מקבלים שגרה בשלבים, עם הסבר לכל מוצר")
                }

                Button(model.hasScanned ? "סריקה חדשה" : "להתחיל") {
                    path.append(model.hasConsented ? .capture : .consent)
                    // Weather and air quality are worked out from the location, never asked.
                    if model.quiz.localEnvironment == nil {
                        Task { await model.refreshEnvironment() }
                    }
                }
                .buttonStyle(.dewyPrimary)
                .padding(.top, 8)

                if model.hasScanned {
                    Button("לתוצאה האחרונה") { path.append(.analysis) }
                        .buttonStyle(.dewySecondary)
                }
            }
            .padding(.horizontal, 16)
        }
        .background(Theme.porcelain)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func bullet(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: icon)
                .font(.dewy(15))
                .foregroundStyle(Theme.iris)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Theme.sage))
            Text(text).font(.dewy(15))
            Spacer(minLength: 0)
        }
        .dewyCard(padding: 12)
    }
}

// MARK: - Consent (blocking)

struct ConsentView: View {
    @Environment(AppModel.self) private var model
    @Binding var path: [ScanStep]
    @State private var notMedical = false
    @State private var photos = false
    @State private var age = false

    private var allChecked: Bool { notMedical && photos && age }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("לפני שמתחילים").font(.dewy(17, .semibold))
                Text("הניתוח נעשה על ידי בינה מלאכותית ונועד להמלצות טיפוח קוסמטיות בלבד. הוא אינו אבחנה רפואית ואינו מחליף רופא עור. ניתוח AI עלול להיות לא מדויק. אם את בהריון או מניקה, יש לך מצב עור מאובחן, או תגובה חזקה שנמשכת יותר משבוע, פני לרופא/ה או לרוקח/ת.")
                    .font(.dewy(13))
                    .foregroundStyle(Color(hex: 0x5A5550))
                    .dewyCard()

                CheckRow(isOn: $notMedical, text: "קראתי והבנתי שהניתוח אינו ייעוץ רפואי, ושהחברה אינה נושאת באחריות לתוצאות רפואיות של השימוש בהמלצות.")
                CheckRow(isOn: $photos, text: "אני מסכים/ה לעיבוד ושמירת תמונות הפנים שלי כמתואר במדיניות הפרטיות.")
                CheckRow(isOn: $age, text: "אני מעל גיל 18, או בגיל 13–17 והורה שלי יאשר את הסריקה.")

                HStack(spacing: 16) {
                    Link("תנאי שימוש", destination: URL(string: "https://example.com/terms")!)
                    Link("מדיניות פרטיות", destination: URL(string: "https://example.com/privacy")!)
                }
                .font(.dewy(13))

                Button("צילום סלפי") {
                    model.hasConsented = true
                    path.append(.capture)
                }
                .buttonStyle(.dewyPrimary)
                .disabled(!allChecked)
                .padding(.top, 6)

                if !allChecked {
                    Text("הכפתור נפתח אחרי סימון כל התיבות").captionStyle().frame(maxWidth: .infinity)
                }
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationTitle("סריקת עור")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct CheckRow: View {
    @Binding var isOn: Bool
    let text: String

    var body: some View {
        Button { isOn.toggle() } label: {
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 7)
                    .fill(isOn ? Theme.iris : .white)
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(isOn ? Theme.ink : Theme.chipBorder, lineWidth: 1.5))
                    .overlay {
                        if isOn { Image(systemName: "checkmark").font(.dewy(12, .bold)).foregroundStyle(.white) }
                    }
                    .frame(width: 22, height: 22)
                Text(text).font(.dewy(13)).multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .foregroundStyle(Theme.ink)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

// MARK: - Capture

/// Real front camera with live checks. Without a camera (the Simulator) a photo can come from the gallery.
struct CaptureView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Binding var path: [ScanStep]
    /// Set for the scan between stages: hands the result back (nil for the demo result) and closes,
    /// instead of moving on to the first-scan questionnaire.
    var onAnalysis: ((FaceAnalysis?) -> Void)? = nil
    @State private var camera = CameraModel()
    @State private var analyzing = false
    @State private var errorText: String?
    @State private var pickerItem: PhotosPickerItem?

    private var ready: Bool { camera.status == .ready }

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 28).fill(Color(hex: 0x2A2624))
                switch camera.status {
                case .noCamera, .denied:
                    noCameraPanel
                default:
                    CameraPreview(session: camera.session)
                        .clipShape(RoundedRectangle(cornerRadius: 28))
                        .environment(\.layoutDirection, .leftToRight)
                    // Green when the face is placed well; the shutter works either way.
                    Ellipse()
                        .stroke(ready ? Color(hex: 0x34C759) : .white.opacity(0.9),
                                style: StrokeStyle(lineWidth: ready ? 4 : 2, dash: ready ? [] : [6, 5]))
                        .shadow(color: ready ? Color(hex: 0x34C759).opacity(0.6) : .clear, radius: 8)
                        .padding(.horizontal, 56)
                        .padding(.vertical, 48)
                        .animation(.easeOut(duration: 0.2), value: ready)
                    VStack {
                        Label(camera.status.message, systemImage: ready ? "checkmark.circle.fill" : "viewfinder")
                            .font(.dewy(13, .semibold))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(Capsule().fill(.ultraThinMaterial))
                            .padding(.top, 14)
                        Spacer()
                    }
                }
                if analyzing {
                    RoundedRectangle(cornerRadius: 28).fill(.black.opacity(0.45))
                    VStack(spacing: 10) {
                        ProgressView().tint(.white)
                        Text("מנתחים את העור...").font(.dewy(14, .semibold)).foregroundStyle(.white)
                    }
                }
            }
            .frame(maxHeight: 430)

            HStack(spacing: 0) {
                tip("eyeglasses", "בלי משקפיים")
                tip("comb", "שיער אחורה")
                tip("sun.max", "מול אור יום")
                tip("face.smiling", "בלי איפור")
            }

            if let errorText {
                Text(errorText)
                    .font(.dewy(13))
                    .foregroundStyle(Theme.rose)
                    .multilineTextAlignment(.center)
            } else {
                Label("התמונה מנותחת בטלפון ולא נשלחת לשום מקום", systemImage: "lock")
                    .captionStyle()
            }

            Spacer(minLength: 0)
            if camera.status != .noCamera && camera.status != .denied {
                Button("צילום") { shoot() }
                    .buttonStyle(.dewyPrimary)
                    .disabled(camera.status == .starting || analyzing)
                    .sensoryFeedback(.selection, trigger: ready) { _, isReady in isReady }
                if !ready && camera.status != .starting {
                    Text("אפשר לצלם כבר עכשיו. כשהמסגרת ירוקה, הניתוח מדויק יותר.")
                        .font(.dewy(12)).foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center)
                }
            }
            if camera.status == .noCamera {
                Button("להמשיך עם תוצאת הדגמה") { useDemo() }
                    .buttonStyle(.dewyPrimary)
                    .disabled(analyzing)
            }
            PhotosPicker(selection: $pickerItem, matching: .images) {
                Label("בחירת תמונה מהגלריה", systemImage: "photo")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.dewySecondary)
            .disabled(analyzing)
        }
        .padding(16)
        .background(Theme.porcelain)
        .navigationTitle("צילום סלפי")
        .navigationBarTitleDisplayMode(.inline)
        .task { await camera.start() }
        .onDisappear { camera.stop() }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    await analyze(image)
                } else {
                    errorText = "לא הצלחנו לפתוח את התמונה."
                }
                pickerItem = nil
            }
        }
    }

    private var noCameraPanel: some View {
        VStack(spacing: 12) {
            Image(systemName: camera.status == .denied ? "video.slash" : "camera")
                .font(.dewy(40, .ultraLight))
            Text(camera.status == .denied
                 ? "כדי לצלם צריך לאשר גישה למצלמה בהגדרות."
                 : "אין כאן מצלמה (למשל בסימולטור). אפשר לבחור תמונת פנים מהגלריה, או להמשיך עם תוצאת הדגמה.")
                .font(.dewy(14))
                .multilineTextAlignment(.center)
            if camera.status == .denied {
                Button("לפתיחת ההגדרות") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                .buttonStyle(.dewySecondary)
            }
        }
        .foregroundStyle(.white)
        .padding(24)
    }

    private func tip(_ icon: String, _ text: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.dewy(20, .light))
                .frame(width: 44, height: 44)
                .background(Circle().fill(Theme.stone))
            Text(text).font(.dewy(11)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
    }

    private func shoot() {
        Task {
            analyzing = true
            guard let image = await camera.capture() else {
                analyzing = false
                errorText = "הצילום נכשל. נסי שוב."
                return
            }
            await analyze(image)
        }
    }

    private func analyze(_ image: UIImage) async {
        analyzing = true
        errorText = nil
        do {
            let analysis = try await FaceAnalyzer.analyze(image)
            if let onAnalysis {
                analyzing = false
                onAnalysis(analysis)
                dismiss()
                return
            }
            model.quiz.apply(analysis)
            model.recordFirstScan(analysis)
            if analysis.suggestedSkinType != "רגיל" { model.quiz.skinType = analysis.suggestedSkinType }
            model.hasScanned = true
            analyzing = false
            path.append(.analysis)
        } catch let failure as FaceAnalyzer.Failure {
            analyzing = false
            errorText = failure.errorDescription
        } catch {
            analyzing = false
            errorText = FaceAnalyzer.Failure.analysisFailed.errorDescription
        }
    }

    private func useDemo() {
        if let onAnalysis {
            onAnalysis(nil)
            dismiss()
            return
        }
        model.quiz.photoAnalysis = nil
        model.hasScanned = true
        path.append(.analysis)
    }
}

// MARK: - Annotated analysis result

struct AnalysisView: View {
    @Environment(AppModel.self) private var model
    @Binding var path: [ScanStep]
    @State private var selected: Finding?

    var body: some View {
        let analysis = model.quiz.photoAnalysis
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                GeometryReader { geo in
                    ZStack {
                        if let analysis {
                            Image(uiImage: analysis.image).resizable().scaledToFill()
                        } else {
                            FacePhoto(index: 0, photoName: "face_scan")
                        }
                        ForEach(analysis?.markers ?? Mock.findings) { f in
                            let x = geo.size.width * f.x
                            let y = geo.size.height * f.y
                            Circle()
                                .stroke(f.color, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                                .frame(width: 44, height: 44)
                                .background(Circle().fill(f.color).frame(width: 6, height: 6))
                                .contentShape(Circle())
                                .onTapGesture { selected = f }
                                .position(x: x, y: y)
                            Text(f.title)
                                .font(.dewy(11))
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Capsule().fill(.white.opacity(0.92)))
                                .overlay(Capsule().stroke(f.color, lineWidth: Theme.hairline))
                                .fixedSize()
                                .onTapGesture { selected = f }
                                .position(x: min(max(x, 56), geo.size.width - 56), y: min(y + 36, geo.size.height - 14))
                        }
                    }
                }
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                .environment(\.layoutDirection, .leftToRight)

                if let selected {
                    Text("\(selected.title): ביטחון \(Int(selected.confidence * 100))%. " + (selected.confidence >= 0.7 ? "סומן מראש בשאלון." : "נשאל אותך בשאלון אם זה נכון."))
                        .font(.dewy(13))
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.sage))
                }

                HStack(spacing: 12) {
                    Text("\(analysis?.skinScore ?? model.scans.last?.skinScore ?? 77)").font(.dewy(44, .ultraLight))
                    VStack(alignment: .leading) {
                        Text("ציון עור").font(.dewy(15, .semibold))
                        Text(analysis.map { "נראה כמו עור \($0.suggestedSkinType)" } ?? "תוצאת הדגמה: עור מעורב, רגישות קלה").captionStyle()
                    }
                }

                if let analysis {
                    PhotoFindingsSummary(analysis: analysis)
                    if analysis.markers.isEmpty {
                        InfoNote(title: "לא ראינו משהו בולט", text: "זה סימן טוב. בשאלון נשאל על מה שמצלמה לא רואה.")
                    }
                } else {
                    meter("לחות", 62, Color(hex: 0x8EA596))
                    meter("שומניות", 71, Theme.ink)
                    meter("אדמומיות", 38, Theme.rose)
                }

                Text("הניתוח נועד להכוונה קוסמטית בלבד ואינו אבחנה רפואית.")
                    .font(.dewy(11)).foregroundStyle(Theme.muted)

                Button("המשך לשאלון") {
                    model.quizIndex = 0
                    path.append(.quiz)
                }
                .buttonStyle(.dewyPrimary)
                if analysis != nil {
                    Button("צילום חוזר") { path.removeLast() }
                        .buttonStyle(.dewySecondary)
                }
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationTitle("ניתוח העור")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func meter(_ title: String, _ value: Int, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Text(title).font(.dewy(12)).frame(width: 62, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.track)
                    Capsule().fill(color).frame(width: geo.size.width * CGFloat(value) / 100)
                }
            }
            .frame(height: 8)
            Text("\(value)").font(.dewy(12, .medium)).monospacedDigit().frame(width: 28)
        }
    }
}

/// "What we saw in the photo": one bar per indicator, plus photo-quality notes.
struct PhotoFindingsSummary: View {
    let analysis: FaceAnalysis

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(analysis.metrics) { m in
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(m.title).font(.dewy(12, .semibold))
                        Text(m.region).font(.dewy(10.5)).foregroundStyle(Theme.muted)
                    }
                    .frame(width: 96, alignment: .leading)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.track)
                            Capsule().fill(m.value >= 0.55 ? Theme.rose : m.value >= 0.35 ? Theme.ink : Color(hex: 0x8EA596))
                                .frame(width: max(6, geo.size.width * CGFloat(m.value)))
                        }
                    }
                    .frame(height: 8)
                    Text(label(m.value)).font(.dewy(11)).foregroundStyle(Theme.muted).frame(width: 44, alignment: .trailing)
                }
            }
            Text("איכות התמונה: \(Int(analysis.quality * 100))%").captionStyle()
            ForEach(analysis.qualityNotes, id: \.self) { note in
                Label(note, systemImage: "exclamationmark.circle").font(.dewy(11.5)).foregroundStyle(Theme.muted)
            }
        }
        .dewyCard(padding: 12)
    }

    private func label(_ v: Double) -> String {
        v >= 0.75 ? "חזק" : v >= 0.55 ? "בינוני" : v >= 0.35 ? "קל" : "תקין"
    }
}
