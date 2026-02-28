import Foundation
import CoreMotion
import Combine

class MotionManager: ObservableObject {
    private let motionManager = CMMotionManager()
    
    @Published var roll: Double = 0.0 // Tilt left/right
    @Published var pitch: Double = 0.0 // Tilt forward/backward
    
    init() {
        motionManager.deviceMotionUpdateInterval = 1/15
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
            guard let motion = motion else { return }
            
            // Apply a low-pass filter to smooth the motion
            let filter = 0.1
            self?.roll = (motion.attitude.roll * filter) + (self?.roll ?? 0.0) * (1.0 - filter)
            self?.pitch = (motion.attitude.pitch * filter) + (self?.pitch ?? 0.0) * (1.0 - filter)
        }
    }
    
    deinit {
        motionManager.stopDeviceMotionUpdates()
    }
}
