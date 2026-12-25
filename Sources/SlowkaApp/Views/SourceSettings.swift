import SwiftUI

struct SourceSettings: View {
    let model: AppModel

    var body: some View {
        Form {
            Section("Słowniki wbudowane w aplikację") {
                ForEach(model.lexicon.sources, id: \.self) { source in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(source.name)
                        Text("\(source.license). Dane przetworzone i skrócone, pobrane \(source.downloadedOn).")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        link("Strona źródła", to: source.url)
                        link("Treść licencji", to: source.licenseURL)
                    }
                }
            }
            Section("Pozostałe") {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Kodowanie dźwięku MP3: LAME, licencja LGPL.")
                    link("Strona projektu", to: Self.LAME_PROJECT_PAGE)
                }
                Text("Odczyt obrazów, głosy i tłumaczenie zapasowe: macOS, bez wysyłania danych do internetu.")
                Text("Talie z wymową są tylko do własnego użytku, bo Apple nie pozwala udostępniać nagrań głosów systemowych.")
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder private func link(_ title: String, to address: String) -> some View {
        if let url = URL(string: address) {
            Link(title, destination: url)
                .font(.callout)
        }
    }
}
