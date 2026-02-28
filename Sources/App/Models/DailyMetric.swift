import Foundation
import SwiftData

@Model
final class DailyMetric {
    @Attribute(.unique) var date: Date
    var sunlightMinutes: Int
    var mlConsumed: Int
    var dailyGoalMl: Int
    
    init(date: Date = Calendar.current.startOfDay(for: Date()), 
         sunlightMinutes: Int = 0, 
         mlConsumed: Int = 0, 
         dailyGoalMl: Int = 2000) {
        self.date = date
        self.sunlightMinutes = sunlightMinutes
        self.mlConsumed = mlConsumed
        self.dailyGoalMl = dailyGoalMl
    }
}
