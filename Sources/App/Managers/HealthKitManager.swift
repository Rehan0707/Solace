import HealthKit


class HealthKitManager {
    static let shared = HealthKitManager()
    private let healthStore = HKHealthStore()
    
    private init() {}
    
    func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        
        // Safety check: Ensure usage descriptions exist to prevent crash
        guard Bundle.main.object(forInfoDictionaryKey: "NSHealthShareUsageDescription") != nil,
              Bundle.main.object(forInfoDictionaryKey: "NSHealthUpdateUsageDescription") != nil else {
            print("⚠️ HealthKit usage descriptions missing in Info.plist. Skipping authorization request.")
            return
        }
        
        let waterType = HKObjectType.quantityType(forIdentifier: .dietaryWater)!
        
        healthStore.requestAuthorization(toShare: [waterType], read: [waterType]) { success, error in
            if let error = error {
                print("DEBUG: HealthKit Auth Error: \(error.localizedDescription)")
            }
        }
    }
    
    func logWater(milliliters: Int) {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        
        let waterType = HKQuantityType.quantityType(forIdentifier: .dietaryWater)!
        let waterQuantity = HKQuantity(unit: HKUnit.literUnit(with: .milli), doubleValue: Double(milliliters))
        
        let sample = HKQuantitySample(type: waterType, quantity: waterQuantity, start: Date(), end: Date())
        
        healthStore.save(sample) { success, error in
            if let error = error {
                print("DEBUG: Error saving to HealthKit: \(error.localizedDescription)")
            }
        }
    }
}
