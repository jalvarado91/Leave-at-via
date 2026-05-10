import SwiftUI
import LeaveAtViaKit

struct SettingsView: View {
    @State private var apiKeyInput = ""
    @State private var apiKeySaved = false
    @State private var showAPIKey = false
    @State private var walkingSpeed = AppGroupDefaults.walkingSpeedMPS
    @State private var bufferMinutes = Double(AppGroupDefaults.bufferMinutes)

    private var hasAPIKey: Bool {
        KeychainService.load(key: KeychainService.claudeAPIKeyName) != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                // ── Claude API Key ─────────────────────────────────────────
                Section {
                    if showAPIKey {
                        TextField("sk-ant-…", text: $apiKeyInput)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                    } else {
                        SecureField("sk-ant-…", text: $apiKeyInput)
                    }

                    HStack {
                        Button(showAPIKey ? "Hide" : "Show") {
                            showAPIKey.toggle()
                        }
                        .font(.caption)
                        Spacer()
                        if hasAPIKey {
                            Button("Remove", role: .destructive) {
                                KeychainService.delete(key: KeychainService.claudeAPIKeyName)
                                apiKeyInput = ""
                                apiKeySaved = false
                            }
                            .font(.caption)
                        }
                        Button("Save") { saveAPIKey() }
                            .disabled(apiKeyInput.isEmpty)
                    }

                    if apiKeySaved {
                        Label("API key saved", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .font(.caption)
                    }
                } header: {
                    Text("Claude API Key")
                } footer: {
                    Text("Used for smarter event extraction from screenshots. Without a key, on-device rule-based parsing is used. Your key is stored securely in the iOS Keychain and only sent to api.anthropic.com.")
                }

                // ── Walking Speed ─────────────────────────────────────────
                Section {
                    Picker("Walking speed", selection: $walkingSpeed) {
                        Text("Slow (4 km/h)").tag(1.1)
                        Text("Average (5 km/h)").tag(1.4)
                        Text("Fast (6 km/h)").tag(1.7)
                    }
                    .onChange(of: walkingSpeed) { AppGroupDefaults.walkingSpeedMPS = walkingSpeed }
                } header: {
                    Text("Walking Speed")
                } footer: {
                    Text("Used to calculate how long it takes you to walk to a stop.")
                }

                // ── Buffer ────────────────────────────────────────────────
                Section {
                    Stepper("\(Int(bufferMinutes)) min buffer", value: $bufferMinutes, in: 0...30, step: 5)
                        .onChange(of: bufferMinutes) { AppGroupDefaults.bufferMinutes = Int(bufferMinutes) }
                } header: {
                    Text("Default Buffer")
                } footer: {
                    Text("Extra minutes subtracted from your leave-by time as a safety margin.")
                }

                // ── About ─────────────────────────────────────────────────
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .onAppear {
                apiKeyInput = KeychainService.load(key: KeychainService.claudeAPIKeyName) ?? ""
                walkingSpeed = AppGroupDefaults.walkingSpeedMPS
                bufferMinutes = Double(AppGroupDefaults.bufferMinutes)
            }
        }
    }

    private func saveAPIKey() {
        guard !apiKeyInput.isEmpty else { return }
        try? KeychainService.save(key: KeychainService.claudeAPIKeyName, value: apiKeyInput)
        apiKeySaved = true
    }
}
