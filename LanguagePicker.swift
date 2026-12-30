import SwiftUI

struct LanguagePickerView: View {
  @Binding var selectedCode: String
  @Environment(\.dismiss) private var dismiss
  @State private var query = ""

  private var filtered: [TinyLanguage] {
    let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !q.isEmpty else { return TinyLanguageCatalog.languages }
    return TinyLanguageCatalog.languages.filter { $0.matches(q) }
  }

  var body: some View {
    NavigationStack {
      List(filtered) { language in
        Button {
          selectedCode = language.code
          dismiss()
        } label: {
          HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
              Text(language.nativeName).foregroundStyle(.primary)
              Text(language.englishName).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if language.code == selectedCode {
              Image(systemName: "checkmark").foregroundStyle(.teal)
            } else if ModelStore.isInstalled(language.pack) {
              Text("Downloaded").font(.caption).foregroundStyle(.secondary)
            } else {
              Text(language.sizeText).font(.caption).foregroundStyle(.secondary)
            }
          }
        }
      }
      .listStyle(.plain)
      .searchable(
        text: $query, placement: .navigationBarDrawer(displayMode: .always),
        prompt: "Search language")
      .navigationTitle("Dictation language")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Done") { dismiss() }
        }
      }
    }
  }
}
