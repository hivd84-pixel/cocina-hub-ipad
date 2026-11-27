import SwiftUI

/// Family Notepad / Sticky Notes Sheet opened from the Sense Hub Notepad card
struct StickyNotesSheetView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var newNoteText: String = ""
    @State private var authorText: String = ""
    @State private var selectedColorHex: String = SenseTheme.postItPalette[1]

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Label("Pizarrón Familiar", systemImage: "note.text")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(SenseTheme.ink)
                Spacer()
                Button { dismiss() } label: {
                    Text("Listo")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .frame(height: 44)
                        .background(SenseTheme.inkDeep)
                        .cornerRadius(12)
                }
                .buttonStyle(.plain)
            }

            // Composer
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    TextField("Escribir recado para la familia...", text: $newNoteText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 16))
                        .foregroundColor(SenseTheme.ink)
                        .padding(.horizontal, 14)
                        .frame(height: 48)
                        .background(SenseTheme.white)
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(SenseTheme.hairline, lineWidth: 1))
                        .onSubmit { addNote() }

                    Button { addNote() } label: {
                        Text("Agregar")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                            .frame(height: 48)
                            .background(SenseTheme.inkDeep)
                            .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 10) {
                    TextField("Firma (ej. Mamá)", text: $authorText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 14))
                        .foregroundColor(SenseTheme.ink)
                        .padding(.horizontal, 12)
                        .frame(height: 38)
                        .background(SenseTheme.white)
                        .cornerRadius(10)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(SenseTheme.hairline, lineWidth: 1))

                    HStack(spacing: 8) {
                        ForEach(SenseTheme.postItPalette, id: \.self) { hex in
                            Button { selectedColorHex = hex } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 30, height: 30)
                                    .overlay(Circle().stroke(SenseTheme.inkDeep, lineWidth: selectedColorHex == hex ? 2.5 : 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 12)], spacing: 12) {
                    ForEach(appState.stickyNotes) { note in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(alignment: .top) {
                                Text(note.text)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(SenseTheme.ink)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer()
                                Button {
                                    appState.stickyNotes.removeAll { $0.id == note.id }
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 20))
                                        .foregroundColor(SenseTheme.inkMuted)
                                }
                                .buttonStyle(.plain)
                            }
                            if !note.author.isEmpty {
                                Text("— \(note.author)")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(SenseTheme.inkSoft)
                            }
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, minHeight: 110, alignment: .topLeading)
                        .background(Color(hex: note.colorHex))
                        .cornerRadius(16)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(SenseTheme.hairline, lineWidth: 1))
                    }
                }
            }
        }
        .padding(22)
        #if os(macOS)
        .frame(width: 680, height: 500)
        #else
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #endif
        .background(SenseTheme.canvas)
    }

    private func addNote() {
        let clean = newNoteText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        appState.stickyNotes.insert(
            StickyNote(text: clean, author: authorText.trimmingCharacters(in: .whitespacesAndNewlines), colorHex: selectedColorHex),
            at: 0
        )
        newNoteText = ""
    }
}
