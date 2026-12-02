import SwiftUI

struct ShopView: View {
    @Environment(AppModel.self) private var model
    @State private var search = ""
    @State private var category = "מתאים לי"
    @State private var showCart = false

    /// Personal fit for every product; a missing entry means "not recommended for you" (safety rules).
    private var fits: [String: Int] { Recommender.fits(model.quiz) }

    private func products(_ fits: [String: Int]) -> [Product] {
        let map: [String: String] = ["טונרים": "טונר", "אסנסים": "אסנס", "סרומים": "סרום", "קרמים": "קרם"]
        var list = Catalog.all
        switch category {
        case "מתאים לי":
            list = list.filter { (fits[$0.id] ?? 0) >= 80 }.sorted { (fits[$0.id] ?? 0) > (fits[$1.id] ?? 0) }
        default:
            let cat = map[category] ?? category
            list = list.filter { $0.category == cat }.sorted { (fits[$0.id] ?? 0) > (fits[$1.id] ?? 0) }
        }
        if !search.isEmpty {
            list = list.filter {
                $0.name.localizedCaseInsensitiveContains(search) || $0.brand.localizedCaseInsensitiveContains(search)
                    || $0.keyActive.localizedCaseInsensitiveContains(search) || $0.category.contains(search)
            }
        }
        return list
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("חנות K-beauty").font(.system(size: 26, weight: .semibold))
                        Spacer()
                        Button { showCart = true } label: {
                            Image(systemName: "bag").font(.title3)
                                .overlay(alignment: .topLeading) {
                                    if model.cartCount > 0 {
                                        Text("\(model.cartCount)")
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(.white)
                                            .frame(minWidth: 16, minHeight: 16)
                                            .background(Circle().fill(Theme.rose))
                                            .offset(x: -8, y: -6)
                                    }
                                }
                        }
                        .accessibilityLabel("סל קניות")
                    }
                    .padding(.top, 8)

                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted)
                        TextField("חיפוש מוצר, רכיב או מותג", text: $search)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 14).fill(.white))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.track, lineWidth: 1))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Mock.shopCategories, id: \.self) { c in
                                Button { category = c } label: { Chip(title: c, kind: category == c ? .selected : .plain) }
                                    .buttonStyle(.plain)
                            }
                        }
                        .padding(1)
                    }

                    NavigationLink {
                        CreatorStoreView(creator: Mock.maya)
                    } label: {
                        HStack(spacing: 12) {
                            FaceAvatar(index: Mock.maya.face, size: 48, ring: true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("המועדפים של \(Mock.maya.name)").font(.system(size: 15, weight: .medium))
                                Text("קוד MAYA10 · 10% הנחה").captionStyle()
                            }
                            Spacer()
                            Image(systemName: "chevron.forward").font(.caption).foregroundStyle(Theme.faint)
                        }
                        .padding(12)
                        .foregroundStyle(Theme.ink)
                        .background(RoundedRectangle(cornerRadius: 18).fill(Theme.stone))
                    }
                    .buttonStyle(.plain)

                    let fits = self.fits
                    let shown = products(fits)
                    Text(category == "מתאים לי"
                         ? "\(shown.count) מוצרים שמתאימים לך לפי הסריקה והשאלון"
                         : "\(shown.count) מוצרים · ממוינים לפי ההתאמה אלייך").captionStyle()
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(shown) { product in
                            NavigationLink(value: product) {
                                ProductCard(product: product, fit: fits[product.id])
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if shown.isEmpty {
                        Text("לא נמצאו מוצרים").captionStyle().frame(maxWidth: .infinity).padding(.top, 30)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Theme.porcelain)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Product.self) { ProductDetailView(product: $0) }
            .sheet(isPresented: $showCart) { CartView() }
        }
    }
}

struct ProductCard: View {
    @Environment(AppModel.self) private var model
    let product: Product
    var fit: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            RoundedRectangle(cornerRadius: 12)
                .fill(product.tint.opacity(0.4))
                .frame(height: 96)
                .overlay(BottleView(shape: product.shape, color: product.tint, height: 52))
                .overlay(alignment: .topLeading) {
                    Text(fit.map { "\($0)%" } ?? "לא מומלץ לך")
                        .font(.system(size: 10, weight: .semibold))
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .foregroundStyle(fit == nil ? Theme.muted : Theme.sageText)
                        .background(Capsule().fill(fit == nil ? Theme.warm : Theme.sage))
                        .padding(6)
                }
                .overlay(alignment: .bottomTrailing) {
                    Button {
                        model.addToCart(product)
                    } label: {
                        Image(systemName: "plus").font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(Circle().fill(Theme.ink))
                    }
                    .padding(6)
                    .accessibilityLabel("הוספה לסל")
                }
            Text(product.brand).captionStyle().padding(.top, 4)
            Text(product.name).font(.system(size: 13, weight: .semibold)).lineLimit(2, reservesSpace: true)
            HStack {
                StarsView(rating: product.rating, size: 9)
                Spacer()
                Text(shekels(product.price)).font(.system(size: 13, weight: .medium)).monospacedDigit()
            }
        }
        .padding(8)
        .background(RoundedRectangle(cornerRadius: Theme.radius).fill(.white))
        .overlay(RoundedRectangle(cornerRadius: Theme.radius).stroke(Theme.line, lineWidth: Theme.hairline))
        .foregroundStyle(Theme.ink)
    }
}

struct ProductDetailView: View {
    @Environment(AppModel.self) private var model
    let product: Product
    @State private var added = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                RoundedRectangle(cornerRadius: 20)
                    .fill(product.tint.opacity(0.5))
                    .frame(height: 260)
                    .overlay(BottleView(shape: product.shape, color: product.tint, height: 150))

                Text(product.brand).captionStyle()
                Text(product.name).font(Theme.display(26))
                HStack {
                    StarsView(rating: product.rating, size: 12)
                    Text("\(product.reviews) ביקורות").captionStyle()
                    Spacer()
                    Text(shekels(product.price)).font(.system(size: 22, weight: .light)).monospacedDigit()
                }

                FlowLayout(spacing: 6) {
                    if let fit = Recommender.fit(product, model.quiz) { Chip(title: "מתאים לך \(fit)%", kind: .ai) }
                    Chip(title: product.category)
                    Chip(title: product.keyActive)
                    Chip(title: product.size)
                    if !product.has("fragrance") && !product.has("eo") { Chip(title: "בלי בישום") }
                }

                if let excluded = Recommender.exclusion(product, model.quiz) {
                    Label("לא מומלץ לך כרגע: \(excluded)", systemImage: "exclamationmark.shield")
                        .font(.system(size: 13))
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.warm))
                } else if !product.why.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("למה זה מתאים לך", systemImage: "sparkles").font(.system(size: 14, weight: .semibold))
                        Text(Recommender.reason(for: product, slot: product.category, q: model.quiz)).font(.subheadline)
                    }
                    .foregroundStyle(Theme.sageText)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sage))
                }

                if !product.howTo.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("איך משתמשים").font(.system(size: 14, weight: .semibold))
                        Text(product.howTo).font(.subheadline)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("ביקורות מאנשים עם עור כמו שלך").font(.system(size: 14, weight: .semibold))
                    review(face: 2, name: "שירה", skin: "עור מעורב", stars: 5, text: "מרקם קליל, נספג מהר ולא מגרה.")
                    review(face: 3, name: "דנה", skin: "עור רגיש", stars: 4, text: "ראיתי שיפור אחרי שלושה שבועות.")
                }

                Button(added ? "נוסף לסל ✓" : "הוספה לסל · \(shekels(product.price))") {
                    model.addToCart(product)
                    added = true
                }
                .buttonStyle(.dewyPrimary)
                .padding(.top, 6)
            }
            .padding(16)
        }
        .background(Theme.porcelain)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func review(face: Int, name: String, skin: String, stars: Int, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            FaceAvatar(index: face, size: 32)
            VStack(alignment: .leading, spacing: 2) {
                HStack { Text(name).font(.system(size: 13, weight: .semibold)); Text("· \(skin)").captionStyle() }
                StarsView(rating: stars, size: 9)
                Text(text).font(.system(size: 13))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .dewyCard(padding: 10)
    }
}

struct CartView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var showCheckout = false

    var body: some View {
        NavigationStack {
            Group {
                if model.cart.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "bag").font(.system(size: 40, weight: .thin))
                        Text("הסל ריק").font(Theme.display(22))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(model.cart) { line in
                            HStack(spacing: 10) {
                                ProductTile(product: line.product, size: 44)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(line.product.brand).captionStyle()
                                    Text(line.product.name).font(.system(size: 14, weight: .semibold))
                                    Text("כמות: \(line.quantity)").captionStyle()
                                }
                                Spacer()
                                Text(shekels(line.product.price * line.quantity)).monospacedDigit()
                            }
                            .swipeActions {
                                Button("הסרה", role: .destructive) { model.removeFromCart(line) }
                            }
                        }
                        Section {
                            HStack { Text("נקודות זמינות"); Spacer(); Text(model.points, format: .number) }
                            HStack { Text("סה״כ").bold(); Spacer(); Text(shekels(model.cartTotal)).bold().monospacedDigit() }
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .safeAreaInset(edge: .bottom) {
                        Button("לתשלום · \(shekels(model.cartTotal))") { showCheckout = true }
                            .buttonStyle(.dewyPrimary)
                            .padding(16)
                    }
                }
            }
            .background(Theme.porcelain)
            .navigationTitle("הסל שלי")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("סגירה") { dismiss() } }
            }
            .sheet(isPresented: $showCheckout) {
                CheckoutSheet(title: "הזמנה מהחנות", total: model.cartTotal) {
                    model.cart = []
                    dismiss()
                }
                .presentationDetents([.medium])
            }
        }
    }
}
