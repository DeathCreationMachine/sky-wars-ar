import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @ObservedObject private var audio: AudioManager
    @Environment(\.dismiss) private var dismiss

    init(model: AppModel) {
        self.model = model
        self.audio = model.audio
    }

    var body: some View {
        NavigationStack {
            ZStack {
                SciFiBackdrop(showGrid: false)
                Form {
                    Section("Audio") {
                        Toggle("Sound Effects", isOn: $audio.sfxEnabled)
                        Toggle("Background Music", isOn: $audio.musicEnabled)
                    }
                    Section("Comfort & Haptics") {
                        Toggle("Tactile Haptics", isOn: Binding(
                            get: { model.profile.safety.hapticsEnabled },
                            set: {
                                model.profile.safety.hapticsEnabled = $0
                                model.persist()
                            }
                        ))
                        Toggle("Reduced Screen Flashes", isOn: Binding(
                            get: { model.profile.safety.reducedFlashes },
                            set: {
                                model.profile.safety.reducedFlashes = $0
                                model.persist()
                            }
                        ))
                    }
                    Section("AR Privacy & Safety") {
                        Text("Sky Wars AR : Laser Tag processes camera tracking 100% on-device. Always play in an open area clear of obstacles.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
