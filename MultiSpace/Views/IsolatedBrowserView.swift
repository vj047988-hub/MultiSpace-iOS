import SwiftUI
import WebKit

/// Navegador isolado vinculado ao WKWebsiteDataStore(forIdentifier: instance.id) exclusivo desta instância.
/// Cookies, sessões de login, carrinho e configurações permanecem totalmente isolados e salvos após fechar o app.
struct IsolatedBrowserView: View {
    let instance: SpaceInstance
    let isolationEngine: WebKitIsolationControlling
    let onURLChanged: (URL) -> Void
    let onClearData: () async -> Void
    let onClose: () -> Void

    @StateObject private var controller = WebViewController()
    @State private var showClearConfirmation = false

    var body: some View {
        VStack(spacing: 0) {
            // Barra superior com identificação visual permanente da instância ativa
            HStack(spacing: 10) {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(MultiSpacePalette.textPrimary)
                        .frame(width: 34, height: 34)
                        .background(MultiSpacePalette.surfaceElevated)
                        .clipShape(Circle())
                }

                HStack(spacing: 8) {
                    Image(systemName: instance.icon.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 26, height: 26)
                        .background(instance.color.swiftUIColor)
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 4) {
                            Text(instance.name)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(MultiSpacePalette.textPrimary)
                                .lineLimit(1)
                            Image(systemName: "lock.shield.fill")
                                .font(.caption2)
                                .foregroundStyle(instance.color.swiftUIColor)
                        }
                        Text(controller.currentHost.isEmpty ? instance.domainDisplay : controller.currentHost)
                            .font(.caption2)
                            .foregroundStyle(MultiSpacePalette.textSecondary)
                            .lineLimit(1)
                    }
                }

                Spacer()

                Button {
                    controller.reload()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(MultiSpacePalette.electricBlueBright)
                        .frame(width: 34, height: 34)
                }

                Menu {
                    Button {
                        controller.load(url: instance.startURL)
                    } label: {
                        Label("Ir para página inicial", systemImage: "house")
                    }
                    Button(role: .destructive) {
                        showClearConfirmation = true
                    } label: {
                        Label("Limpar sessão desta instância", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.system(size: 18))
                        .foregroundStyle(MultiSpacePalette.textSecondary)
                        .frame(width: 34, height: 34)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(MultiSpacePalette.surfaceDark)

            if controller.isLoading {
                ProgressView(value: controller.estimatedProgress)
                    .tint(instance.color.swiftUIColor)
            }

            // WKWebView isolado
            IsolatedWKWebViewRepresentable(
                instance: instance,
                isolationEngine: isolationEngine,
                controller: controller,
                onURLChanged: onURLChanged
            )
            .ignoresSafeArea(edges: .bottom)

            // Barra inferior de navegação
            HStack {
                Button {
                    controller.goBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .disabled(!controller.canGoBack)
                .foregroundStyle(controller.canGoBack ? MultiSpacePalette.textPrimary : MultiSpacePalette.textMuted)

                Button {
                    controller.goForward()
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 17, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .disabled(!controller.canGoForward)
                .foregroundStyle(controller.canGoForward ? MultiSpacePalette.textPrimary : MultiSpacePalette.textMuted)

                HStack(spacing: 4) {
                    Circle()
                        .fill(MultiSpacePalette.statusActiveGreen)
                        .frame(width: 7, height: 7)
                    Text("Contêiner Isolado")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(MultiSpacePalette.textSecondary)
                }
                .frame(maxWidth: .infinity)

                Button {
                    controller.load(url: instance.startURL)
                } label: {
                    Image(systemName: "house")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .foregroundStyle(MultiSpacePalette.electricBlueBright)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(MultiSpacePalette.surfaceDark)
        }
        .background(MultiSpacePalette.midnightBackground)
        .confirmationDialog(
            "Limpar dados de \(instance.name)?",
            isPresented: $showClearConfirmation,
            titleVisibility: .visible
        ) {
            Button("Limpar sessão e cookies", role: .destructive) {
                Task {
                    await onClearData()
                    controller.load(url: instance.startURL)
                }
            }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Apenas esta instância será desconectada. Todas as outras instâncias continuarão logadas.")
        }
    }
}

@MainActor
final class WebViewController: ObservableObject {
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var isLoading = false
    @Published var estimatedProgress: Double = 0
    @Published var currentHost: String = ""

    fileprivate weak var webView: WKWebView?

    func goBack() { webView?.goBack() }
    func goForward() { webView?.goForward() }
    func reload() { webView?.reload() }
    func load(url: URL) { webView?.load(URLRequest(url: url)) }
}

private struct IsolatedWKWebViewRepresentable: UIViewRepresentable {
    let instance: SpaceInstance
    let isolationEngine: WebKitIsolationControlling
    let controller: WebViewController
    let onURLChanged: (URL) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller, onURLChanged: onURLChanged)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = isolationEngine.makeConfiguration(for: instance.id)
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.039, green: 0.055, blue: 0.09, alpha: 1.0)
        webView.scrollView.backgroundColor = webView.backgroundColor

        context.coordinator.observe(webView)
        controller.webView = webView
        webView.load(URLRequest(url: instance.activeURL))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        private let controller: WebViewController
        private let onURLChanged: (URL) -> Void
        private var progressObservation: NSKeyValueObservation?
        private var loadingObservation: NSKeyValueObservation?

        init(controller: WebViewController, onURLChanged: @escaping (URL) -> Void) {
            self.controller = controller
            self.onURLChanged = onURLChanged
        }

        func observe(_ webView: WKWebView) {
            progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] view, _ in
                Task { @MainActor in
                    self?.controller.estimatedProgress = view.estimatedProgress
                }
            }
            loadingObservation = webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
                Task { @MainActor in
                    self?.controller.isLoading = view.isLoading
                    self?.controller.canGoBack = view.canGoBack
                    self?.controller.canGoForward = view.canGoForward
                    self?.controller.currentHost = view.url?.host ?? ""
                }
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task { @MainActor in
                controller.canGoBack = webView.canGoBack
                controller.canGoForward = webView.canGoForward
                controller.currentHost = webView.url?.host ?? ""
                if let url = webView.url {
                    onURLChanged(url)
                }
            }
        }

        // Mantém links com target="_blank" dentro do mesmo contêiner isolado (nunca vaza para o Safari global)
        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                webView.load(URLRequest(url: url))
            }
            return nil
        }
    }
}
