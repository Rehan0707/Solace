import SwiftUI
import Combine
import Foundation

final class NavigationManager: NSObject, ObservableObject {
    @Published var selectedTab: Int = 0 
    
    static let shared = NavigationManager()
    
    override private init() {
        super.init()
    }
    
    func switchToSummary() {
        withAnimation {
            selectedTab = 2
        }
    }
}
