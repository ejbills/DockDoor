import Defaults
import SwiftUI

struct FirstTimePermissionsTabView: View {
    var nextTab: () -> Void
    @Default(.disableImagePreview) private var disableImagePreview
    @StateObject private var permissionsChecker = PermissionsChecker()
    @State private var showsRationale = false

    var body: some View {
        VStack(spacing: 12) {
            Text("Let's set things up")
                .font(.title)
                .fontWeight(.bold)

            VStack(spacing: 4) {
                Text(SystemPreferencesHelper.requiresManualGrant
                    ? String(localized: "Click each button below to open System Settings. A guide stays beside it for the steps.", comment: "Onboarding permissions instruction on macOS 27.3 and later")
                    : String(localized: "Click each button below to open System Settings."))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                HStack(spacing: 6) {
                    Text("No data ever leaves your device.")
                        .foregroundColor(.secondary)
                    Button(String(localized: "Why does DockDoor need these?", comment: "Button that shows why DockDoor needs its permissions")) {
                        showsRationale = true
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.accentColor)
                    .popover(isPresented: $showsRationale, arrowEdge: .bottom) {
                        PermissionRationaleView()
                            .padding(16)
                            .frame(width: 380)
                    }
                }
                .font(.subheadline)

                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                        .font(.caption)
                    Text("When macOS asks to quit, click \"Later\" — we'll restart at the end")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            }

            VStack(spacing: 10) {
                EnabledActionRowView(
                    title: SystemPreferencesHelper.accessibilityName,
                    description: String(localized: "For dock hover and window switching"),
                    isGranted: permissionsChecker.accessibilityPermission,
                    iconName: "accessibility",
                    action: { SystemPreferencesHelper.openAccessibilityPreferences() },
                    disableShine: false
                )

                EnabledActionRowView(
                    title: SystemPreferencesHelper.screenRecordingName,
                    description: String(localized: "Optional — for window preview images"),
                    isGranted: permissionsChecker.screenRecordingPermission,
                    iconName: "record.circle",
                    action: { SystemPreferencesHelper.openScreenRecordingPreferences() },
                    disableShine: false
                )
            }

            Spacer().frame(height: 4)

            VStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    Text("Permission changes may not appear here until the app restarts")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Button(action: continueToNextTab) {
                    HStack {
                        Text("Continue")
                        Image(systemName: "arrow.right")
                    }
                }
                .buttonStyle(AccentButtonStyle())
            }
        }
        .padding(.horizontal, 32)
        .padding(.vertical, 16)
    }

    private func continueToNextTab() {
        if !permissionsChecker.screenRecordingPermission {
            disableImagePreview = true
        }
        nextTab()
    }
}

#Preview {
    FirstTimePermissionsTabView(nextTab: {})
}
