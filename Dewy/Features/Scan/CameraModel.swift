import SwiftUI
import AVFoundation
import Vision

/// Front camera with live quality checks: one face, straight, centred, at the right distance, in even light.
/// The checks guide the person and turn the frame green; the shutter works either way.
@Observable
final class CameraModel: NSObject {
    enum Status: Equatable {
        case starting
        case noCamera
        case denied
        case issue(String)
        case ready

        var message: String {
            switch self {
            case .starting: "מפעילים את המצלמה..."
            case .noCamera: "אין מצלמה במכשיר הזה"
            case .denied: "אין גישה למצלמה"
            case .issue(let text): text
            case .ready: "מצוין, אפשר לצלם"
            }
        }
    }

    var status: Status = .starting

    @ObservationIgnored let session = AVCaptureSession()
    @ObservationIgnored private let videoOutput = AVCaptureVideoDataOutput()
    @ObservationIgnored private let photoOutput = AVCapturePhotoOutput()
    @ObservationIgnored private let queue = DispatchQueue(label: "dewy.camera")
    @ObservationIgnored private var frameCount = 0
    @ObservationIgnored private var photoContinuation: CheckedContinuation<UIImage?, Never>?

    func start() async {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else {
            status = .noCamera
            return
        }
        var granted = AVCaptureDevice.authorizationStatus(for: .video) == .authorized
        if AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
            granted = await AVCaptureDevice.requestAccess(for: .video)
        }
        guard granted else {
            status = .denied
            return
        }
        queue.async { [self] in
            configure(device)
            if !session.isRunning { session.startRunning() }
        }
    }

    func stop() {
        queue.async { [session] in
            if session.isRunning { session.stopRunning() }
        }
    }

    private func configure(_ device: AVCaptureDevice) {
        guard session.inputs.isEmpty else { return }
        session.beginConfiguration()
        session.sessionPreset = .photo
        if let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) {
            session.addInput(input)
        }
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(videoOutput) { session.addOutput(videoOutput) }
        if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }
        if let connection = videoOutput.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90   // portrait buffers, so face checks match what the user sees
        }
        session.commitConfiguration()
    }

    func capture() async -> UIImage? {
        await withCheckedContinuation { continuation in
            photoContinuation = continuation
            queue.async { [self] in
                if let connection = photoOutput.connection(with: .video), connection.isVideoRotationAngleSupported(90) {
                    connection.videoRotationAngle = 90
                }
                photoOutput.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
            }
        }
    }

    // MARK: Live checks

    fileprivate func evaluate(_ pixel: CVPixelBuffer) -> Status {
        let request = VNDetectFaceRectanglesRequest()
        #if targetEnvironment(simulator)
        request.usesCPUOnly = true
        #endif
        try? VNImageRequestHandler(cvPixelBuffer: pixel, orientation: .up).perform([request])
        let faces = (request.results ?? []).filter { $0.boundingBox.width > 0.1 }
        guard let face = faces.max(by: { $0.boundingBox.width < $1.boundingBox.width }) else {
            return .issue("לא רואים פנים. הביטי ישר למצלמה")
        }
        if faces.count > 1 { return .issue("רק פנים אחד בתמונה") }

        let bb = face.boundingBox
        // Tolerant on purpose: these only decide when the frame turns green.
        if bb.width < 0.3 { return .issue("קרבי את הטלפון לפנים") }
        if bb.width > 0.88 { return .issue("הרחיקי מעט את הטלפון") }
        if abs(bb.midX - 0.5) > 0.2 || abs(bb.midY - 0.5) > 0.22 { return .issue("מרכזי את הפנים בתוך המסגרת") }
        if let yaw = face.yaw?.doubleValue, abs(yaw) > 0.4 { return .issue("הביטי ישר למצלמה") }
        if let roll = face.roll?.doubleValue, abs(roll) > 0.35 { return .issue("ישרי את הראש") }

        let (left, right) = Self.luma(pixel, face: bb)
        let light = (left + right) / 2
        if light < 0.2 { return .issue("חשוך מדי. עמדי מול חלון או מנורה") }
        if light > 0.92 { return .issue("יותר מדי אור. התרחקי מאור ישיר") }
        if abs(left - right) > 0.25 { return .issue("האור לא אחיד. פני אל מקור האור") }
        return .ready
    }

    /// Average brightness of the left and right halves of the face, 0...1.
    private static func luma(_ pixel: CVPixelBuffer, face bb: CGRect) -> (Double, Double) {
        CVPixelBufferLockBaseAddress(pixel, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixel, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(pixel) else { return (0.5, 0.5) }
        let width = CVPixelBufferGetWidth(pixel), height = CVPixelBufferGetHeight(pixel)
        let rowBytes = CVPixelBufferGetBytesPerRow(pixel)
        let bytes = base.assumingMemoryBound(to: UInt8.self)

        let x0 = max(0, Int(bb.minX * CGFloat(width))), x1 = min(width - 1, Int(bb.maxX * CGFloat(width)))
        let y0 = max(0, Int((1 - bb.maxY) * CGFloat(height))), y1 = min(height - 1, Int((1 - bb.minY) * CGFloat(height)))
        guard x1 > x0, y1 > y0 else { return (0.5, 0.5) }
        let mid = (x0 + x1) / 2
        var sums = [0.0, 0.0], counts = [0, 0]
        for y in stride(from: y0, to: y1, by: 6) {
            for x in stride(from: x0, to: x1, by: 6) {
                let p = y * rowBytes + x * 4           // BGRA
                let value = 0.114 * Double(bytes[p]) + 0.587 * Double(bytes[p + 1]) + 0.299 * Double(bytes[p + 2])
                let side = x < mid ? 0 : 1
                sums[side] += value / 255
                counts[side] += 1
            }
        }
        return (sums[0] / Double(max(counts[0], 1)), sums[1] / Double(max(counts[1], 1)))
    }
}

extension CameraModel: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        frameCount += 1
        guard frameCount % 6 == 0, let pixel = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let result = evaluate(pixel)
        DispatchQueue.main.async {
            if self.status != result { self.status = result }
        }
    }
}

extension CameraModel: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let image = photo.fileDataRepresentation().flatMap { UIImage(data: $0) }
        DispatchQueue.main.async {
            self.photoContinuation?.resume(returning: image)
            self.photoContinuation = nil
        }
    }
}

/// Live camera preview (mirrored, like a mirror, for the front camera).
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}
}
