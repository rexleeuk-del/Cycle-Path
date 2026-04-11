import SwiftUI
import Charts

struct AnalyticsView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    headerSection

                    powerCurveSection

                    zoneDistributionSection

                    HStack(spacing: 12) {
                        efSection
                        ftpHistorySection
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Analytics")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Performance Analytics")
                .font(.title2.bold())
            Text("Power, zone distribution, efficiency, and fitness trends")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    // MARK: - Power Duration Curve

    private var powerCurveSection: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Power Duration Curve")
                    .font(.subheadline.bold())
                Text("Best average power held for each duration")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Chart {
                    ForEach(MockData.powerCurveData) { point in
                        LineMark(
                            x: .value("Duration", point.label),
                            y: .value("Watts", point.bestAllTime)
                        )
                        .foregroundStyle(AppColors.ctlBlue)
                        .interpolationMethod(.catmullRom)
                        .symbol(Circle().strokeBorder(lineWidth: 1.5))

                        LineMark(
                            x: .value("Duration", point.label),
                            y: .value("Watts", point.bestLast90Days)
                        )
                        .foregroundStyle(AppColors.accent)
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        .symbol(Circle().strokeBorder(lineWidth: 1.5))
                    }
                }
                .frame(height: 200)
                .chartYAxisLabel("Watts")
                .chartLegend(position: .bottom) {
                    HStack(spacing: 16) {
                        Label("All-time", systemImage: "line.diagonal")
                            .font(.caption2)
                            .foregroundStyle(AppColors.ctlBlue)
                        Label("Last 90 days", systemImage: "line.diagonal")
                            .font(.caption2)
                            .foregroundStyle(AppColors.accent)
                    }
                }
            }
        }
    }

    // MARK: - Zone Distribution

    private var zoneDistributionSection: some View {
        CardView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Training Zone Distribution")
                    .font(.subheadline.bold())
                Text("Z1/Z2 should dominate (80%+) for polarised training")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                Chart {
                    ForEach(MockData.zoneWeekData) { week in
                        BarMark(x: .value("Week", week.weekLabel), y: .value("Hours", week.z1Hours))
                            .foregroundStyle(AppColors.zone1)
                        BarMark(x: .value("Week", week.weekLabel), y: .value("Hours", week.z2Hours))
                            .foregroundStyle(AppColors.zone2)
                        BarMark(x: .value("Week", week.weekLabel), y: .value("Hours", week.z3Hours))
                            .foregroundStyle(AppColors.zone3)
                        BarMark(x: .value("Week", week.weekLabel), y: .value("Hours", week.z4Hours))
                            .foregroundStyle(AppColors.zone4)
                        BarMark(x: .value("Week", week.weekLabel), y: .value("Hours", week.z5Hours))
                            .foregroundStyle(AppColors.zone5)
                    }
                }
                .frame(height: 180)
                .chartYAxisLabel("Hours")
                .chartLegend(position: .bottom) {
                    HStack(spacing: 8) {
                        ForEach(1...5, id: \.self) { z in
                            HStack(spacing: 2) {
                                Circle().fill(AppColors.zoneColor(z)).frame(width: 6, height: 6)
                                Text("Z\(z)").font(.caption2)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Efficiency Factor

    private var efSection: some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                Text("Efficiency Factor")
                    .font(.caption.bold())
                Text("NP / Heart Rate")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                // Placeholder trend
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 40))
                    .foregroundStyle(AppColors.accent.opacity(0.5))
                    .frame(maxWidth: .infinity, minHeight: 80)

                Text("Rising = improving aerobic fitness")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - FTP History

    private var ftpHistorySection: some View {
        CardView {
            VStack(alignment: .leading, spacing: 8) {
                Text("FTP History")
                    .font(.caption.bold())
                Text("Estimated from 20-min efforts")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                // Placeholder trend
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 40))
                    .foregroundStyle(AppColors.ctlBlue.opacity(0.5))
                    .frame(maxWidth: .infinity, minHeight: 80)

                HStack {
                    Text("Current FTP")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(MockData.ftp)W")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(AppColors.accent)
                }
            }
        }
    }
}

#Preview {
    AnalyticsView()
}
