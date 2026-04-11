import SwiftUI

struct CalendarView: View {
    @State private var selectedDate = Date()
    @State private var currentMonth = Date()

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible()), count: 7)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerSection

                    // Month navigation
                    monthNavigator

                    // Day headers
                    dayHeaders

                    // Calendar grid
                    calendarGrid

                    // Selected day detail
                    if let sessions = sessionsForDate(selectedDate), !sessions.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(selectedDate, style: .date)
                                .font(.subheadline.bold())
                            ForEach(sessions) { session in
                                CardView {
                                    NextWorkoutCardView(session: session)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Calendar")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Training Calendar")
                .font(.title2.bold())
            Text("Past rides from Strava · Future sessions from your training plan")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var monthNavigator: some View {
        HStack {
            Button {
                currentMonth = calendar.date(byAdding: .month, value: -1, to: currentMonth) ?? currentMonth
            } label: {
                Image(systemName: "chevron.left")
            }

            Spacer()

            Text(currentMonth, format: .dateTime.month(.wide).year())
                .font(.headline)

            Spacer()

            Button {
                currentMonth = calendar.date(byAdding: .month, value: 1, to: currentMonth) ?? currentMonth
            } label: {
                Image(systemName: "chevron.right")
            }
        }
        .padding(.horizontal, 8)
    }

    private var dayHeaders: some View {
        LazyVGrid(columns: columns, spacing: 0) {
            ForEach(["S", "M", "T", "W", "T", "F", "S"], id: \.self) { day in
                Text(day)
                    .font(.caption2.bold())
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private var calendarGrid: some View {
        let days = daysInMonth()
        return LazyVGrid(columns: columns, spacing: 4) {
            ForEach(days, id: \.self) { date in
                if let date = date {
                    calendarDay(date)
                        .onTapGesture { selectedDate = date }
                } else {
                    Color.clear.frame(height: 44)
                }
            }
        }
    }

    private func calendarDay(_ date: Date) -> some View {
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = calendar.isDateInToday(date)
        let hasSessions = sessionsForDate(date) != nil

        return VStack(spacing: 2) {
            Text("\(calendar.component(.day, from: date))")
                .font(.subheadline.monospacedDigit())
                .fontWeight(isToday ? .bold : .regular)

            if hasSessions {
                Circle()
                    .fill(AppColors.accent)
                    .frame(width: 4, height: 4)
            } else {
                Circle()
                    .fill(Color.clear)
                    .frame(width: 4, height: 4)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? AppColors.accent.opacity(0.15) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(isToday ? AppColors.accent : Color.clear, lineWidth: 1)
        )
    }

    // MARK: - Helpers

    private func daysInMonth() -> [Date?] {
        guard let range = calendar.range(of: .day, in: .month, for: currentMonth),
              let firstDay = calendar.date(from: calendar.dateComponents([.year, .month], from: currentMonth))
        else { return [] }

        let weekday = calendar.component(.weekday, from: firstDay)
        var days: [Date?] = Array(repeating: nil, count: weekday - 1)

        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: firstDay) {
                days.append(date)
            }
        }
        return days
    }

    private func sessionsForDate(_ date: Date) -> [TrainingSession]? {
        let dayOfWeek = calendar.component(.weekday, from: date) - 1 // 0-indexed
        let sessions = MockData.trainingPlan.weeks
            .flatMap { $0.sessions }
            .filter { $0.dayOfWeek == dayOfWeek }

        return sessions.isEmpty ? nil : sessions
    }
}

#Preview {
    CalendarView()
}
