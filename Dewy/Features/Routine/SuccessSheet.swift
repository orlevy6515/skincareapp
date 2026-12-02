import SwiftUI

struct SuccessSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    private let options = ["פחות אדמומיות", "עור זוהר יותר", "פחות פצעונים", "נקבוביות קטנות", "גוון אחיד", "פחות שומני בצהריים"]
    @State private var selected: Set<String> = ["פחות אדמומיות", "עור זוהר יותר"]
    @State private var stars = 4
    @State private var isPublic = true
    @State private var note = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("מה השתפר?").font(.system(size: 15, weight: .semibold))
                    FlowLayout {
                        ForEach(options, id: \.self) { option in
                            ToggleChip(title: option, isOn: Binding(
                                get: { selected.contains(option) },
                                set: { on in if on { selected.insert(option) } else { selected.remove(option) } }
                            ))
                        }
                    }

                    Text("לפני ואחרי").font(.system(size: 15, weight: .semibold))
                    HStack(spacing: 8) {
                        photo(title: "שבוע 0", redness: true)
                        photo(title: "היום", redness: false)
                    }
                    Text("תמונת \"היום\" צולמה בסריקה של אתמול").captionStyle()

                    Text("כמה את מרוצה?").font(.system(size: 15, weight: .semibold))
                    HStack(spacing: 6) {
                        ForEach(1...5, id: \.self) { i in
                            Button { stars = i } label: {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 26))
                                    .foregroundStyle(i <= stars ? Theme.ink : Color(hex: 0xD6D0CA))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .environment(\.layoutDirection, .leftToRight)

                    TextField("הערה (לא חובה)", text: $note, axis: .vertical)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(.white))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line, lineWidth: Theme.hairline))

                    Divider()
                    Toggle("שיתוף בפרופיל הציבורי", isOn: $isPublic)
                        .tint(Theme.sageDeep)
                    Text("ההצלחה תופיע גם במסלול השלבים, ליד שלב \"\(model.currentStage.name)\". תמונות פנים נשארות פרטיות אלא אם תבחרי אחרת.")
                        .captionStyle()
                }
                .padding(20)
            }
            .background(Theme.porcelain)
            .navigationTitle("סימון הצלחה")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("ביטול") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("שמירה") {
                        model.successes.append(SuccessEntry(improvements: Array(selected), stars: stars, isPublic: isPublic, date: .now))
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func photo(title: String, redness: Bool) -> some View {
        FacePhoto(index: 1, redness: redness)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(alignment: .bottomTrailing) {
                Text(title)
                    .font(.system(size: 10))
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 6).fill(.white))
                    .padding(6)
            }
    }
}
