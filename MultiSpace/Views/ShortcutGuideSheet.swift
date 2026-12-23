import SwiftUI
import UIKit

/// Guia interativo para fixar um atalho real desta instância na Tela de Início do iPhone 12
/// usando o app oficial Atalhos da Apple (App Intents / URL scheme multispace://).
struct ShortcutGuideSheet: View {
    @Environment(\.dismiss) private var dismiss

    let instance: SpaceInstance
    @State private var copiedLink = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        Image(systemName: instance.icon.rawValue)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 52, height: 52)
                            .background(instance.color.swiftUIColor)
                            .clipShape(RoundedRectangle(cornerRadius: 14))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(instance.name)
                                .font(.headline)
                                .foregroundStyle(MultiSpacePalette.textPrimary)
                            Text("Abre direto neste contêiner isolado")
                                .font(.caption)
                                .foregroundStyle(MultiSpacePalette.textSecondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Link direto da instância")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(MultiSpacePalette.textSecondary)

                        Text(instance.deepLinkURL.absoluteString)
                            .font(.caption.monospaced())
                            .foregroundStyle(MultiSpacePalette.electricBlueBright)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(MultiSpacePalette.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button {
                        UIPasteboard.general.string = instance.deepLinkURL.absoluteString
                        copiedLink = true
                    } label: {
                        Label(
                            copiedLink ? "Link copiado!" : "Copiar link direto",
                            systemImage: copiedLink ? "checkmark.circle.fill" : "doc.on.doc"
                        )
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(copiedLink ? MultiSpacePalette.statusActiveGreen : MultiSpacePalette.electricBlue)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button {
                        if let shortcutsURL = URL(string: "shortcuts://create-shortcut") {
                            UIApplication.shared.open(shortcutsURL)
                        }
                    } label: {
                        Label("Abrir app Atalhos da Apple", systemImage: "square.stack.3d.forward.dottedline")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(MultiSpacePalette.electricBlueBright)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(MultiSpacePalette.surfaceElevated)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(MultiSpacePalette.electricBlue.opacity(0.6), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Como fixar na Tela de Início do iPhone 12:")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(MultiSpacePalette.textPrimary)

                        Text(
                            "1. Toque em \"Abrir app Atalhos da Apple\".\n" +
                            "2. Adicione a ação \"MultiSpace → Abrir instância no MultiSpace\" e informe \"\(instance.name)\" (ou use \"Abrir URL\" com o link copiado).\n" +
                            "3. Toque no menu compartilhar → \"Adicionar à Tela de Início\", escolha o nome \"\(instance.name)\" e a cor/ícone desejados."
                        )
                        .font(.caption)
                        .foregroundStyle(MultiSpacePalette.textSecondary)
                    }
                    .padding(14)
                    .background(MultiSpacePalette.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(16)
            }
            .background(MultiSpacePalette.surfaceDark)
            .navigationTitle("Atalho na Tela de Início")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Concluir") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
