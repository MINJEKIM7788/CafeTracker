import SwiftUI

struct AddCafeView: View {
    @EnvironmentObject var store: CafeStore
    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var neighborhood = "Downtown Core"
    @State private var address = ""
    @State private var rating = 0
    @State private var visited = false
    @State private var notes = ""
    @State private var selectedTags: Set<String> = []

    var body: some View {
        NavigationStack {
            Form {
                Section("Cafe Info") {
                    TextField("Name", text: $name)
                    Picker("Neighborhood", selection: $neighborhood) {
                        ForEach(Cafe.torontoNeighborhoods, id: \.self) {
                            Text($0).tag($0)
                        }
                    }
                    TextField("Address (optional)", text: $address)
                }

                Section("Status") {
                    Toggle("Already visited", isOn: $visited)
                    if visited {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Rating")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            HStack(spacing: 6) {
                                ForEach(1...5, id: \.self) { star in
                                    Image(systemName: star <= rating ? "star.fill" : "star")
                                        .foregroundColor(.orange)
                                        .font(.title2)
                                        .onTapGesture { rating = star }
                                }
                                if rating > 0 {
                                    Button("Clear") { rating = 0 }
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Tags") {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(Cafe.availableTags, id: \.self) { tag in
                            TagToggleButton(tag: tag, isSelected: selectedTags.contains(tag)) {
                                if selectedTags.contains(tag) {
                                    selectedTags.remove(tag)
                                } else {
                                    selectedTags.insert(tag)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 80)
                }
            }
            .navigationTitle("Add Cafe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let cafe = Cafe(
                            name: name,
                            neighborhood: neighborhood,
                            address: address,
                            visited: visited,
                            personalRating: visited ? rating : 0,
                            notes: notes,
                            tags: Array(selectedTags)
                        )
                        store.add(cafe)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

struct TagToggleButton: View {
    let tag: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(tag)
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
                .background(isSelected ? Color.orange.opacity(0.2) : Color(white: 0.15))
                .foregroundColor(isSelected ? .orange : .gray)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(isSelected ? Color.orange : Color.clear, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}
