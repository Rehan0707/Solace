import Foundation
import AVFoundation
import Combine



enum OutdoorStrength: Equatable {
    case weak
    case moderate
    case strong
}

enum LightState: Equatable {
    case invalid
    case indoor
    case window
    case outdoor(strength: OutdoorStrength)
}



struct MLAssistResult {
    let isOutdoor: Bool
    let probability: Double
}


final class CameraLightAnalyzer: NSObject, ObservableObject {

   
    @Published private(set) var lightState: LightState = .invalid
    @Published private(set) var confidence: Double = 0.0
    @Published private(set) var lightLevel: Double = 0.0
    @Published private(set) var isMeasuring: Bool = false

    // MARK: Camera
    private var session: AVCaptureSession?
    private var output: AVCaptureVideoDataOutput?
    private let queue = DispatchQueue(label: "solace.camera.queue")
    private var device: AVCaptureDevice?

    // MARK: Timing
    private var startTime: Date?
    private var lastPromotionTime: Date?

    // MARK: Sampling
    private var lumaSamples: [Double] = []

    // MARK: Tunables (empirically safe)
    private let minimumRunTime: TimeInterval = 3.0
    private let promotionCooldown: TimeInterval = 1.0
    private let minSamples = 12
    private let maxSamples = 30

    // Luma thresholds (0–1)
    private let nightFloor: Double = 0.04
    private let indoorCeiling: Double = 0.35
    private let weakOutdoorFloor: Double = 0.38 // Slightly higher to reduce false positives
    private let moderateOutdoorFloor: Double = 0.55
    private let strongOutdoorFloor: Double = 0.75

    // Variance thresholds
    private let indoorVarianceCeiling: Double = 0.010
    private let outdoorVarianceFloor: Double = 0.020

    // MARK: Public API

    func start() {
        guard !isMeasuring else { return }
        reset()
        startTime = Date()
        isMeasuring = true
        
        queue.async { [weak self] in
            self?.configureSession()
            self?.session?.startRunning()
        }
    }

    func stop() {
        guard isMeasuring else { return }
        isMeasuring = false
        
        queue.async { [weak self] in
            self?.session?.stopRunning()
        }
    }

    // MARK: Session Setup

    private func configureSession() {
        if session == nil {
            session = AVCaptureSession()
            output = AVCaptureVideoDataOutput()
        }
        
        guard let session = session, let output = output else { return }
        
        session.beginConfiguration()
        session.sessionPreset = .medium

        session.inputs.forEach { session.removeInput($0) }
        session.outputs.forEach { session.removeOutput($0) }

        guard
            let device = AVCaptureDevice.default(for: .video),
            let input = try? AVCaptureDeviceInput(device: device)
        else {
            session.commitConfiguration()
            return
        }

        self.device = device
        session.addInput(input)

        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String:
                kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
        ]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)
        session.addOutput(output)

        session.commitConfiguration()
    }

  

    private func mlAssist(pixelBuffer: CVPixelBuffer) -> MLAssistResult? {
        // Assistant-only placeholder.
        // Return nil if no model is integrated yet.
        return nil
    }


    private var lastFrameTime: Date = .distantPast


    private func process(luma: Double, mlHint: MLAssistResult?) {
        guard let start = startTime else { return }

        // Night / covered camera
        if luma < nightFloor {
            publish(.invalid, confidence: 0.0, level: luma)
            return
        }

        lumaSamples.append(luma)
        if lumaSamples.count > maxSamples { lumaSamples.removeFirst() }
        guard lumaSamples.count >= minSamples else { return }

        let elapsed = Date().timeIntervalSince(start)
        guard elapsed >= minimumRunTime else {
            publish(.invalid, confidence: 0.25, level: luma)
            return
        }

        // Stats
        let sorted = lumaSamples.sorted()
        let median = sorted[sorted.count / 2]
        let mean = lumaSamples.reduce(0, +) / Double(lumaSamples.count)
        let variance = lumaSamples.map { abs($0 - mean) }.reduce(0, +) / Double(lumaSamples.count)

        // Prevent flip-flop
        if let last = lastPromotionTime,
           Date().timeIntervalSince(last) < promotionCooldown {
            return
        }

        let mlOutdoorBoost = (mlHint?.isOutdoor == true && (mlHint?.probability ?? 0) >= 0.7)

        // Hardware metadata check (The "Gold Standard")
        let currentISO = device?.iso ?? 0
        let isHardwareIndoor = currentISO > 250 // Lowered from 300 to catch bright offices/LEDs
        
        var isMetadataOutdoor = false
        if let device = self.device {
            let iso = device.iso
            let duration = CMTimeGetSeconds(device.exposureDuration)
        
            if iso < 120 && duration < (1.0 / 1000.0) {
                isMetadataOutdoor = true
            }
            
         
            if iso <= 60 && duration < (1.0 / 2000.0) {
                 publish(.outdoor(strength: .strong), confidence: 1.0, level: 1.0)
                 return
            }
        }

  
        if median >= strongOutdoorFloor || (isMetadataOutdoor && median >= weakOutdoorFloor) || mlOutdoorBoost {
            let strength: OutdoorStrength
            // If hardware confirms bright light (isMetadataOutdoor), we can be more aggressive.
            // Even 'moderate' luma (0.5) with fast shutter == STRONG light.
            if (median >= strongOutdoorFloor) || (median >= moderateOutdoorFloor && isMetadataOutdoor) {
                strength = .strong
            } else if median >= moderateOutdoorFloor {
                strength = .moderate
            } else {
                strength = .weak
            }
            publish(.outdoor(strength: strength), confidence: 0.95, level: median)
            return
        }
  
        if (median <= indoorCeiling && variance <= indoorVarianceCeiling) || isHardwareIndoor {
            publish(.indoor, confidence: 0.9, level: median)
            return
        }

       
        if (median > indoorCeiling && median < weakOutdoorFloor) || (isMetadataOutdoor && median < weakOutdoorFloor) {
            publish(.window, confidence: 0.85, level: median)
            return
        }

        // 4. AMBIGUOUS Fallback
        publish(.indoor, confidence: 0.5, level: luma)
    }

    // MARK: Publishing

    private func publish(_ state: LightState, confidence: Double, level: Double) {
        DispatchQueue.main.async {
            self.lightState = state
            self.confidence = confidence
            self.lightLevel = level
        }
    }

    private func reset() {
        lumaSamples.removeAll()
        lightState = .invalid
        confidence = 0.0
        lastPromotionTime = nil
        lastFrameTime = .distantPast
    }
}



extension CameraLightAnalyzer: AVCaptureVideoDataOutputSampleBufferDelegate {

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        let now = Date()
        // Throttle to ~10 FPS for smoother "instrument like" feel
        guard isMeasuring, now.timeIntervalSince(lastFrameTime) > 0.1 else { return }
        lastFrameTime = now

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }

        guard let base = CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, 0) else { return }
        let width = CVPixelBufferGetWidthOfPlane(pixelBuffer, 0)
        let height = CVPixelBufferGetHeightOfPlane(pixelBuffer, 0)
        let rowBytes = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, 0)

   
        let sx = width / 4
        let sy = height / 4
        let w  = width / 2
        let h  = height / 2

        var sum = 0.0
        var count = 0
        
        // Subsample every 8th pixel for better accuracy while keeping CPU low
        let step = 8

        for y in stride(from: sy, to: sy + h, by: step) {
            let row = base.advanced(by: y * rowBytes).assumingMemoryBound(to: UInt8.self)
            for x in stride(from: sx, to: sx + w, by: step) {
                sum += Double(row[x])
                count += 1
            }
        }

        let luma = (sum / Double(max(count, 1))) / 255.0
        let mlHint = mlAssist(pixelBuffer: pixelBuffer)
        process(luma: luma, mlHint: mlHint)
    }
}
