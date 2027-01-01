import SwiftUI

extension Color {
    static let ink = Color(red: 0.07, green: 0.21, blue: 0.27)
    static let lagoon = Color(red: 0.01, green: 0.43, blue: 0.40)
    static let sunflower = Color(red: 1, green: 0.83, blue: 0.35)
    static let mist = Color(red: 0.90, green: 0.96, blue: 0.93)
}

struct ContentView: View {
    let configure: () -> Void
    let preview: Bool
    @Environment(\.scenePhase) private var phase
    @StateObject private var garden = Garden()
    @State private var recentScroll: Date?
    @State private var quizDay: Garden.Snapshot?

    var body: some View {
        NavigationStack {
            board
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(item: $quizDay) { snapshot in
                    SoundQuizView(day: snapshot)
                        .toolbar(.hidden, for: .navigationBar)
                }
                .navigationDestination(item: $garden.selected) { bird in
                    BirdDetail(bird: bird, date: garden.date)
                        .toolbar(.hidden, for: .navigationBar)
                }
        }
        .fontDesign(.rounded)
        .foregroundStyle(Color.ink)
        .preferredColorScheme(.light)
        .task(id: phase == .active ? garden.day : nil) {
            UIApplication.shared.isIdleTimerDisabled = phase == .active
            if phase == .active { await garden.watch() }
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }

    private var board: some View {
        GeometryReader { screen in
            let compact = ViewerLayout(size: screen.size).compact
            let spacing: CGFloat = compact ? 12 : 20
            let columns = max(1, Int((screen.size.width - spacing) / (compact ? 165 : 238)))
            ZStack {
                LinearGradient(colors: [Color(red: 0.75, green: 0.92, blue: 0.92),
                                        Color(red: 0.95, green: 0.97, blue: 0.90), .mist],
                               startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                VStack(spacing: 0) {
                    header(compact: compact)
                        .padding(.horizontal, compact ? 14 : 28)
                        .padding(.top, screen.size.height < 500 ? 4 : 12)
                    TabView(selection: Binding(get: { garden.date }, set: { garden.show($0) })) {
                        ForEach(garden.pages, id: \.self) { page in
                            tiles(for: page, columns: columns, spacing: spacing, compact: compact)
                                .tag(page)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .simultaneousGesture(DragGesture(minimumDistance: 12).onEnded { _ in recentScroll = Date() })
                    .onChange(of: garden.date) { recentScroll = Date() }
                    .onChange(of: garden.selected) { recentScroll = Date() }
                    .onChange(of: quizDay) { recentScroll = Date() }
                }
            }
        }
    }

    private func tiles(for page: Date, columns: Int, spacing: CGFloat, compact: Bool) -> some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(spacing: 0) {
                    Color.clear.frame(height: spacing).id("top")
                    if let snapshot = garden.snapshot(for: page), !snapshot.birds.isEmpty {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: spacing),
                                                 count: columns), spacing: spacing) {
                            ForEach(snapshot.birds) { bird in
                                Button {
                                    guard page == garden.date else { return }
                                    garden.selected = bird
                                } label: {
                                    BirdCard(bird: bird, refreshed: snapshot.updated, compact: compact)
                                }
                                .buttonStyle(CardPress())
                                .accessibilityLabel("\(bird.name), heard \(bird.count) times")
                                .accessibilityHint("View photos, facts and recordings")
                                .accessibilityIdentifier("bird.\(bird.id)")
                            }
                        }
                    } else if page == garden.date {
                        emptyState.frame(minHeight: 230)
                    } else {
                        ProgressView().frame(height: 230)
                    }
                }
                .padding(.horizontal, compact ? 14 : 28)
                .padding(.bottom, 32)
            }
            .accessibilityHidden(page != garden.date)
            .refreshable { if page == garden.date { await garden.refresh() } }
            .onChange(of: garden.date) {
                if page != garden.date { reader.scrollTo("top", anchor: .top) }
            }
            .task(id: recentScroll) {
                guard recentScroll != nil, page == garden.date, garden.selected == nil, quizDay == nil else { return }
                do {
                    try await Task.sleep(for: .seconds(90))
                    try Task.checkCancellation()
                    guard page == garden.date, garden.selected == nil, quizDay == nil else { return }
                    garden.returnToToday()
                    reader.scrollTo("top", anchor: .top)
                    recentScroll = nil
                } catch {}
            }
        }
    }

    private func header(compact: Bool) -> some View {
        HStack(spacing: compact ? 6 : 14) {
            if !compact {
                Image("Wren").resizable().scaledToFit()
                    .frame(width: compact ? 54 : 106).accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(preview ? "Sample garden" : "Garden Birds")
                    .font(.system(size: compact ? 28 : 46, weight: .heavy, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.6)
                HStack(spacing: 7) {
                    if garden.offline {
                        Image(systemName: "wifi.slash")
                        if !garden.isToday {
                            Text("Offline · \(GardenDay.shortLabel(garden.date))")
                        } else if let updated = garden.snapshot?.updated {
                            Text("Offline · Updated \(updated, style: .time)")
                        } else {
                            Text("Offline")
                        }
                    } else {
                        Text(garden.date, format: .dateTime
                            .weekday(compact ? .abbreviated : .wide).day()
                            .month(compact ? .abbreviated : .wide)
                            .locale(Locale(identifier: "en_AU")))
                            .environment(\.timeZone, GardenDay.zone)
                        if let count = garden.snapshot?.birds.count {
                            Text(compact || !garden.isToday ? "·  \(count) species" : "·  \(count) species today")
                        }
                    }
                }
                .font(.system(size: compact ? 14 : 18, weight: .semibold, design: .rounded))
                .lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(Color.ink.opacity(0.75))
                .accessibilityElement(children: .combine)
                .accessibilityValue(garden.day)
                .accessibilityIdentifier("boardDate")
                .accessibilityAdjustableAction { direction in
                    garden.move(by: direction == .increment ? 1 : -1)
                }
            }
            Spacer(minLength: 2)
            if !garden.isToday {
                Button { withAnimation { garden.returnToToday() } } label: {
                    Text("Today").font(.subheadline.bold()).foregroundStyle(Color.lagoon)
                        .frame(height: 46).padding(.horizontal, 12)
                        .background(.white, in: Capsule())
                }.accessibilityIdentifier("returnToday")
            } else if !compact || garden.offline {
                Button { Task { await garden.refresh() } } label: {
                    HStack(spacing: 8) {
                        if garden.refreshing {
                            ProgressView().controlSize(.small)
                        } else if garden.offline {
                            Image(systemName: "arrow.clockwise")
                        } else {
                            Circle().fill(Color.lagoon).frame(width: 10, height: 10)
                        }
                        if !compact { Text(garden.offline ? "Retry" : garden.snapshot == nil ? "Checking" : "Live") }
                    }
                    .font(.headline.bold()).foregroundStyle(Color.lagoon)
                    .frame(height: 48).padding(.horizontal, 17)
                    .background(.white.opacity(0.72), in: Capsule())
                }.accessibilityLabel("Refresh bird sightings")
            }
            if !preview {
                Button {
                    quizDay = garden.snapshot
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "waveform")
                        if !compact || (garden.isToday && !garden.offline) { Text(compact ? "Quiz" : "Sound quiz") }
                    }
                    .font(compact ? .subheadline.bold() : .headline.bold())
                    .fixedSize()
                    .padding(.horizontal, compact ? 12 : 18).frame(height: 46)
                    .background(Color.sunflower, in: Capsule())
                }
                .accessibilityLabel("Sound quiz")
                .accessibilityIdentifier("soundQuiz")
                .disabled(garden.snapshot == nil)
            }
            Button(action: configure) {
                Image(systemName: "gearshape.fill").font(.title3)
                    .frame(width: 44, height: 46).background(.white, in: Circle())
            }
            .accessibilityLabel("Garden settings")
            .accessibilityIdentifier("gardenSettings")
            Button { withAnimation { garden.move(by: -1) } } label: {
                Image(systemName: "calendar.badge.clock")
                    .font(.title3.bold()).frame(width: 46, height: 46)
                    .foregroundStyle(.white).background(Color.lagoon, in: Circle())
            }
            .accessibilityLabel("Previous day")
            .accessibilityIdentifier("previousDay")
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var emptyState: some View {
        if garden.offline {
            ContentUnavailableView {
                Label("Can’t reach the garden", systemImage: "wifi.slash")
            } description: {
                Text("Join your home Wi-Fi and allow Local Network access for Garden Birds in Settings.")
            } actions: {
                Button("Try again") { Task { await garden.refresh() } }
                    .tint(.lagoon).buttonStyle(.borderedProminent).controlSize(.large)
            }
        } else if garden.snapshot == nil {
            ProgressView("Listening for birds…")
        } else {
            ContentUnavailableView(garden.isToday ? "The garden is quiet" : "No birds recorded",
                                   systemImage: "bird.fill",
                                   description: Text(garden.isToday ? "Today’s birds will appear here as soon as we hear them." : "Swipe for another day, or tap Today."))
        }
    }
}

struct CardPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct BirdCard: View {
    let bird: Bird
    let refreshed: Date
    let compact: Bool

    var body: some View {
        VStack(spacing: 0) {
            BirdPhoto(bird: bird, refreshed: refreshed)
                .aspectRatio(1.42, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(alignment: .topLeading) {
                    HStack(spacing: 5) {
                        Image(systemName: "waveform")
                        Text("\(bird.count)").monospacedDigit()
                    }
                    .font(.system(size: compact ? 13 : 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Color.ink.opacity(0.84), in: Capsule())
                    .padding(10)
                }
            Text(bird.name)
                .font(.system(size: compact ? 16 : 21, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
                .lineLimit(2).minimumScaleFactor(0.76)
                .padding(.horizontal, 5)
                .frame(maxWidth: .infinity, minHeight: compact ? 48 : 59, maxHeight: compact ? 48 : 59)
        }
        .padding([.horizontal, .top], 5)
        .background(.white, in: RoundedRectangle(cornerRadius: 23, style: .continuous))
        .shadow(color: Color.ink.opacity(0.09), radius: 8, y: 4)
        .contentShape(Rectangle())
    }
}
