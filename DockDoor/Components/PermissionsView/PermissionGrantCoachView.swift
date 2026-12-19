import AppKit
import SwiftUI

struct PermissionRationaleView: View {
    private var points: [(icon: String, text: String)] {
        [
            ("macwindow.on.rectangle", String(localized: "DockDoor lists your open windows and switches, moves and closes them when you ask. macOS only lets an app do that with this permission, and offers nothing narrower.", comment: "Why DockDoor needs its permissions")),
            ("exclamationmark.bubble", String(localized: "macOS shows the same warnings for every app that asks. They list everything the permission could allow, not what DockDoor does.", comment: "Why DockDoor needs its permissions")),
            ("eye.slash", String(localized: "DockDoor does not read your messages, emails, documents or passwords. Window titles and preview images are only used to draw the panels you see, and previews are never saved.", comment: "Why DockDoor needs its permissions")),
            ("lock.shield", String(localized: "No account, no analytics, no tracking. What DockDoor sees stays on your Mac, and its code is open source, so anyone can check.", comment: "Why DockDoor needs its permissions")),
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "Why DockDoor needs these permissions", comment: "Title above the reasons DockDoor needs its permissions"))
                .font(.headline)
            ForEach(points, id: \.text) { point in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Image(systemName: point.icon)
                        .foregroundStyle(Color.green)
                        .frame(width: 20)
                    Text(point.text)
                        .font(.callout)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

struct PermissionGrantCoachView: View {
    @ObservedObject var coach: PermissionGrantCoach
    @State private var showsRationale = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            if coach.isGranted {
                Label(String(localized: "Allowed. You're all set.", comment: "Permission guide panel success"), systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(Color.green)
            } else if let recovery = coach.recovery {
                PermissionGrantCoachWrongTurn(recovery: recovery)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(coach.flow.signals.enumerated()), id: \.offset) { index, signal in
                        PermissionGrantCoachStep(flow: coach.flow, signal: signal, index: index, currentIndex: coach.stepIndex)
                    }
                }

                Label(footnote, systemImage: "lock.shield.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button(action: { showsRationale.toggle() }) {
                    Label(String(localized: "Why does DockDoor need this?", comment: "Button that shows why DockDoor needs its permissions"), systemImage: showsRationale ? "chevron.down" : "chevron.right")
                        .font(.footnote.weight(.semibold))
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)

                if showsRationale {
                    PermissionRationaleView()
                }
            }
        }
        .padding(14)
        .frame(width: coach.width, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.primary.opacity(0.12), lineWidth: 1))
    }

    private var title: String {
        switch coach.flow {
        case .accessibility: String(localized: "Allow DockDoor", comment: "Permission guide panel title")
        case .screenRecording: String(localized: "Turn On Screen Recording", comment: "Permission guide panel title for Screen Recording")
        }
    }

    private var footnote: String {
        switch coach.flow {
        case .accessibility: String(localized: "DockDoor is open source. Nothing it sees leaves your Mac.", comment: "Permission guide panel privacy note")
        case .screenRecording: String(localized: "Used for window previews. Nothing is recorded or sent anywhere.", comment: "Permission guide panel privacy note for Screen Recording")
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 22, height: 22)
            Text(title)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button(action: coach.close) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help(String(localized: "Close", comment: "Permission guide panel close button"))
        }
    }
}

private struct PermissionGrantCoachWrongTurn: View {
    let recovery: PermissionGrantCoach.Recovery

    private var instruction: String {
        switch recovery {
        case .perAppList:
            String(localized: "Click Done and enter your Mac password. That removes DockDoor from the list so you can add it again.", comment: "Permission guide wrong turn recovery")
        case .removing:
            String(localized: "Enter your Mac password to remove DockDoor from the list. Then click + again and pick Override System Protections, the button on the left.", comment: "Permission guide wrong turn recovery")
        case .stillListed:
            String(localized: "DockDoor is still in the list with no access. Select it, click the minus button and enter your Mac password. Then click + again and pick Override System Protections.", comment: "Permission guide wrong turn recovery")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(String(localized: "That was Choose Apps", comment: "Permission guide wrong turn title"), systemImage: "arrow.uturn.backward.circle.fill")
                .font(.headline)
                .foregroundStyle(Color.orange)
            Text(String(localized: "It only gives temporary access to one app at a time, so DockDoor can't work with it.", comment: "Permission guide wrong turn explanation"))
            Text(instruction)
        }
        .font(.callout)
        .fixedSize(horizontal: false, vertical: true)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}

private struct PermissionGrantCoachStep: View {
    let flow: PermissionGrantCoach.Flow
    let signal: SettingsGrantSignal
    let index: Int
    let currentIndex: Int?

    private var isCurrent: Bool {
        currentIndex == index
    }

    private var isDone: Bool {
        currentIndex.map { index < $0 } ?? false
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            marker
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(isCurrent ? .headline : .body)
                    .foregroundStyle(isCurrent || currentIndex == nil ? Color.primary : Color.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if isCurrent {
                    if signal == .picker {
                        draggableApp
                    }
                    ForEach(instructions, id: \.self) { instruction in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(verbatim: "\u{2022}")
                            Text(instruction)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .font(.callout)
                    }
                    if let reassurance {
                        Label(reassurance, systemImage: "lock.shield.fill")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 2)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(isCurrent ? 8 : 0)
        .background(isCurrent ? Color.accentColor.opacity(0.14) : Color.clear, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    @ViewBuilder
    private var marker: some View {
        if isDone {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Color.green)
                .frame(width: 20)
        } else {
            Text(verbatim: "\(index + 1)")
                .font(.callout.weight(.semibold).monospacedDigit())
                .foregroundStyle(isCurrent ? Color.white : Color.secondary)
                .frame(width: 20, height: 20)
                .background(isCurrent ? Color.accentColor : Color.primary.opacity(0.10), in: Circle())
        }
    }

    private var draggableApp: some View {
        HStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 52, height: 52)
            Label(String(localized: "Drag me", comment: "Permission guide panel label on the draggable app icon"), systemImage: "hand.draw")
                .font(.callout.weight(.semibold))
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .contentShape(Rectangle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 5).onChanged { _ in
                AppBundleDragSource.begin()
            }
        )
    }

    private var folder: String {
        Bundle.main.bundleURL.deletingLastPathComponent().lastPathComponent
    }

    private var title: String {
        switch signal {
        case .list:
            flow == .screenRecording
                ? String(localized: "Click the first + button", comment: "Permission guide step title for Screen Recording")
                : String(localized: "Click the + button", comment: "Permission guide step title")
        case .picker: String(localized: "Add DockDoor", comment: "Permission guide step title")
        case .choice: String(localized: "Click Override System Protections", comment: "Permission guide step title")
        case .warnings: String(localized: "Click all five OK buttons", comment: "Permission guide step title")
        case .password: String(localized: "Enter your Mac password", comment: "Permission guide step title")
        case .confirm: String(localized: "Click Later", comment: "Permission guide step title for Screen Recording")
        case .perAppList: ""
        }
    }

    private var instructions: [String] {
        switch signal {
        case .list:
            flow == .screenRecording
                ? [
                    String(localized: "It is under the top list, titled Screen & System Audio Recording.", comment: "Permission guide instruction for Screen Recording"),
                    String(localized: "Don't use the + under System Audio Recording Only.", comment: "Permission guide instruction for Screen Recording"),
                ]
                : [
                    String(localized: "It is just below the list of apps in System Settings.", comment: "Permission guide instruction"),
                    String(localized: "macOS doesn't add DockDoor by itself, so you add it once.", comment: "Permission guide instruction"),
                ]
        case .picker:
            [
                String(localized: "Drag the icon above onto the file window that just opened.", comment: "Permission guide instruction"),
                String(localized: "Click Add.", comment: "Permission guide instruction"),
                String(localized: "No drag? Select DockDoor in the \(folder) folder instead.", comment: "Permission guide instruction, the folder holding the app"),
            ] + (flow == .accessibility
                ? [String(localized: "If DockDoor is greyed out, it is already in the list. Click Cancel, select it in the list, click the minus button, then start again.", comment: "Permission guide instruction")]
                : [String(localized: "Enter your Mac password if macOS asks.", comment: "Permission guide instruction for Screen Recording")])
        case .choice:
            [
                String(localized: "It is the grey button on the left.", comment: "Permission guide instruction"),
                String(localized: "Do not click the blue Choose Apps button. It only gives temporary access to one app at a time, and DockDoor can't work that way.", comment: "Permission guide instruction"),
            ]
        case .warnings:
            [
                String(localized: "Each warning has a red OK button on its right. Click every one.", comment: "Permission guide instruction"),
                String(localized: "Scroll down inside the list to reach the rest. There are five in total.", comment: "Permission guide instruction"),
                String(localized: "Then click Allow System & App Protection Override at the bottom left. It only works once all five are clicked.", comment: "Permission guide instruction"),
            ]
        case .password:
            [
                String(localized: "Type the password you use to log in to this Mac, then press Return.", comment: "Permission guide instruction"),
                String(localized: "macOS asks for it before it changes this setting.", comment: "Permission guide instruction"),
            ]
        case .confirm:
            [String(localized: "Window previews turn on the next time DockDoor starts.", comment: "Permission guide instruction for Screen Recording")]
        case .perAppList:
            []
        }
    }

    private var reassurance: String? {
        switch signal {
        case .list where flow == .accessibility:
            String(localized: "DockDoor needs this to see your open windows and switch, move and close them. macOS has no narrower permission for it.", comment: "Permission guide reassurance on the first step")
        case .warnings:
            String(localized: "macOS shows these same five warnings for every app that asks for this permission. DockDoor does not use it to read your messages, emails, photos, passwords, or browsing history, only to manage your windows.", comment: "Permission guide reassurance beside the macOS warnings")
        case .password:
            String(localized: "DockDoor never sees your password.", comment: "Permission guide reassurance beside the password prompt")
        default:
            nil
        }
    }
}

/// An AppKit drag of the app bundle itself; SwiftUI's onDrag would hand the file picker a staged copy.
private final class AppBundleDragSource: NSObject, NSDraggingSource {
    private static let imageSide: CGFloat = 48
    private static let source = AppBundleDragSource()

    static func begin() {
        guard let event = NSApp.currentEvent,
              event.type == .leftMouseDragged,
              let window = event.window,
              let view = window.contentView
        else { return }

        let url = Bundle.main.bundleURL
        let location = view.convert(event.locationInWindow, from: nil)
        let frame = NSRect(x: location.x - imageSide / 2, y: location.y - imageSide / 2, width: imageSide, height: imageSide)
        let item = NSDraggingItem(pasteboardWriter: url as NSURL)
        item.setDraggingFrame(frame, contents: NSWorkspace.shared.icon(forFile: url.path))
        view.beginDraggingSession(with: [item], event: event, source: source)

        let eventNumber = event.eventNumber
        DispatchQueue.main.async {
            endPress(in: window, eventNumber: eventNumber)
        }
    }

    func draggingSession(_: NSDraggingSession, sourceOperationMaskFor _: NSDraggingContext) -> NSDragOperation {
        [.copy, .link, .generic]
    }

    // The drag session swallows the real mouse-up, so SwiftUI would keep the press open without this one.
    private static func endPress(in window: NSWindow, eventNumber: Int) {
        guard let mouseUp = NSEvent.mouseEvent(
            with: .leftMouseUp,
            location: NSPoint(x: -100_000, y: -100_000),
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber,
            context: nil,
            eventNumber: eventNumber,
            clickCount: 1,
            pressure: 0
        ) else { return }
        window.sendEvent(mouseUp)
    }
}
