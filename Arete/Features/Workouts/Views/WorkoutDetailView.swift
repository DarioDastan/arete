import SwiftUI

/// A single workout: its exercises, with Start and Edit.
struct WorkoutDetailView: View {
    let userId: UUID
    let template: WorkoutTemplate
    var onChanged: () -> Void

    @State private var showingEdit = false
    @State private var showingSession = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(template.name)
                        .font(AppFont.editorial(34))
                        .foregroundStyle(AppColors.textHigh)
                    Text(template.exerciseCountLabel)
                        .font(AppFont.body(14))
                        .foregroundStyle(AppColors.textLow)
                }
                .padding(.top, 8)

                LazyVStack(spacing: 0) {
                    ForEach(Array(template.exercises.enumerated()), id: \.element.id) { i, exercise in
                        if i > 0 {
                            Rectangle().fill(AppColors.hairline).frame(height: 1)
                        }
                        HStack(spacing: 12) {
                            Text("\(i + 1)")
                                .font(AppFont.heading(15))
                                .foregroundStyle(AppColors.textLow)
                                .frame(width: 24, alignment: .leading)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(exercise.name)
                                    .font(AppFont.heading(16))
                                    .foregroundStyle(AppColors.textHigh)
                                    .lineLimit(1)
                                Text(exercise.subtitle)
                                    .font(AppFont.body(13))
                                    .foregroundStyle(AppColors.textLow)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.vertical, 14)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { showingEdit = true }
                    .foregroundStyle(AppColors.textHigh)
            }
        }
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(title: "Start workout", enabled: !template.exercises.isEmpty) {
                showingSession = true
            }
            .padding(.horizontal, 24)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
        }
        .fullScreenCover(isPresented: $showingSession) {
            ActiveSessionView(userId: userId, template: template, onFinished: onChanged)
        }
        .sheet(isPresented: $showingEdit) {
            CreateWorkoutView(userId: userId, existing: template, nextPosition: template.position) {
                onChanged()
                dismiss()
            }
        }
    }
}
