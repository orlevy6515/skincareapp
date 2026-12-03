import SwiftUI
import UIKit
import Vision

/// The result of analysing one face photo on the device. Indicators are relative and cosmetic, not a diagnosis.
struct FaceAnalysis {
    struct Metric: Identifiable {
        let id: String
        let title: String
        let value: Double        // 0...1, higher means more visible
        let region: String
    }

    /// Square crop around the face, used for the annotated result.
    let image: UIImage
    let metrics: [Metric]
    /// In the spec's Finding shape, so the questionnaire treats them like any AI finding.
    let findings: [AIFinding]
    /// Marker positions on `image`, normalized 0...1.
    let markers: [Finding]
    /// 0...1. Bad light, blur or a small face lower the confidence of every finding.
    let quality: Double
    let qualityNotes: [String]
    let suggestedSkinType: String
    let skinScore: Int

    func metric(_ id: String) -> Double { metrics.first { $0.id == id }?.value ?? 0 }
}

/// On-device face analysis with Apple's Vision framework.
/// 1. Find the face and its landmarks. 2. Split it into zones (forehead, nose, cheeks, chin, under the eyes).
/// 3. Measure colour, shine, spots and fine detail per zone in Lab colour space. 4. Turn the numbers into findings.
/// The photo never leaves the phone. A server-side AI model can replace step 3–4 later without touching the questionnaire.
enum FaceAnalyzer {
    enum Failure: LocalizedError {
        case badImage, noFace, multipleFaces, analysisFailed

        var errorDescription: String? {
            switch self {
            case .badImage: "לא הצלחנו לקרוא את התמונה. נסי תמונה אחרת."
            case .noFace: "לא מצאנו פנים בתמונה. צלמי מקרוב, מול אור, בלי משקפיים."
            case .multipleFaces: "יש יותר מפנים אחד בתמונה. צלמי רק את עצמך."
            case .analysisFailed: "לא הצלחנו לנתח את התמונה. נסי שוב, או תמונה אחרת מול אור."
            }
        }
    }

    static func analyze(_ input: UIImage) async throws -> FaceAnalysis {
        try await Task.detached(priority: .userInitiated) { try FaceAnalyzer.analyzeNow(input) }.value
    }

    // MARK: - Pipeline

    static func analyzeNow(_ input: UIImage) throws -> FaceAnalysis {
        guard let flat = normalized(input, maxSide: 1600) else { throw Failure.badImage }
        let upright = uprightFace(flat)
        guard let cg = upright.cgImage else { throw Failure.badImage }
        let W = CGFloat(cg.width), H = CGFloat(cg.height)

        let request = VNDetectFaceLandmarksRequest()
        #if targetEnvironment(simulator)
        request.usesCPUOnly = true   // the Simulator has no Neural Engine context for Vision
        #endif
        do {
            try VNImageRequestHandler(cgImage: cg, orientation: .up).perform([request])
        } catch {
            throw Failure.analysisFailed
        }
        let faces = (request.results ?? []).filter { $0.boundingBox.width > 0.08 }
        guard !faces.isEmpty else { throw Failure.noFace }
        let sortedFaces = faces.sorted { $0.boundingBox.width > $1.boundingBox.width }
        if sortedFaces.count > 1 && sortedFaces[1].boundingBox.width > sortedFaces[0].boundingBox.width * 0.6 { throw Failure.multipleFaces }
        let face = sortedFaces[0]

        // Face rectangle in image pixels, top-left origin.
        let bb = face.boundingBox
        let faceRect = CGRect(x: bb.minX * W, y: (1 - bb.maxY) * H, width: bb.width * W, height: bb.height * H)

        // Square crop around the face, a little higher to keep the forehead.
        var side = min(max(faceRect.width, faceRect.height) * 1.7, min(W, H))
        side = side.rounded(.down)
        var crop = CGRect(x: faceRect.midX - side / 2, y: faceRect.midY - side * 0.55, width: side, height: side)
        crop.origin.x = min(max(0, crop.origin.x), W - side)
        crop.origin.y = min(max(0, crop.origin.y), H - side)
        crop = crop.integral
        guard let cropped = cg.cropping(to: crop) else { throw Failure.badImage }

        let n = 512
        guard let bitmap = LabBitmap(cgImage: cropped, side: n) else { throw Failure.badImage }

        // Landmarks → normalized crop coordinates.
        func points(_ region: VNFaceLandmarkRegion2D?) -> [CGPoint] {
            guard let region else { return [] }
            return region.pointsInImage(imageSize: CGSize(width: W, height: H)).map { p in
                CGPoint(x: (p.x - crop.minX) / crop.width, y: ((H - p.y) - crop.minY) / crop.height)
            }
        }
        let lm = face.landmarks
        let f = CGRect(x: (faceRect.minX - crop.minX) / crop.width, y: (faceRect.minY - crop.minY) / crop.height,
                       width: faceRect.width / crop.width, height: faceRect.height / crop.height)
        let zones = Zones(face: f,
                          eyes: [points(lm?.leftEye), points(lm?.rightEye)],
                          brows: points(lm?.leftEyebrow) + points(lm?.rightEyebrow),
                          nose: points(lm?.nose) + points(lm?.noseCrest),
                          lips: points(lm?.outerLips))

        return measure(bitmap: bitmap, zones: zones, faceWidthShare: faceRect.width / W,
                       image: UIImage(cgImage: cropped))
    }

    // MARK: - Zones

    struct Zones {
        var forehead: CGRect
        var nose: CGRect
        var cheekA: CGRect
        var cheekB: CGRect
        var underEyeA: CGRect
        var underEyeB: CGRect
        var chin: CGRect

        init(face f: CGRect, eyes: [[CGPoint]], brows: [CGPoint], nose: [CGPoint], lips: [CGPoint]) {
            let fw = f.width, fh = f.height
            let eyeBoxes = eyes.filter { !$0.isEmpty }.map(Self.box).sorted { $0.minX < $1.minX }
            let eyeA = eyeBoxes.first ?? CGRect(x: f.minX + 0.2 * fw, y: f.minY + 0.35 * fh, width: 0.2 * fw, height: 0.06 * fh)
            let eyeB = eyeBoxes.count > 1 ? eyeBoxes[1] : CGRect(x: f.minX + 0.6 * fw, y: eyeA.minY, width: eyeA.width, height: eyeA.height)
            let browTop = brows.isEmpty ? eyeA.minY - 0.08 * fh : brows.map(\.y).min()!
            let noseBox = nose.isEmpty ? CGRect(x: f.midX - 0.08 * fw, y: eyeA.maxY, width: 0.16 * fw, height: 0.25 * fh) : Self.box(nose)
            let lipBox = lips.isEmpty ? CGRect(x: f.midX - 0.18 * fw, y: f.minY + 0.75 * fh, width: 0.36 * fw, height: 0.1 * fh) : Self.box(lips)

            forehead = CGRect(x: f.minX + 0.25 * fw, y: browTop - 0.17 * fh, width: 0.5 * fw, height: 0.12 * fh)
            self.nose = noseBox.insetBy(dx: noseBox.width * 0.15, dy: 0)
            func cheek(_ eye: CGRect) -> CGRect {
                let top = eye.maxY + 0.07 * fh
                return CGRect(x: eye.minX, y: top, width: eye.width, height: max(0.05 * fh, noseBox.maxY - top))
            }
            cheekA = cheek(eyeA)
            cheekB = cheek(eyeB)
            underEyeA = CGRect(x: eyeA.minX + 0.15 * eyeA.width, y: eyeA.maxY + 0.015 * fh, width: 0.7 * eyeA.width, height: 0.045 * fh)
            underEyeB = CGRect(x: eyeB.minX + 0.15 * eyeB.width, y: eyeB.maxY + 0.015 * fh, width: 0.7 * eyeB.width, height: 0.045 * fh)
            chin = CGRect(x: lipBox.minX, y: lipBox.maxY + 0.03 * fh, width: lipBox.width, height: max(0.03 * fh, f.maxY - lipBox.maxY - 0.05 * fh))
        }

        static func box(_ pts: [CGPoint]) -> CGRect {
            let xs = pts.map(\.x), ys = pts.map(\.y)
            return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
        }
    }

    // MARK: - Measurements

    private static func measure(bitmap b: LabBitmap, zones z: Zones, faceWidthShare: CGFloat, image: UIImage) -> FaceAnalysis {
        let forehead = b.pixels(in: z.forehead)
        let nose = b.pixels(in: z.nose)
        let cheekA = b.pixels(in: z.cheekA)
        let cheekB = b.pixels(in: z.cheekB)
        let cheeks = cheekA + cheekB
        let chin = b.pixels(in: z.chin)
        let underEyes = b.pixels(in: z.underEyeA) + b.pixels(in: z.underEyeB)
        let skin = forehead + nose + cheeks + chin

        let medL = b.median(skin.map { b.L[$0] })
        let medA = b.median(skin.map { b.A[$0] })
        let medC = b.median(skin.map { b.chroma($0) })

        func mean(_ idx: [Int], _ arr: [Float]) -> Double {
            idx.isEmpty ? 0 : Double(idx.reduce(Float(0)) { $0 + arr[$1] }) / Double(idx.count)
        }
        func share(_ idx: [Int], _ test: (Int) -> Bool) -> Double {
            idx.isEmpty ? 0 : Double(idx.filter(test).count) / Double(idx.count)
        }
        func clamp(_ x: Double) -> Double { min(1, max(0, x)) }

        // Redness: cheek a* (green–red axis), absolute and relative to the forehead to cancel colour casts.
        let cheekRed = mean(cheeks, b.A), foreheadRed = mean(forehead, b.A)
        let redness = clamp(0.5 * clamp((cheekRed - 14) / 10) + 0.5 * clamp((cheekRed - foreheadRed - 1) / 6))

        // Red spots (inflamed pimples): small areas much redder than the face's own median.
        let spotZones = cheeks + chin + forehead
        let redSpots = clamp(share(spotZones) { b.A[$0] > medA + 8 && b.L[$0] < medL + 5 } / 0.04)

        // Dark spots: darker than the surrounding skin but not red.
        let darkSpots = clamp(share(cheeks + forehead) { b.L[$0] < medL - 10 && b.A[$0] <= medA + 6 } / 0.05)

        // Shine: bright, low-colour highlights. The T-zone vs the cheeks tells oily from combination.
        func shine(_ idx: [Int]) -> Double { share(idx) { b.L[$0] > medL + 14 && b.chroma($0) < medC * 0.8 } }
        let shineT = clamp(shine(forehead + nose) / 0.06)
        let shineCheeks = clamp(shine(cheeks) / 0.06)

        // Texture and pores: fine-detail energy on the nose and cheeks.
        let lapZone = b.laplacian(nose + cheeks)
        let texture = clamp((lapZone - 1.5) / 4)

        // Under-eye darkness compared with the cheeks.
        let darkCircles = clamp((mean(cheeks, b.L) - mean(underEyes, b.L) - 5) / 12)

        // Photo quality.
        var quality = 0.95
        var notes: [String] = []
        if medL < 35 { quality -= 0.2; notes.append("התמונה חשוכה. מול חלון התוצאה תהיה מדויקת יותר.") }
        if medL > 85 { quality -= 0.15; notes.append("יש הרבה אור ישיר, חלק מהפרטים נשטפו.") }
        if abs(mean(cheekA, b.L) - mean(cheekB, b.L)) > 12 { quality -= 0.15; notes.append("האור נפל רק על צד אחד של הפנים.") }
        if b.laplacian(skin) < 1.0 { quality -= 0.15; notes.append("התמונה קצת מטושטשת.") }
        if faceWidthShare < 0.25 { quality -= 0.1; notes.append("הפנים רחוקות מהמצלמה.") }
        quality = max(0.5, quality)

        let metrics = [
            FaceAnalysis.Metric(id: "shine", title: "ברק ושומניות", value: shineT, region: "מצח ואף"),
            FaceAnalysis.Metric(id: "redness", title: "אדמומיות", value: redness, region: "לחיים"),
            FaceAnalysis.Metric(id: "redSpots", title: "פצעונים אדומים", value: redSpots, region: "לחיים וסנטר"),
            FaceAnalysis.Metric(id: "darkSpots", title: "כתמים כהים", value: darkSpots, region: "לחיים ומצח"),
            FaceAnalysis.Metric(id: "texture", title: "מרקם ונקבוביות", value: texture, region: "אף ולחיים"),
            FaceAnalysis.Metric(id: "darkCircles", title: "עיגולים כהים", value: darkCircles, region: "מתחת לעיניים"),
        ]

        // Findings in the spec's shape: severity 1–3 and a confidence that the questionnaire thresholds understand.
        var findings: [AIFinding] = []
        var markers: [Finding] = []
        func add(_ concern: String, _ score: Double, _ title: String, _ zone: CGRect, _ color: Color, _ region: String) {
            let severity = score >= 0.75 ? 3 : score >= 0.55 ? 2 : score >= 0.35 ? 1 : 0
            guard severity > 0 else { return }
            let confidence = quality * (0.45 + 0.5 * score)
            findings.append(AIFinding(concernID: concern, region: region, severity: severity, confidence: confidence))
            markers.append(Finding(title: title, x: zone.midX, y: zone.midY, color: color, confidence: confidence))
        }
        let ruddierCheek = mean(cheekA, b.A) > mean(cheekB, b.A) ? z.cheekA : z.cheekB
        add("oiliness", shineT, "ברק באזור T", z.nose.union(z.forehead), Theme.ink, "מצח ואף")
        add("redness", redness, "אדמומיות", ruddierCheek, Theme.rose, "לחיים")
        add("acne_inflammatory", redSpots, "פצעונים", z.chin, Theme.rose, "לחיים וסנטר")
        add(redSpots > 0.3 ? "pih" : "solar_lentigines", darkSpots, "כתמים", ruddierCheek == z.cheekA ? z.cheekB : z.cheekA, Theme.muted, "לחיים")
        add("enlarged_pores", texture, "נקבוביות", z.nose, Theme.muted, "אף")
        add("dark_circles", darkCircles, "עיגולים", z.underEyeA, Theme.muted, "מתחת לעיניים")

        let suggested: String
        if shineT > 0.5 && shineCheeks > 0.4 { suggested = "שמן" }
        else if shineT > 0.45 { suggested = "מעורב" }
        else if redness > 0.6 { suggested = "רגיש" }
        else { suggested = "רגיל" }

        let top = metrics.map(\.value).sorted(by: >).prefix(3)
        let score = Int((100 - 45 * top.reduce(0, +) / Double(max(top.count, 1))).rounded())

        return FaceAnalysis(image: image, metrics: metrics, findings: findings, markers: markers,
                            quality: quality, qualityNotes: notes, suggestedSkinType: suggested,
                            skinScore: min(98, max(40, score)))
    }

    /// Redraw upright (camera photos carry an EXIF rotation) and scale down.
    /// Camera photos can come out sideways (orientation metadata from the front camera).
    /// Turns the image a quarter at a time until the face stands upright; most photos pass on the first try.
    static func uprightFace(_ image: UIImage) -> UIImage {
        var best: (image: UIImage, roll: Double)?
        for quarterTurns in 0..<4 {
            let candidate = quarterTurns == 0 ? image : rotated(image, quarterTurns: quarterTurns)
            guard let cg = candidate.cgImage else { continue }
            let request = VNDetectFaceRectanglesRequest()
            #if targetEnvironment(simulator)
            request.usesCPUOnly = true
            #endif
            try? VNImageRequestHandler(cgImage: cg, orientation: .up).perform([request])
            guard let face = request.results?.max(by: { $0.boundingBox.width < $1.boundingBox.width }) else { continue }
            let roll = abs(face.roll?.doubleValue ?? 0)
            if roll < 0.5 { return candidate }
            if best == nil || roll < best!.roll { best = (candidate, roll) }
        }
        return best?.image ?? image
    }

    /// The image turned clockwise by 90° steps, drawn at scale 1.
    static func rotated(_ image: UIImage, quarterTurns: Int) -> UIImage {
        let swap = quarterTurns % 2 == 1
        let size = swap ? CGSize(width: image.size.height, height: image.size.width) : image.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            let c = context.cgContext
            c.translateBy(x: size.width / 2, y: size.height / 2)
            c.rotate(by: CGFloat(quarterTurns) * .pi / 2)
            image.draw(in: CGRect(x: -image.size.width / 2, y: -image.size.height / 2,
                                  width: image.size.width, height: image.size.height))
        }
    }

    static func normalized(_ image: UIImage, maxSide: CGFloat) -> UIImage? {
        guard image.size.width > 0, image.size.height > 0 else { return nil }
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: (image.size.width * scale).rounded(), height: (image.size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

/// A square image in CIE Lab, for measuring colour the way the eye sees it.
struct LabBitmap {
    let side: Int
    var L: [Float]
    var A: [Float]
    var B: [Float]

    init?(cgImage: CGImage, side: Int) {
        self.side = side
        var rgba = [UInt8](repeating: 0, count: side * side * 4)
        let drawn: Bool = rgba.withUnsafeMutableBytes { raw in
            guard let ctx = CGContext(data: raw.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.interpolationQuality = .high
            ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return nil }

        var lin = [Float](repeating: 0, count: 256)
        for i in 0..<256 {
            let c = Float(i) / 255
            lin[i] = c <= 0.04045 ? c / 12.92 : powf((c + 0.055) / 1.055, 2.4)
        }
        func f(_ t: Float) -> Float { t > 0.008856 ? cbrtf(t) : 7.787 * t + 16 / 116 }

        let count = side * side
        L = [Float](repeating: 0, count: count)
        A = [Float](repeating: 0, count: count)
        B = [Float](repeating: 0, count: count)
        for i in 0..<count {
            let r = lin[Int(rgba[i * 4])], g = lin[Int(rgba[i * 4 + 1])], b = lin[Int(rgba[i * 4 + 2])]
            let x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
            let y = 0.2126 * r + 0.7152 * g + 0.0722 * b
            let z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
            let fx = f(x), fy = f(y), fz = f(z)
            L[i] = 116 * fy - 16
            A[i] = 500 * (fx - fy)
            B[i] = 200 * (fy - fz)
        }
    }

    func chroma(_ i: Int) -> Float { (A[i] * A[i] + B[i] * B[i]).squareRoot() }

    /// Pixel indices inside a normalized rect, skipping very dark pixels (hair, shadows).
    func pixels(in rect: CGRect) -> [Int] {
        let r = rect.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        guard !r.isNull, r.width > 0, r.height > 0 else { return [] }
        let x0 = Int(r.minX * CGFloat(side)), x1 = min(side - 1, Int(r.maxX * CGFloat(side)))
        let y0 = Int(r.minY * CGFloat(side)), y1 = min(side - 1, Int(r.maxY * CGFloat(side)))
        guard x1 > x0, y1 > y0 else { return [] }
        var out: [Int] = []
        out.reserveCapacity((x1 - x0 + 1) * (y1 - y0 + 1))
        for y in y0...y1 {
            for x in x0...x1 {
                let i = y * side + x
                if L[i] > 15 { out.append(i) }
            }
        }
        return out
    }

    func median(_ values: [Float]) -> Float {
        guard !values.isEmpty else { return 0 }
        return values.sorted()[values.count / 2]
    }

    /// Mean absolute Laplacian of lightness: how much fine detail (pores, texture, sharpness) there is.
    func laplacian(_ idx: [Int]) -> Double {
        var sum: Float = 0
        var n = 0
        for i in idx {
            let x = i % side, y = i / side
            guard x > 0, y > 0, x < side - 1, y < side - 1 else { continue }
            let v = 4 * L[i] - L[i - 1] - L[i + 1] - L[i - side] - L[i + side]
            sum += abs(v)
            n += 1
        }
        return n == 0 ? 0 : Double(sum) / Double(n)
    }
}
