import SwiftUI

struct SettingsView: View {
    let capabilities: IOSDeviceCapabilities
    let instancesCount: Int
    let onRefresh: () -> Void
    let onOpenNativeAmazon: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                DiagnosticCard(title: "Diagnóstico real do iPhone", icon: "iphone") {
                    DiagRow(label: "Dispositivo", value: capabilities.deviceModel)
                    DiagRow(label: "Versão do iOS", value: "iOS \(capabilities.iosVersion)")
                    DiagRow(
                        label: "WKWebsiteDataStore(forIdentifier:)",
                        value: capabilities.supportsIsolatedWebKitContainers ? "Suportado (iOS 17+)" : "Indisponível",
                        highlight: MultiSpacePalette.statusActiveGreen
                    )
                    DiagRow(
                        label: "Armazenamento seguro",
                        value: capabilities.keychainProtected ? "Apple Keychain (Secure Enclave)" : "Local",
                        highlight: MultiSpacePalette.electricBlueBright
                    )
                    DiagRow(
                        label: "Instâncias cadastradas",
                        value: "\(instancesCount)"
                    )
                    DiagRow(
                        label: "Contêineres persistentes no iOS",
                        value: "\(capabilities.activeWebKitStoreUUIDs.count) ativos",
                        highlight: MultiSpacePalette.cyanAccent
                    )
                    DiagRow(
                        label: "App nativo Amazon Shopping",
                        value: capabilities.isNativeAmazonAppInstalled ? "Instalado (amzn://)" : "Não detectado",
                        highlight: capabilities.isNativeAmazonAppInstalled
                            ? MultiSpacePalette.statusActiveGreen
                            : MultiSpacePalette.statusWarningAmber
                    )
                }

                DiagnosticCard(title: "Limitações oficiais do iOS (Apple)", icon: "lock.shield") {
                    Text(capabilities.appleSandboxLimitationNote)
                        .font(.caption)
                        .foregroundStyle(MultiSpacePalette.textSecondary)

                    Text(
                        "• Cada instância criada no MultiSpace possui um UUID único vinculado ao WKWebsiteDataStore(forIdentifier:) do iOS 17+.\n" +
                        "• Cookies, tokens de login, carrinho e LocalStorage nunca se misturam entre Amazon 01, Amazon 02 e Amazon 03.\n" +
                        "• As sessões permanecem salvas mesmo após fechar o aplicativo ou reiniciar o iPhone 12.\n" +
                        "• O aplicativo oficial da Amazon na App Store jamais é modificado."
                    )
                    .font(.caption)
                    .foregroundStyle(MultiSpacePalette.textMuted)
                }

                DiagnosticCard(title: "Ações rápidas", icon: "bolt.shield") {
                    Button(action: onOpenNativeAmazon) {
                        Label("Abrir Amazon Shopping Nativo", systemImage: "arrow.up.right.square")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(MultiSpacePalette.electricBlue)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    Button(action: onRefresh) {
                        Label("Reverificar contêineres isolados", systemImage: "arrow.clockwise")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(MultiSpacePalette.electricBlueBright)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(MultiSpacePalette.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
            .padding(16)
        }
        .background(MultiSpacePalette.midnightBackground)
        .navigationTitle("Configurações e Isolamento")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct DiagnosticCard<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(MultiSpacePalette.textPrimary)
            Divider().overlay(MultiSpacePalette.surfaceBorder)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MultiSpacePalette.surfaceDark)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(MultiSpacePalette.surfaceBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

private struct DiagRow: View {
    let label: String
    let value: String
    var highlight: Color = MultiSpacePalette.textPrimary

    var body: some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(MultiSpacePalette.textSecondary)
            Spacer()
            Text(value)
                .font(.caption.weight(.bold))
                .foregroundStyle(highlight)
        }
    }
}
