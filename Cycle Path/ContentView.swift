import SwiftUI

struct ContentView: View {
    @Environment(UserProfileStore.self) private var profile
    @State private var selectedTab = 0

    var body: some View {
        if profile.hasCompletedOnboarding {
            TabView(selection: $selectedTab) {
                DashboardView()
                    .tabItem {
                        Image(systemName: selectedTab == 0 ? "house.fill" : "house")
                        Text("Home")
                    }
                    .tag(0)

                CalendarView()
                    .tabItem {
                        Image(systemName: selectedTab == 1 ? "calendar.circle.fill" : "calendar")
                        Text("Calendar")
                    }
                    .tag(1)

                PlanView()
                    .tabItem {
                        Image(systemName: selectedTab == 2 ? "checkmark.circle.fill" : "checkmark.circle")
                        Text("Plan")
                    }
                    .tag(2)

                AnalyticsView()
                    .tabItem {
                        Image(systemName: selectedTab == 3 ? "chart.bar.fill" : "chart.bar")
                        Text("Analytics")
                    }
                    .tag(3)

                ProfileView()
                    .tabItem {
                        Image(systemName: selectedTab == 4 ? "person.fill" : "person")
                        Text("Profile")
                    }
                    .tag(4)
            }
            .tint(AppColors.accent)
        } else {
            OnboardingView()
        }
    }
}

#Preview {
    ContentView()
        .environment(UserProfileStore())
}
