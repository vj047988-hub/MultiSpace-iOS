import SwiftUI

struct AddInstanceSheet: View {
    @Environment(\.dismiss) private var dismiss

    let onCreate: (String, URL, String?, SpaceColor?, SpaceIcon?, Bool) -> Void

    @State private var customAppName = ""
    @State private var customURLText = "https://"
    @State private var customError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Aplicativos compatíveis (prioridade Amazon)")
                        .font(.headline)
                        .foregroundStyle(MultiSpacePalette.textPrimary)

                    ForEach(AppTemplate.allTemplates) { template in
                        Button {
                            onCreate(
                                template.name,
                                template.url,
                                nil,
                                template.defaultColor,
                                template.defaultIcon,
                                template.isAmazonPriority
                            )
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: template.defaultIcon.rawValue)
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 42, height: 42)
                                    .background(template.defaultColor.swiftUIColor)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(template.name)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(MultiSpacePalette.textPrimary)
                                        if template.isAmazonPriority {
                                            Text("Prioritário")
                                                .font(.caption2.weight(.bold))
                                                .foregroundStyle(MultiSpacePalette.electricBlueBright)
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 2)
                                                .background(MultiSpacePalette.electricBlue.opacity(0.2))
                                                .clipShape(Capsule())
                                        }
                                    }
                                    Text(template.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(MultiSpacePalette.textSecondary)
                                }

                                Spacer()

                                Image(systemName: "plus.circle.fill")
                                    .font(.title3)
                                    .foregroundStyle(MultiSpacePalette.electricBlue)
                            }
                            .padding(12)
                            .background(MultiSpacePalette.surfaceElevated)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(
                                        template.isAmazonPriority
                                            ? MultiSpacePalette.electricBlue.opacity(0.55)
                                            : MultiSpacePalette.surfaceBorder,
                                        lineWidth: 1
                                    )
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }

                    Divider()
                        .overlay(MultiSpacePalette.surfaceBorder)
                        .padding(.vertical, 4)

                    Text("Adicionar outro serviço compatível (HTTPS)")
                        .font(.headline)
                        .foregroundStyle(MultiSpacePalette.textPrimary)

                    VStack(spacing: 10) {
                        TextField("Nome (ex: Loja Extra 01)", text: $customAppName)
                            .padding(12)
                            .background(MultiSpacePalette.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                        TextField("https://exemplo.com.br", text: $customURLText)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .padding(12)
                            .background(MultiSpacePalette.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 12))

                        if let customError {
                            Text(customError)
                                .font(.caption)
                                .foregroundStyle(MultiSpacePalette.statusErrorCoral)
                        }

                        Button {
                            let name = customAppName.trimmingCharacters(in: .whitespacesAndNewlines)
                            let rawURL = customURLText.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !name.isEmpty else {
                                customError = "Informe um nome para o aplicativo."
                                return
                            }
                            guard let parsed = URL(string: rawURL),
                                  parsed.scheme?.lowercased() == "https",
                                  parsed.host != nil else {
                                customError = "Informe uma URL HTTPS válida (ex.: https://www.amazon.com.br)."
                                return
                            }
                            onCreate(name, parsed, name, .indigo, .shield, false)
                            dismiss()
                        } label: {
                            Text("Criar instância personalizada")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(MultiSpacePalette.electricBlue)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                }
                .padding(16)
            }
            .background(MultiSpacePalette.surfaceDark)
            .navigationTitle("Adicionar aplicativo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fechar") { dismiss() }
                        .foregroundStyle(MultiSpacePalette.electricBlueBright)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
