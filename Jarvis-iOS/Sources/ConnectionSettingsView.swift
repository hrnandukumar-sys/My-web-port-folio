import SwiftUI

struct ConnectionSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var baseURL = UserDefaults.standard.string(forKey: "jarvis.gateway.baseURL") ?? ""
    @State private var token = KeychainStore.loadToken()
    @State private var saved = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Private gateway") {
                    TextField("https://your-pc.your-tailnet.ts.net", text: $baseURL)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                    SecureField("JARVIS API token", text: $token)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                Section {
                    Text("Paste the HTTPS address printed by the Tailscale Serve command on your Windows PC and the JARVIS_API_TOKEN from backend/.env.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text("The token is stored in iOS Keychain. The address is stored locally on this iPhone.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if saved {
                    Section {
                        Label("Connection settings saved", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                }
                Section {
                    Button("Save connection") {
                        let cleanedURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                        guard let url = URL(string: cleanedURL), url.scheme == "https", url.host != nil else {
                            saved = false
                            return
                        }
                        UserDefaults.standard.set(cleanedURL, forKey: "jarvis.gateway.baseURL")
                        saved = KeychainStore.saveToken(token.trimmingCharacters(in: .whitespacesAndNewlines))
                        if saved { dismiss() }
                    }
                    .disabled(baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    Button("Remove saved token", role: .destructive) {
                        KeychainStore.deleteToken()
                        token = ""
                        saved = false
                    }
                }
            }
            .navigationTitle("Connection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
