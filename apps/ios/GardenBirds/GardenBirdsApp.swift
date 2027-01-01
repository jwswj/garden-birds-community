import SwiftUI

@main
struct GardenBirdsApp: App {
    var body: some Scene {
        WindowGroup { GardenRoot() }
    }
}

struct GardenRoot: View {
    @State private var settings = ConnectionStore.shared.current == nil

    var body: some View {
        if settings {
            ConnectionView { settings = false }
        } else {
            ContentView(configure: { settings = true }, preview: ConnectionStore.shared.current == nil)
        }
    }
}

struct ConnectionView: View {
    let done: () -> Void
    @State private var connected = ConnectionStore.shared.current != nil
    @State private var address = ConnectionStore.shared.current?.base.absoluteString ?? ""
    @State private var key = ""
    @State private var photos = ConnectionStore.shared.current?.onlinePhotos ?? false
    @State private var zone = GardenDay.zone.identifier
    @State private var checking = false
    @State private var error: String?
    @Environment(\.scenePhase) private var phase

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image("Wren").resizable().scaledToFit().frame(height: 104).accessibilityHidden(true)
                Text("Garden Birds").font(.system(size: 36, weight: .heavy, design: .rounded))
                Text("Connect to your garden").font(.title2.bold())
                VStack(alignment: .leading, spacing: 16) {
                    Text("Viewer address").bold()
                    TextField("https://birds.example.org", text: $address)
                        .keyboardType(.URL).textContentType(.URL).accessibilityIdentifier("viewerAddress")
                    SecureField("Viewer key", text: $key).accessibilityIdentifier("viewerKey")
                    Text("Use the read-only viewer address and key. Keep camera links and admin passwords out of the app.")
                        .font(.footnote)
                    Divider()
                    Picker("Garden time zone", selection: $zone) {
                        ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { id in
                            Text(id.replacingOccurrences(of: "_", with: " ")).tag(id)
                        }
                    }.pickerStyle(.menu)
                    Toggle("Extra photos from iNaturalist", isOn: $photos)
                    Text("Optional. Requests share species names, photo identifiers and your internet address with photo providers.")
                        .font(.footnote)
                }
                .autocorrectionDisabled().textInputAutocapitalization(.never)
                .textFieldStyle(.roundedBorder)
                .padding(20).background(.white, in: RoundedRectangle(cornerRadius: 22))
                if let error { Text(error).font(.callout.bold()).foregroundStyle(.red) }
                Button {
                    checking = true
                    Task { await connect() }
                } label: {
                    Text(checking ? "Checking…" : "Test and connect")
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 54)
                        .background(Color.sunflower, in: Capsule())
                }.buttonStyle(.plain)
                if connected {
                    Button("Back to birds", action: done)
                    Button("Forget this garden", role: .destructive) {
                        if ConnectionStore.shared.forget() {
                            connected = false
                            key = ""
                            address = ""
                            photos = false
                            zone = TimeZone.current.identifier
                            error = nil
                        } else { error = "Couldn’t remove this connection. Unlock the device and retry." }
                    }
                } else {
                    Button("Explore a sample garden", action: done).accessibilityIdentifier("sample")
                    Text("Four sample birds and field notes. Photos, recordings and quizzes need a connected garden.")
                        .font(.footnote).multilineTextAlignment(.center)
                }
            }.disabled(checking)
            .frame(maxWidth: 500).padding(24).frame(maxWidth: .infinity)
        }
        .background(LinearGradient(colors: [.mint.opacity(0.23), .mist], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .fontDesign(.rounded).foregroundStyle(Color.ink).tint(Color.lagoon)
        .preferredColorScheme(.light)
        .onChange(of: phase) { if phase == .background { key = "" } }
    }

    @MainActor private func connect() async {
        defer { checking = false }
        error = nil
        let token = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = BirdNET.endpoint(address), token.range(of: "^[0-9a-f]{64}$", options: .regularExpression) != nil else {
            error = "Enter an HTTPS address and the 64-character viewer key."
            return
        }
        let client = BirdNET(base: url, key: token, onlinePhotos: photos)
        do {
            try await client.check()
            try ConnectionStore.shared.save(client, zone: zone)
            key = ""
            done()
        } catch {
            self.error = "Couldn’t connect. Check the viewer address, key, certificate and local network access."
        }
    }
}
