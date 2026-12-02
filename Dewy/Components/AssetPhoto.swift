import SwiftUI
import UIKit

/// Shows a photo from the asset catalog when it exists, otherwise the given fallback art.
/// This lets the app keep working before every real photo has been added.
struct AssetPhoto<Fallback: View>: View {
    let name: String
    @ViewBuilder var fallback: () -> Fallback

    var body: some View {
        if let image = UIImage(named: name) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            fallback()
        }
    }
}

enum Photos {
    /// Face photo names, by the same index the drawn avatars use.
    static let faces = ["face_maya", "face_me", "face_shira", "face_dana", "face_adi"]

    static func face(_ index: Int) -> String { faces[abs(index) % faces.count] }
    static func product(_ id: String) -> String { "product_\(id)" }
    static func exists(_ name: String) -> Bool { UIImage(named: name) != nil }
}
