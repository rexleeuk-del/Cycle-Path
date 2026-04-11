import SwiftUI
import Charts

struct PMCChartView: View {
    let data: [PMCPoint]

    private let fitnessColor = AppColors.accent          // #00c896
    private let fatigueColor = Color(hex: "f87171")       // soft red matching zone5
    private let formLineColor = Color.secondary

    @State private var selectedDate: Date?

    private var currentFitness: Double { data.last?.ctl ?? 0 }
    private var currentFatigue: Double { data.last?.atl ?? 0 }
    private var currentForm: Double { data.last?.tsb ?? 0 }

    private var selectedPoint: PMCPoint? {
        guard let selectedDate else { return nil }
        return data.min(by: {
            abs($0.date.timeIntervalSince(selectedDate)) < abs($1.date.timeIntervalSince(selectedDate))
        })
    }

    private var dateRange: String {
        guard let first = data.first, let last = data.last else { return "" }
        let weeks = Calendar.current.dateComponents([.weekOfYear], from: first.date, to: last.date).weekOfYear ?? 0
        let days = Calendar.current.dateComponents([.day], from: first.date, to: last.date).day ?? 0
        return "\(weeks) weeks \(days % 7) days"
    }

    // Auto-scale: tight bounds around actual fitness/fatigue values
    private var loadYRange: ClosedRange<Double> {
        let allValues = data.flatMap { [$0.ctl, $0.atl] }
        let minVal = (allValues.min() ?? 0)
        let maxVal = (allValues.max() ?? 50)
        let niceMin = max(0, floor(minVal / 5) * 5 - 5)
        let niceMax = ceil(maxVal / 5) * 5 + 5
        return niceMin...niceMax
    }

    // Fixed range for form chart so zone labels always align with colored bands
    private let formYRange: ClosedRange<Double> = -25...25

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Period + tooltip
            HStack {
                Text(dateRange)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                if let pt = selectedPoint {
                    selectedTooltip(pt)
                }
            }
            .padding(.bottom, 8)

            // Top chart + right-side values
            HStack(alignment: .bottom, spacing: 6) {
                trainingLoadChart
                    .frame(height: 160)

                // Latest values column
                VStack(alignment: .trailing, spacing: 4) {
                    Spacer()
                    Text("Fitness")
                        .font(.system(size: 7))
                        .foregroundStyle(.secondary)
                    Text("\(Int(currentFitness))")
                        .font(.caption2.bold().monospacedDigit())
                        .foregroundStyle(fitnessColor)
                    Text("Fatigue")
                        .font(.system(size: 7))
                        .foregroundStyle(.secondary)
                    Text("\(Int(currentFatigue))")
                        .font(.caption2.bold().monospacedDigit())
                        .foregroundStyle(fatigueColor)
                    Text("Form")
                        .font(.system(size: 7))
                        .foregroundStyle(.secondary)
                    Text(String(format: "%+.0f", currentForm))
                        .font(.caption2.bold().monospacedDigit())
                        .foregroundStyle(formLineColor)
                }
                .frame(width: 52)
            }

            Divider()
                .padding(.vertical, 4)

            // Bottom chart + right-side zone labels
            HStack(alignment: .top, spacing: 6) {
                formChart
                    .frame(height: 100)

                formZoneLabelsColumn
                    .frame(width: 52)
                    .padding(.bottom, 20) // account for X-axis labels height
                    .frame(height: 100, alignment: .top)
            }

            currentValuesRow
                .padding(.top, 8)

            explanationText
                .padding(.top, 10)
        }
    }

    // MARK: - Tooltip

    private func selectedTooltip(_ pt: PMCPoint) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(pt.date, format: .dateTime.month(.abbreviated).day())
                .font(.caption2.bold())
            HStack(spacing: 8) {
                HStack(spacing: 3) {
                    Circle().fill(fitnessColor).frame(width: 5, height: 5)
                    Text("\(Int(pt.ctl))")
                        .font(.caption2.bold().monospacedDigit())
                        .foregroundStyle(fitnessColor)
                }
                HStack(spacing: 3) {
                    Circle().fill(fatigueColor).frame(width: 5, height: 5)
                    Text("\(Int(pt.atl))")
                        .font(.caption2.bold().monospacedDigit())
                        .foregroundStyle(fatigueColor)
                }
                HStack(spacing: 3) {
                    Circle().fill(formLineColor).frame(width: 5, height: 5)
                    Text(String(format: "%+.0f", pt.tsb))
                        .font(.caption2.bold().monospacedDigit())
                        .foregroundStyle(formLineColor)
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 6))
    }

    // MARK: - Training Load Chart (top)

    private var trainingLoadChart: some View {
        Chart {
            ForEach(data) { point in
                LineMark(
                    x: .value("Date", point.date),
                    y: .value("Fitness", point.ctl),
                    series: .value("Series", "Fitness")
                )
                .foregroundStyle(fitnessColor)
                .lineStyle(StrokeStyle(lineWidth: 2))
                .interpolationMethod(.catmullRom)

                LineMark(
                    x: .value("Date", point.date),
                    y: .value("Fatigue", point.atl),
                    series: .value("Series", "Fatigue")
                )
                .foregroundStyle(fatigueColor)
                .lineStyle(StrokeStyle(lineWidth: 2))
                .interpolationMethod(.catmullRom)
            }

            // Selection rule
            if let selectedDate {
                RuleMark(x: .value("Selected", selectedDate))
                    .foregroundStyle(.secondary.opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
        }
        .chartYScale(domain: loadYRange)
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.3, dash: [3, 3]))
                AxisValueLabel {
                    if let v = value.as(Double.self) {
                        Text("\(Int(v))")
                            .font(.caption2.monospacedDigit())
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 14)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.3, dash: [3, 3]))
                AxisValueLabel {
                    EmptyView()
                }
            }
        }
        .chartXSelection(value: $selectedDate)
        .chartLegend(.hidden)
    }

    // MARK: - Form Chart (bottom) — grey line + colored zones

    private var formChart: some View {
        Chart {
            // Zone background bands
            RectangleMark(yStart: .value("", 15), yEnd: .value("", 25))
                .foregroundStyle(Color(hex: "93c5fd").opacity(0.2))
            RectangleMark(yStart: .value("", 5), yEnd: .value("", 15))
                .foregroundStyle(Color(hex: "86efac").opacity(0.25))
            RectangleMark(yStart: .value("", -5), yEnd: .value("", 5))
                .foregroundStyle(Color.secondary.opacity(0.08))
            RectangleMark(yStart: .value("", -15), yEnd: .value("", -5))
                .foregroundStyle(Color(hex: "fbbf24").opacity(0.2))
            RectangleMark(yStart: .value("", -25), yEnd: .value("", -15))
                .foregroundStyle(Color(hex: "f87171").opacity(0.15))

            // Form as grey line
            ForEach(data) { point in
                LineMark(
                    x: .value("Date", point.date),
                    y: .value("Form", point.tsb)
                )
                .foregroundStyle(formLineColor.opacity(0.6))
                .lineStyle(StrokeStyle(lineWidth: 1.5))
                .interpolationMethod(.catmullRom)
            }

            // Zero reference
            RuleMark(y: .value("Zero", 0))
                .foregroundStyle(.secondary.opacity(0.3))
                .lineStyle(StrokeStyle(lineWidth: 0.5, dash: [4, 4]))

            // Selection rule
            if let selectedDate {
                RuleMark(x: .value("Selected", selectedDate))
                    .foregroundStyle(.secondary.opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
        }
        .chartYScale(domain: formYRange)
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.3, dash: [3, 3]))
                AxisValueLabel {
                    if let v = value.as(Double.self) {
                        Text("\(Int(v))")
                            .font(.caption2.monospacedDigit())
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 14)) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.3, dash: [3, 3]))
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .font(.caption2)
            }
        }
        .chartXSelection(value: $selectedDate)
        .chartLegend(.hidden)
    }

    // Zone labels column positioned outside chart, aligned to zone bands
    private var formZoneLabelsColumn: some View {
        // 5 zones evenly spaced to match the chart's zone bands
        VStack(spacing: 0) {
            zoneSideLabel("Transition", color: Color(hex: "93c5fd"))
            zoneSideLabel("Fresh", color: Color(hex: "86efac"))
            zoneSideLabel("Grey Zone", color: .secondary)
            zoneSideLabel("Optimal", color: Color(hex: "fbbf24"))
            zoneSideLabel("High Risk", color: Color(hex: "f87171"))
        }
    }

    private func zoneSideLabel(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 7, weight: .semibold))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    // MARK: - Current Values

    private var currentValuesRow: some View {
        HStack(spacing: 16) {
            metricPill(label: "Fitness", value: "\(Int(currentFitness))", color: fitnessColor)
            metricPill(label: "Fatigue", value: "\(Int(currentFatigue))", color: fatigueColor)
            metricPill(label: "Form", value: String(format: "%+.0f", currentForm), color: formLineColor)

            Spacer()

            Text(formZoneLabel)
                .font(.caption2.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(formZoneColor.opacity(0.15))
                .foregroundStyle(formZoneColor)
                .clipShape(Capsule())
        }
    }

    private func metricPill(label: String, value: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.bold().monospacedDigit())
                .foregroundStyle(color)
        }
    }

    private var formZoneColor: Color {
        if currentForm > 15 { return Color(hex: "93c5fd") }
        if currentForm > 5 { return Color(hex: "22c55e") }
        if currentForm > -5 { return .secondary }
        if currentForm > -15 { return Color(hex: "f59e0b") }
        return Color(hex: "ef4444")
    }

    private var formZoneLabel: String {
        if currentForm > 15 { return "Transition" }
        if currentForm > 5 { return "Fresh" }
        if currentForm > -5 { return "Grey Zone" }
        if currentForm > -15 { return "Optimal" }
        return "High Risk"
    }

    // MARK: - Explanation

    private var explanationText: some View {
        VStack(alignment: .leading, spacing: 6) {
            explanationItem(
                label: "Fitness",
                color: fitnessColor,
                text: "Your rolling 42-day average of training load. Goes up with consistent training, goes down with rest."
            )
            explanationItem(
                label: "Fatigue",
                color: fatigueColor,
                text: "7-day average of training load, combining duration and intensity."
            )
            explanationItem(
                label: "Form",
                color: formLineColor,
                text: "Fitness minus fatigue."
            )

            Text("To get fitter, keep fatigue above fitness. When form is in the optimal zone, you are ready to race. Avoid the high risk zone.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(.top, 2)
        }
    }

    private func explanationItem(label: String, color: Color, text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
                .padding(.top, 4)
            (Text(label).bold().foregroundColor(color) + Text(" — \(text)").foregroundColor(.secondary))
                .font(.caption2)
        }
    }
}

#Preview {
    CardView {
        PMCChartView(data: MockData.pmcData)
    }
    .padding()
}
