import SwiftUI

struct SafetySettingsView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("SAFETY")
                    .font(Theme.header)
                    .foregroundStyle(Theme.text)
                Spacer()
                GhostButton(title: "BACK") { model.go(.home) }
            }

            toggleRow(
                title: "REDUCED FLASHES",
                detail: "Muzzle flash and hit bloom stay off.",
                isOn: model.profile.safety.reducedFlashes
            ) {
                model.profile.safety.reducedFlashes.toggle()
                model.persist()
            }

            toggleRow(
                title: "HAPTICS",
                detail: "Fire and tag taps.",
                isOn: model.profile.safety.hapticsEnabled
            ) {
                model.profile.safety.hapticsEnabled.toggle()
                model.persist()
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("INDOOR PLAY")
                    .font(Theme.title)
                    .foregroundStyle(Theme.text)
                Text("Clear a path before you start. Keep the phone at chest height. Stop if anyone asks you to. Camera frames and person detection stay on this device and are never saved or uploaded.")
                    .font(Theme.body)
                    .foregroundStyle(Theme.muted)
                TacticalButton(
                    title: model.profile.safety.indoorSafetyAcknowledged ? "REMINDER ACKNOWLEDGED" : "ACKNOWLEDGE REMINDER"
                ) {
                    model.profile.safety.indoorSafetyAcknowledged = true
                    model.persist()
                }
            }
            .padding(14)
            .background(Theme.surface)
            .hairline()

            Spacer()
        }
        .padding(20)
        .background(Theme.bg)
    }

    private func toggleRow(title: String, detail: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(Theme.title)
                        .foregroundStyle(Theme.text)
                    Text(detail)
                        .font(Theme.body)
                        .foregroundStyle(Theme.muted)
                }
                Spacer()
                Text(isOn ? "ON" : "OFF")
                    .font(Theme.readout)
                    .foregroundStyle(isOn ? Theme.accent : Theme.muted)
            }
            .padding(14)
            .background(Theme.surface)
            .hairline()
        }
        .buttonStyle(.plain)
    }
}
