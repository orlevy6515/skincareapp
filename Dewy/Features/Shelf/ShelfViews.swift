import SwiftUI
import PhotosUI
import Vision

// MARK: - Add a product she owns

/// Photograph a product she already has → we recognise it → it goes into the routine now, or onto her shelf
/// to be suggested at the stage where it fits.
struct ShelfAddSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    private enum Phase { case start, reading, review, verdict }

    @State private var phase: Phase = .start
    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var item = ShelfItem(name: "", brand: "", kind: .serum, actives: [])
    @State private var matched = false
    @State private var verdict: ShelfAdvisor.Verdict?
    @State private var saved: ShelfItem?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch phase {
                    case .start: start
                    case .reading: reading
                    case .review: review
                    case .verdict: verdictView
                    }
                }
                .padding(20)
                .animation(.snappy, value: phase)
            }
            .dewyBackground()
            .navigationTitle("מוצר שכבר יש לי")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("סגירה") { dismiss() } }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { image in
                    showCamera = false
                    if let image { read(image) }
                }
                .ignoresSafeArea()
            }
            .onChange(of: pickerItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                        read(image)
                    }
                    pickerItem = nil
                }
            }
        }
    }

    // MARK: Steps

    private var start: some View {
        VStack(alignment: .leading, spacing: 16) {
            GlyphBadge(glyph: .jar, size: 72, filled: true)
                .shadow(color: Theme.accentColors[1].opacity(0.35), radius: 14, y: 8)
                .frame(maxWidth: .infinity)
            Text("יש לך מוצר שאת אוהבת?").font(Theme.display(28))
            Text("צלמי את חזית האריזה, כך שהשם יהיה קריא. נזהה את המוצר ונבדוק אם אפשר לשלב אותו בשגרה כבר עכשיו. אם עוד לא, הוא יחכה במדף שלך ונציע אותו בשלב שבו הוא יעזור.")
                .font(.dewy(15)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)

            Button { showCamera = true } label: {
                Label { Text("צילום המוצר") } icon: { GlyphView(glyph: .scan, size: 20).foregroundStyle(.white) }
            }
            .buttonStyle(.dewyPrimary)
            .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))

            PhotosPicker(selection: $pickerItem, matching: .images) {
                Label("בחירת תמונה מהגלריה", systemImage: "photo").frame(maxWidth: .infinity)
            }
            .buttonStyle(.dewySecondary)

            VStack(alignment: .leading, spacing: 8) {
                Text("הדגמה, בלי מוצר אמיתי").captionStyle()
                HStack(spacing: 8) {
                    ForEach(ShelfAdvisor.demoPacks, id: \.title) { pack in
                        Button(pack.title) { recognize(pack.lines) }
                            .font(.dewy(13, .medium))
                            .foregroundStyle(Theme.sageText)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(Capsule().fill(Theme.sage))
                    }
                }
            }
            .padding(.top, 4)
            Label("התמונה נקראת בטלפון ולא נשמרת", systemImage: "lock").captionStyle()
        }
    }

    private var reading: some View {
        VStack(spacing: 14) {
            ProgressView().controlSize(.large).tint(Theme.iris)
            Text("קוראים את האריזה...").font(Theme.headline(18))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 80)
    }

    private var review: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ProductTile(product: item.product, size: 64, corner: 14)
                VStack(alignment: .leading, spacing: 2) {
                    Text(matched ? "זיהינו את המוצר" : "זה מה שקראנו על האריזה")
                        .font(.dewy(12, .medium)).foregroundStyle(matched ? Theme.sageText : Theme.muted)
                    Text(item.title.isEmpty ? item.kind.title : item.title).font(Theme.headline(18)).lineLimit(2)
                }
            }
            Text(matched ? "הוא מופיע בקטלוג שלנו, אז אנחנו יודעים בדיוק מה יש בו." : "בדקי שהפרטים נכונים ותקני אם צריך.")
                .font(.dewy(13)).foregroundStyle(Theme.muted)

            VStack(alignment: .leading, spacing: 10) {
                field("מותג") { TextField("למשל COSRX", text: $item.brand) }
                field("שם המוצר") { TextField("שם המוצר", text: $item.name) }
                field("סוג") {
                    Picker("סוג", selection: $item.kind) {
                        ForEach(ShelfKind.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .tint(Theme.iris)
                }
            }
            .dewyCard()

            VStack(alignment: .leading, spacing: 8) {
                Text("חומרים פעילים").font(Theme.headline(17))
                Text("סמני מה כתוב על האריזה. זה מה שקובע איפה הוא נכנס.").captionStyle()
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 8)], alignment: .leading, spacing: 8) {
                    ForEach(ShelfActive.allCases) { active in
                        let on = item.actives.contains(active)
                        Button {
                            if on { item.actives.remove(active) } else { item.actives.insert(active) }
                        } label: {
                            Chip(title: active.title, kind: on ? .selected : .plain)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Button("איפה הוא נכנס?") {
                verdict = ShelfAdvisor.verdict(for: item, model: model)
                phase = .verdict
            }
            .buttonStyle(.dewyPrimary)
            .disabled(item.name.trimmingCharacters(in: .whitespaces).isEmpty)
            .padding(.top, 4)
        }
    }

    @ViewBuilder
    private var verdictView: some View {
        if let verdict {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 12) {
                    GlyphBadge(glyph: verdict.fitsNow ? .check : .jar, size: 76, filled: true)
                        .shadow(color: Theme.accentColors[1].opacity(0.35), radius: 14, y: 8)
                    Text(saved == nil ? verdict.title : (verdict.fitsNow ? "נכנס לשגרה!" : "נשמר במדף שלך"))
                        .font(Theme.display(28))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)

                HStack(spacing: 12) {
                    ProductTile(product: item.product, size: 52, corner: 12)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.title).font(.dewy(14, .semibold)).lineLimit(2)
                        Text(item.kind.title + (item.actives.isEmpty ? "" : " · " + item.actives.map(\.title).sorted().joined(separator: ", ")))
                            .captionStyle()
                    }
                }
                .dewyCard()

                GuruCard(title: verdict.fitsNow ? "איך הוא משתלב" : "למה לא עכשיו", text: verdict.detail)

                if saved == nil {
                    Button(verdict.fitsNow ? "להכניס לשגרה" : "לשמור במדף") {
                        withAnimation(.spring) { saved = model.addToShelf(item, use: verdict) }
                    }
                    .buttonStyle(.dewyPrimary)
                    if verdict.fitsNow {
                        Button("רק לשמור במדף") {
                            withAnimation(.spring) {
                                saved = model.addToShelf(item, use: .init(action: .shelve(stageID: nil), title: "נשמר במדף",
                                                                          detail: "שמרת אותו במדף. אפשר להכניס אותו לשגרה בכל רגע מהפרופיל."))
                            }
                        }
                        .buttonStyle(.dewySecondary)
                    }
                    Button("לתקן פרטים") { phase = .review }
                        .font(.dewy(14)).foregroundStyle(Theme.muted).frame(maxWidth: .infinity)
                } else {
                    Button("סיום") { dismiss() }.buttonStyle(.dewyPrimary)
                    Button("להוסיף עוד מוצר") { reset() }.buttonStyle(.dewySecondary)
                }
            }
            .sensoryFeedback(.success, trigger: saved != nil) { _, done in done }
        }
    }

    // MARK: Helpers

    private func field<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(title).font(.dewy(14)).foregroundStyle(Theme.muted).frame(width: 76, alignment: .leading)
            content().font(.dewy(15))
        }
    }

    private func read(_ image: UIImage) {
        phase = .reading
        Task {
            let lines = await PackReader.lines(in: image)
            recognize(lines)
        }
    }

    private func recognize(_ lines: [String]) {
        let result = ProductRecognizer.recognize(lines)
        item = ShelfItem(name: result.name, brand: result.brand, kind: result.kind, actives: result.actives, catalogID: result.match?.id)
        matched = result.match != nil
        verdict = nil
        saved = nil
        phase = .review
    }

    private func reset() {
        item = ShelfItem(name: "", brand: "", kind: .serum, actives: [])
        matched = false
        verdict = nil
        saved = nil
        phase = .start
    }
}

/// Reads the text on a product photo, on the phone.
enum PackReader {
    static func lines(in image: UIImage) async -> [String] {
        guard let cgImage = image.cgImage else { return [] }
        let orientation = CGImagePropertyOrientation(image.imageOrientation)
        return await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            request.recognitionLanguages = ["en-US", "ko-KR"]
            try? VNImageRequestHandler(cgImage: cgImage, orientation: orientation).perform([request])
            // Biggest text first: brand and product name are usually printed largest.
            let observations = (request.results ?? []).sorted { $0.boundingBox.height > $1.boundingBox.height }
            return observations.compactMap { $0.topCandidates(1).first?.string }
        }.value
    }
}

extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}

/// The back camera, for photographing a product.
struct CameraPicker: UIViewControllerRepresentable {
    var onDone: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraDevice = .rear
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onDone: onDone) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onDone: (UIImage?) -> Void
        init(onDone: @escaping (UIImage?) -> Void) { self.onDone = onDone }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onDone(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { onDone(nil) }
    }
}

// MARK: - My shelf (profile)

struct MyShelfCard: View {
    @Environment(AppModel.self) private var model
    @State private var adding = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                GlyphView(glyph: .jar, size: 22, accent: true).foregroundStyle(Theme.iris)
                Text("המדף שלי").font(Theme.headline(19))
                Spacer()
                Button { adding = true } label: {
                    Label("הוספה", systemImage: "plus").font(.dewy(13, .semibold))
                }
                .foregroundStyle(Theme.iris)
            }
            if model.shelf.isEmpty {
                Text("מוצרים שכבר יש לך. צלמי אחד, ונשלב אותו בשגרה או נשמור אותו לשלב שבו הוא יעזור.")
                    .captionStyle()
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(model.shelf) { item in
                ShelfRow(item: item)
                if item.id != model.shelf.last?.id { Divider().overlay(Theme.line) }
            }
        }
        .dewyCard()
        .sheet(isPresented: $adding) { ShelfAddSheet() }
    }
}

struct ShelfRow: View {
    @Environment(AppModel.self) private var model
    let item: ShelfItem
    @State private var confirmDelete = false
    @State private var confirmUse: ShelfAdvisor.Verdict?

    private var status: String {
        if item.placement == .inRoutine { return "בשגרה" }
        if let stage = item.targetStageID, let s = model.stages.first(where: { $0.id == stage }) {
            return s.id == model.currentStage.id ? "מתאים עכשיו" : "לשלב \(s.id) · \(s.name)"
        }
        return "במדף"
    }

    /// Runs a menu action once the menu has closed, so the change doesn't animate under it.
    private func afterMenu(_ action: @escaping () -> Void) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            withAnimation(.snappy) { action() }
        }
    }

    private func use() {
        let verdict = ShelfAdvisor.verdict(for: item, model: model)
        if verdict.fitsNow {
            afterMenu { model.useFromShelf(item) }
        } else {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(350))
                confirmUse = verdict
            }
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ProductTile(product: item.product, size: 44, corner: 10)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.dewy(14, .semibold))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(status)
                    .font(.dewy(10.5, .semibold))
                    .foregroundStyle(item.placement == .inRoutine ? .white : Theme.sageText)
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Capsule().fill(item.placement == .inRoutine ? AnyShapeStyle(Theme.accentGradient) : AnyShapeStyle(Theme.sage)))
                Text(item.note).font(.dewy(11.5)).foregroundStyle(Theme.muted).lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Menu {
                if item.placement == .inRoutine {
                    Button("להוציא מהשגרה") { afterMenu { model.moveToShelf(item) } }
                } else {
                    Button("להכניס לשגרה") { use() }
                }
                Button("למחוק מהמדף", role: .destructive) {
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(350))
                        confirmDelete = true
                    }
                }
            } label: {
                Image(systemName: "ellipsis").font(.dewy(16)).foregroundStyle(Theme.muted).frame(width: 32, height: 32)
            }
        }
        .alert("למחוק את \(item.name) מהמדף?", isPresented: $confirmDelete) {
            Button("למחוק", role: .destructive) { withAnimation { model.removeFromShelf(item) } }
            Button("ביטול", role: .cancel) {}
        } message: {
            Text(item.placement == .inRoutine ? "הוא גם ייצא מהשגרה, והמוצר שהוא החליף יחזור." : "אפשר תמיד להוסיף אותו שוב.")
        }
        .alert("להכניס בכל זאת?", isPresented: Binding(get: { confirmUse != nil }, set: { if !$0 { confirmUse = nil } })) {
            Button("להכניס בכל זאת") { withAnimation(.snappy) { model.useFromShelf(item) } }
            Button("להשאיר במדף", role: .cancel) {}
        } message: {
            Text("\(confirmUse?.detail ?? "") אם תכניסי אותו עכשיו, כדאי להתחיל לאט ולהוציא אותו אם העור מגיב.")
        }
    }
}

// MARK: - Suggestions and entry points

/// On Home: a shelf product whose stage has come.
struct ShelfSuggestionCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let item = model.shelfSuggestions.first {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    ProductTile(product: item.product, size: 48, corner: 12)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("מהמדף שלך").font(.dewy(12, .medium)).foregroundStyle(Theme.sageText)
                        Text(item.name).font(Theme.headline(17)).lineLimit(2)
                    }
                }
                Text("שמרנו אותו לשלב ה\(model.currentStage.name), והגיע הזמן שלו. להכניס אותו לשגרה?")
                    .font(.dewy(13))
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Button("להכניס לשגרה") { withAnimation(.spring) { model.useFromShelf(item) } }
                        .buttonStyle(.dewyPrimary)
                    Button("לא עכשיו") { withAnimation { model.dismissShelfSuggestion(item) } }
                        .buttonStyle(.dewySecondary)
                        .frame(width: 120)
                }
            }
            .dewyCard(highlighted: true)
            .transition(.opacity.combined(with: .scale(scale: 0.96)))
        }
    }
}

/// In the routine: "I already have a product".
struct OwnProductPrompt: View {
    @State private var adding = false

    var body: some View {
        Button { adding = true } label: {
            HStack(spacing: 12) {
                GlyphBadge(glyph: .jar, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("יש לך כבר מוצר משלך?").font(.dewy(14, .semibold))
                    Text("צלמי אותו, ונשלב אותו בשגרה או נשמור לשלב מתאים").font(.dewy(12)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.dewy(12)).foregroundStyle(Theme.faint)
            }
            .foregroundStyle(Theme.ink)
            .dewyCard()
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $adding) { ShelfAddSheet() }
    }
}
