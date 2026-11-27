import SwiftUI

struct StickyNotesView: View {
    @EnvironmentObject var appState: AppState
    @State private var newNoteText: String = ""
    @State private var authorText: String = ""
    @State private var selectedColorHex: String = HubTheme.postItPalette[0]

    var body: some View {
        VStack(spacing: 10) {
            // Quick Note Composer
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    TextField("Escribir recado familiar...", text: $newNoteText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(HubTheme.textPrimary)
                        .padding(.horizontal, 12)
                        .frame(height: 50)
                        .background(HubTheme.surfaceElevated)
                        .cornerRadius(12)
                        .onSubmit { addNote() }

                    Button { addNote() } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 20, weight: .black))
                            .foregroundColor(.black)
                            .frame(width: 52, height: 50)
                            .background(HubTheme.accentWarm)
                            .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 8) {
                    TextField("Firma (ej. Mamá)", text: $authorText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 14))
                        .foregroundColor(HubTheme.textPrimary)
                        .padding(.horizontal, 10)
                        .frame(height: 36)
                        .background(HubTheme.surfaceElevated)
                        .cornerRadius(10)

                    HStack(spacing: 6) {
                        ForEach(HubTheme.postItPalette, id: \.self) { hex in
                            Button {
                                selectedColorHex = hex
                            } label: {
                                Circle()
                                    .fill(Color(hex: hex))
                                    .frame(width: 28, height: 28)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white, lineWidth: selectedColorHex == hex ? 3 : 0)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            ScrollView {
                LazyVStack(spacing: 10) {
                    if appState.stickyNotes.isEmpty {
                        Text("Pizarrón limpio · Escribí un recado arriba")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(HubTheme.textSecondary)
                            .padding(.vertical, 40)
                    } else {
                        ForEach(appState.stickyNotes) { note in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(alignment: .top) {
                                    Text(note.text)
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(Color(hex: "1E293B"))
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer()
                                    Button {
                                        appState.stickyNotes.removeAll { $0.id == note.id }
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 22))
                                            .foregroundColor(Color(hex: "334155").opacity(0.7))
                                    }
                                    .buttonStyle(.plain)
                                }

                                if !note.author.isEmpty {
                                    Text("— \(note.author)")
                                        .font(.system(size: 13, weight: .heavy))
                                        .foregroundColor(Color(hex: "334155"))
                                }
                            }
                            .padding(14)
                            .background(Color(hex: note.colorHex))
                            .cornerRadius(14)
                        }
                    }
                }
            }
        }
    }

    private func addNote() {
        let clean = newNoteText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        let note = StickyNote(
            text: clean,
            author: authorText.trimmingCharacters(in: .whitespacesAndNewlines),
            colorHex: selectedColorHex
        )
        appState.stickyNotes.insert(note, at: 0)
        newNoteText = ""
    }
}
