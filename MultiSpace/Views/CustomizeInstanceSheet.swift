import SwiftUI

struct CustomizeInstanceSheet: View {
    @Environment(\.dismiss) private var dismiss

    let instance: SpaceInstance
    let onSave: (String, SpaceColor, SpaceIcon) -> Void

    @State private var name: String
    @State private var selectedColor: SpaceColor
    @State private var selectedIcon: SpaceIcon

    init(instance: SpaceInstance, onSave: @escaping (String, SpaceColor, SpaceIcon) -> Void) {
        self.instance = instance
        self.onSave = onSave
        _name = State(initialValue: instance.name)
        _selectedColor = State(initialValue: instance.color)
        _selectedIcon = State(initialValue: instance.icon)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Identificação") {
                    TextField("Nome (ex: Amazon 01)", text: $name)
                }

                Section("Cor do perfil") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 14) {
                        ForEach(SpaceColor.allCases) { color in
                            Button {
                                selectedColor = color
                            } label: {
                                VStack(spacing: 4) {
                                    Circle()
                                        .fill(color.swiftUIColor)
                                        .frame(width: 34, height: 34)
                                        .overlay(
                                            Circle()
                                                .stroke(.white, lineWidth: selectedColor == color ? 3 : 0)
                                        )
                                    Text(color.labelPt)
                                        .font(.caption2)
                                        .foregroundStyle(MultiSpacePalette.textSecondary)
                                        .lineLimit(1)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section("Ícone do perfil") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                        ForEach(SpaceIcon.allCases) { icon in
                            let isSelected = selectedIcon == icon
                            Button {
                                selectedIcon = icon
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: icon.rawValue)
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .frame(width: 44, height: 44)
                                        .background(isSelected ? selectedColor.swiftUIColor : MultiSpacePalette.surfaceElevated)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(isSelected ? Color.white : MultiSpacePalette.surfaceBorder, lineWidth: 1)
                                        )
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    Text(icon.labelPt)
                                        .font(.caption2)
                                        .foregroundStyle(MultiSpacePalette.textSecondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 6)
                }
            }
            .scrollContentBackground(.hidden)
            .background(MultiSpacePalette.midnightBackground)
            .navigationTitle("Personalizar instância")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") {
                        onSave(name, selectedColor, selectedIcon)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
