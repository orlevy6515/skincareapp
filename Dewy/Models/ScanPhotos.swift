import SwiftUI
import UIKit

/// Face photos from the scans, kept privately on the phone: Application Support, encrypted while the phone
/// is locked, left out of iCloud backup, never uploaded. Saved only with the photo consent from the scan flow.
enum PhotoStore {
    private static let cache = NSCache<NSString, UIImage>()

    private static var dir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        var url = base.appendingPathComponent("scan-photos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? url.setResourceValues(values)
        }
        return url
    }

    /// Saves a smaller copy and returns its file name.
    static func save(_ image: UIImage) -> String? {
        let longest: CGFloat = 720
        let scale = min(1, longest / max(image.size.width, image.size.height, 1))
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let small = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let data = small.jpegData(compressionQuality: 0.85) else { return nil }
        let name = UUID().uuidString + ".jpg"
        do {
            try data.write(to: dir.appendingPathComponent(name), options: [.atomic, .completeFileProtection])
        } catch {
            return nil
        }
        cache.setObject(small, forKey: name as NSString)
        return name
    }

    static func load(_ name: String) -> UIImage? {
        if let hit = cache.object(forKey: name as NSString) { return hit }
        guard let image = UIImage(contentsOfFile: dir.appendingPathComponent(name).path) else { return nil }
        cache.setObject(image, forKey: name as NSString)
        return image
    }

    static func delete(_ name: String) {
        cache.removeObject(forKey: name as NSString)
        try? FileManager.default.removeItem(at: dir.appendingPathComponent(name))
    }

    static func deleteAll() {
        cache.removeAllObjects()
        try? FileManager.default.removeItem(at: dir)
    }
}

/// One scan's photo, or a soft placeholder when the scan has none (demo data, or the person chose not to keep it).
struct ScanPhotoView: View {
    let record: ScanRecord?
    var label: String? = nil

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let file = record?.photoFile, let image = PhotoStore.load(file) {
                    Image(uiImage: image).resizable().scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                } else {
                    Rectangle().fill(Theme.stone)
                    VStack(spacing: 4) {
                        Image(systemName: "person.crop.square").font(.dewy(22, .light))
                        Text("אין תמונה").font(.dewy(10))
                    }
                    .foregroundStyle(Theme.faint)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(alignment: .bottomTrailing) {
            if let label {
                Text(label).font(.dewy(10))
                    .padding(.horizontal, 6).padding(.vertical, 1)
                    .background(RoundedRectangle(cornerRadius: 8).fill(.white))
                    .padding(4)
            }
        }
    }
}
