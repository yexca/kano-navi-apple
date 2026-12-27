import KanoNaviCore
import SwiftUI

/// Switches to another listed server in place: the servers in a menu, the
/// selected one checked. Selecting one starts Now over on it. Nothing shows
/// when there is no other server.
struct NowServerMenu: View {
    @Environment(AppSession.self) private var session: AppSession?

    var body: some View {
        if let session, session.servers.all.count > 1 {
            // As wide as its title, which wraps where the title does not
            // fit, at large text sizes.
            ViewThatFits(in: .horizontal) {
                menu(session)
                    .fixedSize()
                menu(session)
            }
        }
    }

    private func menu(_ session: AppSession) -> some View {
        Menu {
            Picker(selection: selection(in: session)) {
                ForEach(session.servers.all) { server in
                    server.nameText
                        .tag(server.id)
                }
            } label: {
                Text(.Now.switchServer)
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            Text(.Now.switchServer)
                .multilineTextAlignment(.center)
        }
        .buttonStyle(.bordered)
    }

    private func selection(in session: AppSession) -> Binding<ServiceServer.ID> {
        Binding {
            session.servers.selectedID
        } set: { id in
            session.select(id)
        }
    }
}
