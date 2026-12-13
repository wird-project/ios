import os
import PhotosUI
import SwiftUI
import WirdDomain
import WirdStore

/// Add Photo, the reader's own photo, then the 30 pictures by the hour they show; the Program's own chosen.
struct PictureSheet: View {
    private let draft: ProgramDraft
    /// Given the picture chosen, `nil` for the one made for the Program, and the reader's photo.
    private let choose: (_ picture: String?, _ photo: ProgramPhoto?) -> Void

    @Environment(ProgramPictures.self) private var pictures
    @Environment(\.dismiss) private var dismiss

    @State private var chosen: String?
    @State private var photo: ProgramPhoto?
    @State private var photoPicture: ProgramPicture?
    @State private var picked: PhotosPickerItem?
    @State private var isPicking = false
    @State private var isImporting = false
    @State private var isTakingPhoto = false
    @State private var fitting: Fitting?
    @State private var didNotOpen = false

    init(draft: ProgramDraft, choose: @escaping (_ picture: String?, _ photo: ProgramPhoto?) -> Void) {
        self.draft = draft
        self.choose = choose
        _chosen = State(initialValue: draft.picture)
        _photo = State(initialValue: draft.photo)
    }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    /// A photo just taken in, before it is fitted to the window.
    private struct Fitting: Identifiable {
        let id = UUID()
        let image: UIImage
        let data: Data
        var crop: CGRect?
    }

    var body: some View {
        let current = chosen ?? made
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    addPhoto
                    if let photoPicture {
                        tile(
                            photoPicture.window,
                            label: Text("Your Photo"),
                            isChosen: current == ProgramPicture.photo
                        ) {
                            chosen = ProgramPicture.photo
                        }
                        .contextMenu {
                            adjust
                            remove(current: current)
                        }
                        .accessibilityActions {
                            remove(current: current)
                            adjust
                        }
                    }
                    ForEach(ProgramPicture.byTheHour, id: \.self) { name in
                        tile(
                            ProgramPicture(named: name).window, label: Text(LocalizedStringKey("picture." + name)),
                            isChosen: name == current
                        ) { chosen = name }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
            }
            .navigationTitle("Picture")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark", role: .confirm) {
                        choose(chosen == made ? nil : chosen, photo)
                        dismiss()
                    }
                }
            }
        }
        .task {
            if let photo {
                photoPicture = await pictures.picture(madeOf: photo)
            }
        }
        .onChange(of: picked) {
            guard let picked else { return }
            take { await SmallPhoto.picked(picked) }
            self.picked = nil
        }
        .photosPicker(isPresented: $isPicking, selection: $picked, matching: .images)
        .fileImporter(isPresented: $isImporting, allowedContentTypes: [.image]) { result in
            switch result {
            case let .success(url): take { await SmallPhoto.file(at: url) }
            case let .failure(error):
                Logger.app.error("No file could be chosen: \(error.kind, privacy: .public)")
                didNotOpen = true
            }
        }
        .alert("Photo Didn’t Open", isPresented: $didNotOpen) {} message: {
            Text("If it is in iCloud, connect to the internet, then choose it again.")
        }
        .fullScreenCover(isPresented: $isTakingPhoto) {
            Camera { image in take { await SmallPhoto.taken(image) } }.ignoresSafeArea()
        }
        .fullScreenCover(item: $fitting) { fitting in
            MoveAndScale(image: fitting.image, crop: fitting.crop) { crop in
                wear(ProgramPhoto(data: fitting.data, crop: crop))
            }
        }
    }

    private var addPhoto: some View {
        Menu {
            if Camera.isAvailable {
                Button("Take Photo", systemImage: "camera") { isTakingPhoto = true }
            }
            Button("Choose Photo", systemImage: "photo.on.rectangle") { isPicking = true }
            Button("Choose File", systemImage: "folder") { isImporting = true }
        } label: {
            Color(.tertiarySystemFill)
                .aspectRatio(3 / 4, contentMode: .fit)
                .overlay {
                    VStack(spacing: 8) {
                        Image(systemName: "camera.fill").font(.title2.weight(.semibold))
                        Text("Add Photo").font(.subheadline)
                    }
                    .foregroundStyle(Color.accentColor)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                }
                .clipShape(.rect(cornerRadius: Corner.tile))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Add Photo"))
    }

    private var adjust: some View {
        Button("Adjust…", systemImage: "crop") {
            if let photo, let image = UIImage(data: photo.data) {
                fitting = Fitting(image: image, data: photo.data, crop: photo.crop)
            }
        }
    }

    private func remove(current: String) -> some View {
        Button("Remove", systemImage: "trash", role: .destructive) {
            if current == ProgramPicture.photo {
                chosen = nil
            }
            photo = nil
            photoPicture = nil
        }
    }

    private func tile(_ image: Image, label: Text, isChosen: Bool, choose: @escaping () -> Void) -> some View {
        Button(action: choose) {
            Color.clear
                .aspectRatio(3 / 4, contentMode: .fit)
                .overlay { image.resizable().scaledToFill() }
                .clipShape(.rect(cornerRadius: Corner.tile))
                .overlay {
                    if isChosen {
                        RoundedRectangle(cornerRadius: Corner.tile).strokeBorder(Color.accentColor, lineWidth: 3)
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    if isChosen {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title2)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, Color.accentColor)
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .padding(6)
                    }
                }
                .accessibilityIgnoresInvertColors()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    /// Takes in what a picker gave, and opens it to be fitted.
    private func take(_ load: @escaping () async -> Data?) {
        Task {
            guard let data = await load(), let small = await SmallPhoto.made(of: data) else {
                didNotOpen = true
                return
            }
            fitting = Fitting(image: small.image, data: small.data)
        }
    }

    private func wear(_ fitted: ProgramPhoto) {
        (photo, chosen) = (fitted, ProgramPicture.photo)
        Task { photoPicture = await pictures.picture(madeOf: fitted) }
    }

    private var made: String { pictures.made(for: draft.program) }
}
