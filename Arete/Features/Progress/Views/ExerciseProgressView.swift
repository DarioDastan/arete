import SwiftUI
import Charts

/// One exercise's progress: a trend chart + session history, both filtered by a
/// selectable time range (4W / 3M / 6M / All) and collapsible.
struct ExerciseProgressView: View {
    @State private var vm: ExerciseProgressViewModel
    @State private var showChart = true
    @State private var showHistory = true

    init(userId: UUID, exercise: LoggedExercise) {
        _vm = State(initialValue: ExerciseProgressViewModel(userId: userId, exercise: exercise))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                rangePicker
                chartSection
                historySection
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .task { if !vm.hasLoaded { await vm.load() } }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(vm.exercise.name)
                .font(AppFont.display(30))
                .foregroundStyle(AppColors.textHigh)
                .lineLimit(2)
            Text(vm.metricLabel)
                .font(AppFont.body(14))
                .foregroundStyle(AppColors.textLow)
        }
    }

    private var rangePicker: some View {
        Picker("Range", selection: $vm.range) {
            ForEach(ProgressRange.allCases) { range in
                Text(range.rawValue).tag(range)
            }
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Chart

    @ViewBuilder
    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader("Trend", isOpen: showChart) { showChart.toggle() }
            if showChart {
                let points = vm.pointsInRange
                if points.count < 2 {
                    Text(points.isEmpty
                         ? "No sessions in this range."
                         : "Log this exercise again to see a trend.")
                        .font(AppFont.body(14))
                        .foregroundStyle(AppColors.textLow)
                        .padding(.vertical, 20)
                } else {
                    chart(points)
                }
            }
        }
    }

    private func chart(_ points: [ExercisePerformance]) -> some View {
        Chart(points) { p in
            LineMark(x: .value("Date", p.date),
                     y: .value(vm.metricLabel, vm.chartValue(p)))
                .foregroundStyle(AppColors.textHigh)
                .interpolationMethod(.monotone)
            PointMark(x: .value("Date", p.date),
                      y: .value(vm.metricLabel, vm.chartValue(p)))
                .foregroundStyle(AppColors.textHigh)
                .symbolSize(28)
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxis {
            AxisMarks(preset: .aligned) { _ in
                AxisGridLine().foregroundStyle(AppColors.hairline)
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .foregroundStyle(AppColors.textLow)
                    .font(AppFont.body(11))
            }
        }
        .chartYAxis {
            AxisMarks { _ in
                AxisGridLine().foregroundStyle(AppColors.hairline)
                AxisValueLabel()
                    .foregroundStyle(AppColors.textLow)
                    .font(AppFont.body(11))
            }
        }
        .frame(height: 200)
    }

    // MARK: - History

    @ViewBuilder
    private var historySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader("History", isOpen: showHistory) { showHistory.toggle() }
            if showHistory {
                let history = vm.historyInRange
                if history.isEmpty {
                    Text("No sessions in this range.")
                        .font(AppFont.body(14))
                        .foregroundStyle(AppColors.textLow)
                        .padding(.vertical, 20)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(history.enumerated()), id: \.element.id) { i, p in
                            if i > 0 {
                                Rectangle().fill(AppColors.hairline).frame(height: 1)
                            }
                            HStack(alignment: .firstTextBaseline) {
                                Text(Self.rowDate.string(from: p.date))
                                    .font(AppFont.heading(15))
                                    .foregroundStyle(AppColors.textHigh)
                                Spacer(minLength: 12)
                                Text(vm.summary(p))
                                    .font(AppFont.body(13))
                                    .foregroundStyle(AppColors.textMid)
                                    .monospacedDigit()
                                    .multilineTextAlignment(.trailing)
                            }
                            .padding(.vertical, 13)
                        }
                    }
                }
            }
        }
    }

    private func sectionHeader(_ title: String, isOpen: Bool, toggle: @escaping () -> Void) -> some View {
        Button(action: toggle) {
            HStack {
                Kicker(text: title)
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(AppColors.textLow)
                    .rotationEffect(.degrees(isOpen ? 0 : -90))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    static let rowDate: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d MMM yyyy"; return f
    }()
}
