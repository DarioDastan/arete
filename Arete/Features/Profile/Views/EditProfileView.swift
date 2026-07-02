import PhotosUI
import SwiftUI

/// Edit profile: avatar (tap to change), username, and a short bio.
struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss

    let userId: UUID
    let initial: Profile?
    let onSaved: () -> Void

    @State private var username: String
    @State private var bio: String
    @State private var avatarURL: String?
    @State private var photoItem: PhotosPickerItem?
    @State private var pickedAvatar: UIImage?
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(userId: UUID, initial: Profile?, onSaved: @escaping () -> Void) {
        self.userId = userId
        self.initial = initial
        self.onSaved = onSaved
        _username = State(initialValue: initial?.username ?? "")
        _bio = State(initialValue: initial?.bio ?? "")
        _avatarURL = State(initialValue: initial?.avatarURL)
    }

    private var usernameValid: Bool {
        let name = username.trimmingCharacters(in: .whitespaces)
        return name.count >= 3 && name.count <= 20
            && name.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    Kicker(text: "Profile")
                    Text("Edit profile")
                        .font(AppFont.editorial(32))
                        .foregroundStyle(AppColors.textHigh)
                        .displayTracking(32)
                }
                .padding(.top, 8)
                .appear(0)

                avatarBlock.appear(1)

                VStack(alignment: .leading, spacing: 12) {
                    Kicker(text: "Username")
                    AreteField(placeholder: "username", text: $username)
                    if !username.isEmpty, !usernameValid {
                        Text("3–20 characters. Letters, numbers, and underscores.")
                            .font(AppFont.caption(12))
                            .foregroundStyle(AppColors.textLow)
                    }
                }
                .appear(2)

                VStack(alignment: .leading, spacing: 12) {
                    Kicker(text: "Bio")
                    TextField("Say something about your training", text: $bio, axis: .vertical)
                        .font(AppFont.body(16))
                        .foregroundStyle(AppColors.textHigh)
                        .lineLimit(3...5)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.hairline, lineWidth: 1))
                }
                .appear(3)

                if let errorMessage {
                    Text(errorMessage)
                        .font(AppFont.caption(13))
                        .foregroundStyle(AppColors.textMid)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(AppColors.bgBase.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom) {
            PrimaryButton(title: "Save", isLoading: isSaving, enabled: usernameValid) {
                Task { await save() }
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .background(.ultraThinMaterial)
        }
        .onChange(of: photoItem) {
            Task {
                guard let item = photoItem,
                      let raw = try? await item.loadTransferable(type: Data.self),
                      let jpeg = ImageCompressor.jpegData(from: raw, maxDimension: 600),
                      let image = UIImage(data: jpeg) else { return }
                pickedAvatar = image
            }
        }
    }

    private var avatarBlock: some View {
        HStack(spacing: 16) {
            PhotosPicker(selection: $photoItem, matching: .images) {
                ZStack(alignment: .bottomTrailing) {
                    if let pickedAvatar {
                        Image(uiImage: pickedAvatar)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 72, height: 72)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(AppColors.hairline, lineWidth: 1))
                    } else {
                        AvatarView(username: username.isEmpty ? "A" : username,
                                   urlString: avatarURL, size: 72)
                    }
                    Image(systemName: "camera.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(AppColors.onAccent)
                        .frame(width: 24, height: 24)
                        .background(AppColors.accent, in: Circle())
                }
            }
            .buttonStyle(PressableButtonStyle())

            Text("Tap to change your photo")
                .font(AppFont.caption(13))
                .foregroundStyle(AppColors.textLow)
        }
    }

    private func save() async {
        isSaving = true
        defer { isSaving = false }
        do {
            if let pickedAvatar, let data = pickedAvatar.jpegData(compressionQuality: 0.85) {
                _ = try await SocialService.uploadAvatar(data, userId: userId)
            }
            let trimmedBio = bio.trimmingCharacters(in: .whitespacesAndNewlines)
            try await ProfileService.updateProfile(
                userId: userId,
                username: username.trimmingCharacters(in: .whitespaces),
                bio: trimmedBio.isEmpty ? nil : trimmedBio
            )
            onSaved()
            dismiss()
        } catch {
            errorMessage = ProfileService.isDuplicateUsername(error)
                ? "That username is taken."
                : "Couldn't save right now. Try again."
        }
    }
}
