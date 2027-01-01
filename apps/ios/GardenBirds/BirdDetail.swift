import SwiftUI

// Use the usable window size so iPad split windows also get the narrow layout.
enum ViewerLayout {
    case stacked, short, portrait, landscape

    init(size: CGSize) {
        if size.width < 640 { self = .stacked }
        else if size.height < 500 { self = .short }
        else { self = size.height > size.width ? .portrait : .landscape }
    }

    var compact: Bool { self == .stacked || self == .short }
    var galleryFraction: CGFloat { self == .landscape ? 0.55 : 0.48 }
}

struct BirdDetail: View {
    let bird: Bird
    let date: Date
    private var day: String { GardenDay.key(date) }
    private var isToday: Bool { GardenDay.calendar.isDate(date, inSameDayAs: Date()) }
    private var dateLabel: String { isToday ? "today" : GardenDay.shortLabel(date) }
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var sound = Listening()
    @State private var gallery = GalleryModel()
    @State private var recordings: [Recording]?
    @State private var failed = false
    @State private var activity = Date()
    @State private var retry = 0

    var body: some View {
        GeometryReader { geo in
            let layout = ViewerLayout(size: geo.size)
            let compact = layout.compact
            let margin: CGFloat = switch layout {
            case .stacked: 16
            case .short: 10
            default: geo.size.width > 960 ? 28 : 18
            }
            let width = max(1, geo.size.width - 2 * margin)
            VStack(spacing: compact ? 10 : 18) {
                header(stacked: layout == .stacked, compact: compact)
                GeometryReader { content in
                    let height = content.size.height
                    ScrollViewReader { scroll in
                        if layout == .stacked {
                            ScrollView {
                                VStack(spacing: 12) {
                                    BirdGallery(bird: bird, dateLabel: dateLabel, gallery: gallery, width: width,
                                                availableHeight: height, layout: layout, activity: $activity)
                                    information(scroll: scroll, roomy: false, compact: true)
                                }
                            }
                        } else {
                            HStack(alignment: .top, spacing: margin) {
                                let galleryWidth = (width - margin) * layout.galleryFraction
                                ScrollView {
                                    BirdGallery(bird: bird, dateLabel: dateLabel, gallery: gallery, width: galleryWidth,
                                                availableHeight: height, layout: layout, activity: $activity)
                                }
                                .frame(width: galleryWidth)
                                .scrollBounceBehavior(.basedOnSize)
                                ScrollView {
                                    information(scroll: scroll, roomy: layout == .portrait && height > 860, compact: compact)
                                }
                                .scrollBounceBehavior(.basedOnSize)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, margin)
            .padding(.top, compact ? 6 : 12).padding(.bottom, compact ? 0 : 14)
        }
        .background {
            LinearGradient(colors: [Color(red: 0.75, green: 0.92, blue: 0.92),
                                    Color(red: 0.95, green: 0.97, blue: 0.90), .mist],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        }
        .foregroundStyle(Color.ink).buttonStyle(.plain).fontDesign(.rounded)
        .task(id: gallery.attempt) { await gallery.load(bird) }
        .task(id: retry) {
            failed = false
            do { recordings = try await BirdNET.home.recordings(for: bird, day: day) }
            catch { if !Task.isCancelled { failed = true } }
        }
        .task(id: activity) {
            do {
                try await Task.sleep(for: .seconds(90))
                if !Task.isCancelled { dismiss() }
            } catch {}
        }
        .simultaneousGesture(DragGesture(minimumDistance: 8).onEnded { _ in activity = Date() })
        .onChange(of: phase) { if phase != .active { sound.stop() } }
        .onDisappear { sound.stop() }
    }

    private func header(stacked: Bool, compact: Bool) -> some View {
        HStack(spacing: compact ? 10 : 18) {
            Button { dismiss() } label: {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.left")
                    if !stacked { Text("All birds") }
                }
                .font(.headline.bold()).padding(.horizontal, compact ? 14 : 17)
                .frame(minWidth: 46, minHeight: compact ? 46 : 50).fixedSize()
                .background(.white, in: Capsule())
            }
            .accessibilityLabel("All birds").accessibilityIdentifier("closeBird")
            Text(bird.name)
                .font(.system(size: compact ? 26 : 38, weight: .heavy, design: .rounded))
                .lineLimit(2).minimumScaleFactor(0.7)
                .multilineTextAlignment(stacked ? .center : .leading)
                .frame(maxWidth: stacked ? .infinity : nil)
            Button {
                activity = Date()
                sound.say(bird.name)
            } label: {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.title3).foregroundStyle(.white)
                    .frame(width: compact ? 46 : 48, height: compact ? 46 : 48)
                    .background(Color.lagoon, in: Circle())
            }.accessibilityLabel("Say \(bird.name)").accessibilityIdentifier("sayName")
            if !stacked {
                Spacer(minLength: 0)
                Label("\(bird.count) \(dateLabel)", systemImage: "waveform")
                    .font(.headline.bold()).foregroundStyle(Color.lagoon)
                    .fixedSize().padding(.horizontal, 16).frame(height: 46)
                    .background(.white.opacity(0.78), in: Capsule())
                    .accessibilityLabel("Detected \(bird.count) times \(dateLabel)")
            }
        }
    }

    private func information(scroll: ScrollViewProxy, roomy: Bool, compact: Bool) -> some View {
        let entry = FieldGuideEntry(bird: bird, date: date)
        return VStack(alignment: .leading, spacing: compact ? 10 : (roomy ? 22 : 14)) {
            VStack(alignment: .leading, spacing: compact ? 6 : (roomy ? 18 : 12)) {
                HStack {
                    Label("About this bird", systemImage: "leaf.fill")
                        .font(compact ? .title3.bold() : .title2.bold()).foregroundStyle(Color.lagoon)
                    Spacer(minLength: 0)
                    if compact {
                        Button {
                            activity = Date()
                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
                                scroll.scrollTo("recordings", anchor: .top)
                            }
                        } label: {
                            ViewThatFits(in: .horizontal) {
                                Label("Recordings", systemImage: "arrow.down").fixedSize()
                                Image(systemName: "waveform")
                            }
                            .font(.subheadline.bold()).foregroundStyle(Color.lagoon)
                            .frame(minWidth: 44, minHeight: 44)
                        }
                        .accessibilityLabel("Jump to recordings")
                        .accessibilityIdentifier("jumpToRecordings")
                    }
                    Button {
                        activity = Date()
                        sound.say(entry.narration)
                    } label: {
                        Image(systemName: "speaker.wave.2")
                            .font(.title3.bold()).foregroundStyle(Color.lagoon)
                            .frame(width: 44, height: 44).background(Color.mist, in: Circle())
                    }
                    .accessibilityLabel("Read about this bird").accessibilityIdentifier("readNote")
                }
                Text(entry.overview)
                    .font(.system(compact ? .body : (roomy ? .title2 : .title3), design: .rounded, weight: .medium))
                    .lineSpacing(compact ? 2 : 4).fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("overview")
                if let profile = entry.profile {
                    detail("Where to look", profile.habitat, icon: "tree.fill", compact: compact)
                        .accessibilityIdentifier("habitat")
                    detail("What it eats", profile.food, icon: "fork.knife", compact: compact)
                        .accessibilityIdentifier("food")
                }
                VStack(alignment: .leading, spacing: 6) {
                    Label("Did you know?", systemImage: "lightbulb.fill")
                        .font(.headline).foregroundStyle(Color(red: 0.54, green: 0.30, blue: 0.02))
                    Text(entry.daily.overview)
                        .accessibilityIdentifier("dailyFact")
                    Text(entry.daily.challenge).bold()
                        .accessibilityIdentifier("challenge")
                }
                .font(compact ? .subheadline : .body)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(compact ? 10 : 14).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(red: 1, green: 0.95, blue: 0.79), in: RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, compact ? 14 : 20).padding(.top, compact ? 6 : 12)
            .padding(.bottom, compact ? 12 : 18)
            .background(.white, in: RoundedRectangle(cornerRadius: 24))
            Text(isToday ? "Today’s recordings" : "Recordings · \(dateLabel)")
                .font(compact ? .title3.bold() : .title2.bold()).padding(.top, 4)
                .id("recordings")
            if failed {
                Text("Couldn’t load the recordings.")
                Button("Try again") { activity = Date(); retry += 1 }
                    .buttonStyle(.borderedProminent).tint(.lagoon).controlSize(.large)
            } else if let recordings {
                if recordings.isEmpty {
                    Text("No recordings saved yet.").foregroundStyle(.secondary)
                }
                VStack(spacing: roomy ? 14 : 10) {
                    ForEach(recordings) { clip in recordingButton(clip, roomy: roomy) }
                }
            } else {
                ProgressView().tint(.lagoon)
            }
        }
        .padding(.bottom, 10)
    }

    private func detail(_ title: String, _ text: String, icon: String, compact: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: icon).foregroundStyle(Color.lagoon)
                .frame(width: 20).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).bold().foregroundStyle(Color.lagoon)
                Text(text).lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(compact ? .body : .title3)
        .accessibilityElement(children: .combine)
    }

    private func recordingButton(_ clip: Recording, roomy: Bool) -> some View {
        let playing = sound.playing == clip.id
        let loading = sound.loading == clip.id
        let error = sound.failed == clip.id
        return Button {
            activity = Date()
            sound.toggle(clip)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(playing ? Color.white : Color.lagoon)
                    if loading {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: playing ? "stop.fill" : error ? "arrow.clockwise" : "play.fill")
                            .foregroundStyle(playing ? Color.lagoon : .white)
                    }
                }.frame(width: 44, height: 44)
                Text(clip.clockTime).font(.title3.bold()).monospacedDigit()
                Spacer()
                if playing {
                    ProgressView(value: sound.progress).tint(.white).frame(maxWidth: 152)
                } else if error {
                    Text("Try again").font(.headline)
                } else {
                    Image(systemName: "waveform").font(.title2).foregroundStyle(Color.lagoon)
                }
            }
            .padding(.leading, 10).padding(.trailing, 20).padding(.vertical, roomy ? 16 : 8)
            .foregroundStyle(playing ? Color.white : Color.ink)
            .background(playing ? Color.lagoon : Color.white, in: RoundedRectangle(cornerRadius: 20))
        }
        .accessibilityLabel("\(playing ? "Stop" : loading ? "Cancel" : error ? "Retry" : "Play") \(clip.clockTime)")
        .accessibilityIdentifier("recording.\(clip.id)")
    }
}
