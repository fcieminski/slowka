import SwiftUI
import Sync

struct SyncSettings: View {
    @Bindable var sync: SyncModel
    @State private var password = ""

    var body: some View {
        Form {
            if let connection = sync.connection, !sync.isSignedOut {
                status(of: connection)
            } else {
                signIn
            }
            if sync.connection != nil { disconnecting }
        }
        .formStyle(.grouped)
    }

    private func status(of connection: SyncConnection) -> some View {
        Section {
            LabeledContent {
                Button("Synchronizuj teraz") { Task { await sync.sync() } }
                    .disabled(sync.isWorking)
            } label: {
                Text("Połączono jako \(connection.email)")
                Text(connection.server.absoluteString)
                if let lastSync = sync.lastSync { Text("Ostatnia synchronizacja: \(DayText.dayAndTime(lastSync))") }
            }
            if let problem = sync.problem {
                failure(problem)
                Text(TEXTS.WAITING)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var disconnecting: some View {
        Section {
            LabeledContent {
                Button("Odłącz") { Task { await sync.disconnect() } }
                    .disabled(sync.isWorking)
            } label: {
                Text("Wyłącz synchronizację")
                Text(TEXTS.DISCONNECTING)
            }
        }
    }

    private var signIn: some View {
        Section {
            LabeledContent {
                EmptyView()
            } label: {
                Text(TEXTS.PURPOSE)
                Text(TEXTS.PURPOSE_DETAILS)
            }
            TextField("Adres serwera", text: $sync.address)
            TextField("E-mail", text: $sync.email)
            SecureField("Hasło", text: $password)
                .onSubmit(connect)
            if let problem = sync.problem { failure(problem) }
            HStack {
                Spacer()
                if sync.isWorking {
                    ProgressView()
                        .controlSize(.small)
                }
                Button("Połącz", action: connect)
                    .disabled(sync.isWorking || sync.email.isEmpty || password.isEmpty)
            }
        } footer: {
            HStack {
                Text(TEXTS.ACCOUNT_HINT)
                    .foregroundStyle(.secondary)
                if let website = URL(serverAddress: sync.address) {
                    Link("Otwórz stronę", destination: website)
                        .font(.footnote)
                }
            }
        }
    }

    private func failure(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(COLORS.REVIEW)
    }

    private func connect() {
        Task {
            await sync.connect(to: sync.address, email: sync.email, password: password)
            if sync.connection != nil, !sync.isSignedOut { password = "" }
        }
    }
}
