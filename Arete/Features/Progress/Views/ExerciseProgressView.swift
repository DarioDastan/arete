import SwiftUI
import Charts

/// One exercise's progress: a big current value, a monochrome trend chart with
/// editorial range tabs, session history with overload badges, and 1RM/session
/// stats.
struct ExerciseProgressView: View {
    @State private var vm: ExerciseProgressViewModel

    init(userId: UUID, exercise: LoggedExercise) {
        _vm = State(initialValue: ExerciseProgressViewModel(userId: userId, exercise: exercise))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                header
                chartSection
                HairlineRule()
                historySection
                statsRow
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .task { if !vm.hasLoaded { await vm.load() } }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Kicker(text: vm.exercise.type.label)
                Text(vm.exercise.name)
                    .font(AppFont.editorial(30))
                    .foregroundStyle(AppColors.textHigh)
                    .displayTracking(30)
                    .lineLimit(2)
            }
            Spacer(minLength: 12)
            if let current = vm.currentValueLabel {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(current)
                        .font(AppFont.stat(24)).monospacedDigit()
                        .foregroundStyle(AppColors.textHigh)
                    Kicker(text: "Current")
                }
            }
        }
    }

    // MARK: - Chart

    @ViewBuilder
    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                if vm.supportsMetricToggle {
                    metricTabs
                } else {
                    Kicker(text: vm.metricLabel)
                }
                Spacer()
                RangeTabs(selection: $vm.range)
            }
            let points = vm.pointsInRange
            if points.count < 2 {
                Text(points.isEmpty ? "No sessions in this range."
                                    : "Log this exercise again to see a trend.")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColors.textLow)
                    .frame(maxWidth: .infinity, minHeight: 160, alignment: .center)
            } else {
                chart(points)
            }
        }
    }

    /// Weight / Reps toggle, in the same editorial style as RangeTabs.
    private var metricTabs: some View {
        HStack(spacing: 14) {
            ForEach(ExerciseChartMetric.allCases) { metric in
                Button {
                    withAnimation(AppMotion.press) { vm.metric = metric }
                } label: {
                    Text(metric.rawValue.uppercased())
                        .font(AppFont.custom(12, vm.metric == metric ? .bold : .medium))
                        .tracking(1)
                        .foregroundStyle(vm.metric == metric ? AppColors.textHigh : AppColors.textLow)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func chart(_ points: [ExercisePerformance]) -> some View {
        Chart(points) { p in
            AreaMark(x: .value("Date", p.date), y: .value(vm.metricLabel, vm.chartValue(p)))
                .foregroundStyle(.linearGradient(colors: [AppColors.accentSoft.opacity(0.16), .clear],
                                                 startPoint: .top, endPoint: .bottom))
                .interpolationMethod(.monotone)
            LineMark(x: .value("Date", p.date), y: .value(vm.metricLabel, vm.chartValue(p)))
                .foregroundStyle(AppColors.accentSoft)
                .lineStyle(StrokeStyle(lineWidth: 2))
                .interpolationMethod(.monotone)
            PointMark(x: .value("Date", p.date), y: .value(vm.metricLabel, vm.chartValue(p)))
                .foregroundStyle(AppColors.accentSoft)
                .symbolSize(24)
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxis {
            AxisMarks(preset: .aligned) { _ in
                AxisGridLine().foregroundStyle(AppColors.hairline)
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .foregroundStyle(AppColors.textLow).font(AppFont.sora(11))
            }
        }
        .chartYAxis {
            AxisMarks { _ in
                AxisGridLine().foregroundStyle(AppColors.hairline)
                AxisValueLabel().foregroundStyle(AppColors.textLow).font(AppFont.sora(11))
            }
        }
        .frame(height: 190)
    }

    // MARK: - History

    @ViewBuilder
    private var historySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Kicker(text: "Session History")
            let history = vm.historyInRange
            if history.isEmpty {
                Text("No sessions in this range.")
                    .font(AppFont.body(14)).foregroundStyle(AppColors.textLow)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(history.enumerated()), id: \.element.id) { i, p in
                        if i > 0 { HairlineRule() }
                        historyRow(p)
                    }
                }
            }
        }
    }

    private func historyRow(_ p: ExercisePerformance) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(Self.rowDate.string(from: p.date))
                    .font(AppFont.heading(15))
                    .foregroundStyle(AppColors.textHigh)
                Text(vm.summary(p))
                    .font(AppFont.caption(12))
                    .foregroundStyle(AppColors.textLow)
            }
            Spacer(minLength: 8)
            if let badge = vm.badge(p) {
                StatBadge(text: badge, filled: badge != "Maintained")
            }
        }
        .padding(.vertical, 13)
    }

    // MARK: - Stats

    private var statsRow: some View {
        HStack(spacing: 12) {
            if let orm = vm.estimated1RMLabel {
                statBlock(orm, "Estimated 1RM")
            }
            statBlock("\(vm.sessionCount)", "Sessions")
        }
    }

    private func statBlock(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(AppFont.stat(22)).monospacedDigit()
                .foregroundStyle(AppColors.textHigh)
            Kicker(text: label)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
    }

    static let rowDate: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d MMM yyyy"; return f
    }()
}
