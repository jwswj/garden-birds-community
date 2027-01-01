import SwiftUI

// Keep the loaded images and selection alive when rotation moves the gallery
// between the stacked and side-by-side views.
@MainActor @Observable
final class GalleryModel {
    struct Photo {
        let image: UIImage
        let credit: Credit?
    }

    var photos: [Photo] = []
    var selection = 0
    var loading = true
    var attempt = 0

    func load(_ bird: Bird) async {
        loading = true
        defer { loading = false }
        let api = BirdNET.home
        var hasDefault = photos.first?.credit?.sourceProvider == "iNaturalist"
        if photos.isEmpty, let first = try? await api.photo(bird), let image = UIImage(data: first.image) {
            hasDefault = first.credit != nil
            photos = [Photo(image: image, credit: first.credit)]
            if !hasDefault, let credit = try? await api.credit(bird) {
                photos = [Photo(image: image, credit: credit)]
            }
        }
        guard !Task.isCancelled,
              let matches = try? await api.gallery(bird, excludingDefault: hasDefault) else { return }
        var remaining = matches[...]
        while photos.count < 6 && !remaining.isEmpty && !Task.isCancelled {
            let batch = remaining.prefix(6 - photos.count)
            remaining = remaining.dropFirst(batch.count)
            let images = await withTaskGroup(of: (Int, Data?).self) { group in
                for index in batch.indices {
                    group.addTask { (index, try? await api.image(batch[index])) }
                }
                var results: [(Int, Data?)] = []
                for await result in group { results.append(result) }
                return results.sorted { $0.0 < $1.0 }
            }
            guard !Task.isCancelled else { return }
            for (index, bytes) in images {
                if let bytes, let image = UIImage(data: bytes) {
                    photos.append(Photo(image: image, credit: batch[index].credit))
                }
            }
        }
    }
}

struct BirdGallery: View {
    let bird: Bird
    let dateLabel: String
    @Bindable var gallery: GalleryModel
    let width: CGFloat
    let availableHeight: CGFloat
    let layout: ViewerLayout
    @Binding var activity: Date

    var body: some View {
        let compact = layout.compact
        let photos = gallery.photos
        let selection = gallery.selection
        let spacing: CGFloat = compact ? 7 : 12
        let columns = layout == .portrait ? 2 : min(6, max(4, photos.count))
        let thumbnailWidth = max(10, (width - CGFloat(columns - 1) * spacing) / CGFloat(columns))
        let thumbHeight = compact ? max(44, min(58, thumbnailWidth)) :
            thumbnailWidth * (layout != .portrait && columns == 4 ? 0.72 : 0.94)
        let heroHeight = photoHeight(thumbnails: thumbHeight)
        VStack(spacing: spacing) {
            if photos.isEmpty {
                VStack(spacing: 12) {
                    if gallery.loading {
                        ProgressView()
                    } else {
                        Image(systemName: "bird.fill").font(.largeTitle)
                        Text("No photos available")
                        retry
                    }
                }
                .frame(maxWidth: .infinity).frame(height: heroHeight)
                .background(.white.opacity(0.65), in: RoundedRectangle(cornerRadius: compact ? 20 : 26))
            } else {
                TabView(selection: $gallery.selection) {
                    ForEach(photos.indices, id: \.self) { index in
                        picture(photos[index], width: width, height: heroHeight)
                            .accessibilityLabel("\(bird.name), photo \(index + 1) of \(photos.count)")
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(width: width, height: heroHeight)
                .accessibilityIdentifier("galleryPager")
                .clipShape(RoundedRectangle(cornerRadius: compact ? 20 : 26, style: .continuous))
                .overlay(alignment: .topLeading) {
                    if layout == .stacked {
                        Label("\(bird.count) \(dateLabel)", systemImage: "waveform")
                            .font(.subheadline.bold()).foregroundStyle(.white)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Color.ink.opacity(0.78), in: Capsule()).padding(12)
                            .accessibilityLabel("Detected \(bird.count) times \(dateLabel)")
                    }
                }
                .overlay(alignment: .bottomTrailing) {
                    Text("\(selection + 1) / \(photos.count)")
                        .font(.subheadline.bold()).monospacedDigit().foregroundStyle(.white)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Color.ink.opacity(0.78), in: Capsule()).padding(14)
                        .accessibilityIdentifier("photoPosition")
                }
                .onChange(of: gallery.selection) { activity = Date() }
                if photos.count > 1 {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: spacing), count: columns), spacing: spacing) {
                        ForEach(photos.indices, id: \.self) { index in
                            Button {
                                activity = Date()
                                withAnimation(.easeInOut(duration: 0.22)) { gallery.selection = index }
                            } label: {
                                picture(photos[index], width: thumbnailWidth - 8, height: thumbHeight - 8)
                                    .clipShape(RoundedRectangle(cornerRadius: compact ? 9 : 14))
                                    .padding(4)
                                    .background(.white, in: RoundedRectangle(cornerRadius: compact ? 13 : 18))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: compact ? 13 : 18)
                                            .strokeBorder(selection == index ? Color.lagoon : .clear, lineWidth: 3)
                                    }
                            }
                            .accessibilityLabel("Show photo \(index + 1)")
                            .accessibilityIdentifier("thumbnail.\(index)")
                            .accessibilityAddTraits(selection == index ? .isSelected : [])
                        }
                    }
                } else if gallery.loading {
                    ProgressView()
                } else {
                    retry
                }
                if photos.indices.contains(selection), let credit = photos[selection].credit {
                    Label(credit.label, systemImage: "camera.fill")
                        .font(compact ? .caption.weight(.medium) : .footnote.weight(.medium))
                        .foregroundStyle(Color.ink.opacity(0.74))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("photoCredit")
                }
            }
        }
        .frame(width: width)
    }

    private func photoHeight(thumbnails: CGFloat) -> CGFloat {
        if layout == .stacked { return min(300, width * 0.66) }
        if layout == .portrait { return width * 1.05 }
        let extraSpace: CGFloat = layout.compact ? 36 : 64
        return min(width * 0.85, max(width * 0.56, availableHeight - thumbnails - extraSpace))
    }

    private var retry: some View {
        Button("Try loading more photos") {
            activity = Date()
            gallery.attempt += 1
        }.foregroundStyle(Color.lagoon).font(.headline).frame(minHeight: 44)
    }

    private func picture(_ photo: GalleryModel.Photo, width: CGFloat, height: CGFloat) -> some View {
        Image(uiImage: photo.image).resizable().scaledToFill()
            .frame(width: width, height: height).clipped()
    }
}
