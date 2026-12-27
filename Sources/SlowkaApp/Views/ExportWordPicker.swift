import SwiftUI
import WordModel

struct ExportWordPicker: View {
    let model: AppModel
    @Binding var chosen: Set<Word.ID>

    var body: some View {
        List {
            ForEach(model.tabs.filter { $0 != .review }, id: \.self) { tab in
                let words = model.words(in: tab)
                DisclosureGroup {
                    ForEach(words, content: row)
                } label: {
                    Toggle(sources: areChosen(Set(words.map(\.id))), isOn: \.self) { title(of: tab, words) }
                }
            }
        }
        .listStyle(.bordered)
        .frame(height: LAYOUT.HEIGHT)
    }

    private func title(of tab: WordTab, _ words: [Word]) -> some View {
        let chosenCount = words.count { chosen.contains($0.id) }
        let isPart = chosenCount > 0 && chosenCount < words.count
        let count = Text(isPart ? "\(chosenCount) z \(words.count)" : "\(words.count)")
            .foregroundStyle(.secondary)
        return Text("\(tab.title)  \(count)")
    }

    private func row(_ word: Word) -> some View {
        Toggle(sources: areChosen([word.id]), isOn: \.self) {
            let reading = Text(word.reading)
                .foregroundStyle(.secondary)
            Text("\(word.headword)  \(reading)")
                .lineLimit(1)
        }
    }

    func areChosen(_ ids: Set<Word.ID>) -> [Binding<Bool>] {
        [
            Binding {
                chosen.isSuperset(of: ids)
            } set: {
                choose(ids, $0)
            },
            Binding {
                !chosen.isDisjoint(with: ids)
            } set: {
                choose(ids, $0)
            },
        ]
    }

    private func choose(_ ids: Set<Word.ID>, _ isOn: Bool) {
        if isOn {
            chosen.formUnion(ids)
        } else {
            chosen.subtract(ids)
        }
    }
}
