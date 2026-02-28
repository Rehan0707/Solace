
import SwiftUI

struct RootView: View {

    // MARK: - App-wide Managers
    @EnvironmentObject private var hydrationManager: HydrationManager
    @EnvironmentObject private var sunExposureManager: SunExposureManager
    @EnvironmentObject private var navManager: NavigationManager

    @Environment(\.scenePhase) private var scenePhase

    // MARK: - Navigation
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var hasSeenWelcomeThisSession = false

    var body: some View {
        ZStack {
            // Full-screen persistent background
            TimeAwareBackground()
                .ignoresSafeArea()

            if !hasSeenWelcomeThisSession {
                WelcomeView {
                    withAnimation(.easeInOut) {
                        hasSeenWelcomeThisSession = true
                    }
                }
            } else if !hasCompletedOnboarding {
                OnboardingView {
                    withAnimation(.easeInOut) {
                        hasCompletedOnboarding = true
                    }
                }
            } else {
                MainFlowView()
                    .environmentObject(sunExposureManager)
                    .environmentObject(hydrationManager)
                    .environmentObject(navManager)
            }
        }
    }
}

// MARK: - Main App Flow (After Welcome)
private struct MainFlowView: View {
    @EnvironmentObject private var navManager: NavigationManager

    var body: some View {
        TabView(selection: $navManager.selectedTab) {
            SunSessionView(
                onSessionComplete: {}
            )
                .tag(0)
                .tabItem {
                    Label("Sun", systemImage: "sun.max.fill")
                }

            HydrationView()
                .tag(1)
                .tabItem {
                    Label("Hydration", systemImage: "drop.fill")
                }

            DailySummaryView()
                .tag(2)
                .tabItem {
                    Label("Summary", systemImage: "leaf.fill")
                }

            SleepInsightView()
                .tag(3)
                .tabItem {
                    Label("Sleep", systemImage: "moon.stars.fill")
                }
        }
        // iPadOS 18 Specific: Hide the floating tab bar background to prevent white bars
        .toolbarBackground(.hidden, for: .tabBar)
        .scrollContentBackground(.hidden)
    }
}
