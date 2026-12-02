import SwiftUI
import UIKit

struct CreatorPick: Identifiable {
    var id: String { product.id }
    let product: Product
    let note: String
}

/// Influencer storefront: collections of products from our store, with the creator's own notes.
struct CreatorStoreView: View {
    @Environment(AppModel.self) private var model
    let creator: Person
    @State private var collection = "המועדפים שלי"
    @State private var copied = false

    private let collections = ["המועדפים שלי", "שגרת בוקר", "לעור רגיש", "עד ₪100"]
    private let picks: [CreatorPick] = [
        CreatorPick(product: Mock.niacinamide, note: "הוריד לי אדמומיות תוך חודש."),
        CreatorPick(product: Mock.riceToner, note: "העור זוהר כל היום."),
        CreatorPick(product: Mock.spf, note: "לא משאיר לבן, גם מתחת לאיפור."),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    FaceAvatar(index: creator.face, size: 64, ring: true)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Text(creator.name).font(.system(size: 18, weight: .semibold))
                            Image(systemName: "checkmark.seal.fill").font(.caption)
                        }
                        Text("יוצרת תוכן טיפוח · \(creator.followers.formatted(.number.notation(.compactName))) עוקבים").captionStyle()
                    }
                }
                Chip(title: "שיתוף פעולה בתשלום", kind: .plain, systemImage: "info.circle")

                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("קוד הנחה בלעדי").captionStyle()
                        HStack(spacing: 4) {
                            Text(verbatim: "MAYA10").font(.system(size: 15, weight: .semibold)).tracking(2)
                            Text("· 10% הנחה").captionStyle()
                        }
                    }
                    Spacer()
                    Button(copied ? "הועתק" : "העתקה") {
                        UIPasteboard.general.string = "MAYA10"
                        copied = true
                    }
                    .font(.system(size: 13)).foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(Capsule().fill(Theme.ink))
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.muted, style: StrokeStyle(lineWidth: 0.5, dash: [4, 3])))

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(collections, id: \.self) { c in
                            Button { collection = c } label: { Chip(title: c, kind: collection == c ? .selected : .plain) }
                                .buttonStyle(.plain)
                        }
                    }
                    .padding(1)
                }

                ForEach(picks) { pick in
                    let product = pick.product
                    let note = pick.note
                    HStack(alignment: .top, spacing: 10) {
                        ProductTile(product: product, size: 62)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(product.brand).captionStyle()
                            Text(product.name).font(.system(size: 14, weight: .semibold))
                            Text("״\(note)״").font(.system(size: 12)).foregroundStyle(Color(hex: 0x5A5550))
                            HStack {
                                Text(shekels(product.price)).font(.system(size: 14, weight: .medium)).monospacedDigit()
                                if let fit = Recommender.fit(product, model.quiz) {
                                    Chip(title: "מתאים לך \(fit)%", kind: .ai)
                                } else {
                                    Chip(title: "לא מומלץ לך")
                                }
                                Spacer()
                                Button("הוספה לסל") { model.addToCart(product) }
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.ink)
                            }
                        }
                    }
                    .padding(.vertical, 6)
                    Divider()
                }

                Button("כל האוסף לסל · \(shekels(picks.reduce(0) { $0 + $1.product.price }))") {
                    picks.forEach { model.addToCart($0.product) }
                }
                .buttonStyle(.dewyPrimary)
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}
