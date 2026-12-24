import SwiftUI

@main
struct TailRemoteApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
    }
}

private struct RootView: View {
    @StateObject private var session = VNCSession()

    var body: some View {
        Group {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("--test-remote-gestures") {
                RemoteGestureTestView()
            } else if ProcessInfo.processInfo.arguments.contains("--test-credentials") {
                CredentialTestView()
            } else {
                connectionView
            }
            #else
            connectionView
            #endif
        }
        .environmentObject(session)
        .animation(.easeInOut(duration: 0.22), value: session.showsRemoteScreen)
        .onDisappear { session.disconnect() }
    }

    private var connectionView: some View {
        Group {
            if session.showsRemoteScreen {
                RemoteDesktopView()
            } else {
                ConnectView()
            }
        }
    }
}
