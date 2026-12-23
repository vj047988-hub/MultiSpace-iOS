import SwiftUI

struct DashboardView: View {
    @ObservedObject var viewModel: MultiSpaceViewModel

    @State private var showAddSheet = false
    @State private var showSettings = false
    @State private var editingInstance: SpaceInstance?
    @State private var shortcutInstance: SpaceInstance?
    @State private var clearingInstance: SpaceInstance?
    @State private var deletingInstance: SpaceInstance?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                MultiSpacePalette.midnightBackground
                    .ignoresSafeArea()

                ScrollView {
                    LazyVStack(spacing: 14) {
                        if let banner = viewModel.bannerMessage {
                            FeedbackBanner(message: banner) {
                                viewModel.dismissMessage()
                            }
                        }

                        iPhoneCapacityCard(
                            capabilities: viewModel.capabilities,
                            instanceCount: viewModel.instances.count,
                            onCreateAmazonInstance: {
                                viewModel.createInstance(
                                    appName: AppTemplate.amazonBrazil.name,
                                    url: AppTemplate.amazonBrazil.url,
                                    isAmazonPriority: true
                                )
                            },
                            onOpenNativeAmazon: {
                                viewModel.openNativeAmazonApp()
                            }
                        )

                        // Busca e filtros
                        VStack(spacing: 10) {
                            HStack(spacing: 8) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundStyle(MultiSpacePalette.textSecondary)
                                TextField(
                                    "Buscar instância (ex: Amazon 01, Amazon 02…)",
                                    text: $viewModel.searchQuery
                                )
                                .foregroundStyle(MultiSpacePalette.textPrimary)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(MultiSpacePalette.surfaceDark)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(MultiSpacePalette.surfaceBorder, lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 14))

                            HStack(spacing: 8) {
                                ForEach(SpaceFilter.allCases) { filter in
                                    let isSelected = viewModel.selectedFilter == filter
                                    Button {
                                        viewModel.selectedFilter = filter
                                    } label: {
                                        Text(filter.rawValue)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(
                                                isSelected ? MultiSpacePalette.electricBlueBright : MultiSpacePalette.textSecondary
                                            )
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 8)
                                            .background(
                                                isSelected
                                                    ? MultiSpacePalette.electricBlue.opacity(0.22)
                                                    : MultiSpacePalette.surfaceDark
                                            )
                                            .overlay(
                                                Capsule()
                                                    .stroke(
                                                        isSelected ? MultiSpacePalette.electricBlue : MultiSpacePalette.surfaceBorder,
                                                        lineWidth: 1
                                                    )
                                            )
                                            .clipShape(Capsule())
                                    }
                                }
                                Spacer()
                            }
                        }

                        // Cabeçalho das instâncias
                        HStack {
                            Text("Instâncias disponíveis (\(viewModel.filteredInstances.count))")
                                .font(.headline)
                                .foregroundStyle(MultiSpacePalette.textPrimary)
                            Spacer()
                            Text("Sessões independentes")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(MultiSpacePalette.electricBlueBright)
                        }
                        .padding(.top, 4)

                        if viewModel.filteredInstances.isEmpty {
                            EmptySpacesView {
                                showAddSheet = true
                            }
                        } else {
                            ForEach(viewModel.filteredInstances) { instance in
                                let status = viewModel.sessionStatuses[instance.id] ?? .readyNoSession
                                SpaceInstanceCard(
                                    instance: instance,
                                    status: status,
                                    onOpen: { viewModel.openInstance(instance) },
                                    onShortcut: { shortcutInstance = instance },
                                    onCustomize: { editingInstance = instance },
                                    onClearData: { clearingInstance = instance },
                                    onDelete: { deletingInstance = instance }
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 96)
                }

                // Botão flutuante para adicionar aplicativos / novas instâncias
                Button {
                    showAddSheet = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .bold))
                        Text("Adicionar app")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(
                            colors: [MultiSpacePalette.electricBlue, MultiSpacePalette.electricBlueDark],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .shadow(color: MultiSpacePalette.electricBlue.opacity(0.4), radius: 12, y: 6)
                }
                .padding(.trailing, 18)
                .padding(.bottom, 18)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(
                                    LinearGradient(
                                        colors: [MultiSpacePalette.electricBlueDark, MultiSpacePalette.electricBlue],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 32, height: 32)
                            Image(systemName: "square.stack.3d.up.fill")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text("MultiSpace")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(MultiSpacePalette.textPrimary)
                            Text("iPhone • Amazon Isolada")
                                .font(.caption2)
                                .foregroundStyle(MultiSpacePalette.electricBlueBright)
                        }
                    }
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        Task { await viewModel.refreshDiagnosticsAndStatuses() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundStyle(MultiSpacePalette.textSecondary)
                    }
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .foregroundStyle(MultiSpacePalette.electricBlueBright)
                    }
                }
            }
            .toolbarBackground(MultiSpacePalette.midnightBackground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationDestination(isPresented: $showSettings) {
                SettingsView(
                    capabilities: viewModel.capabilities,
                    instancesCount: viewModel.instances.count,
                    onRefresh: {
                        Task { await viewModel.refreshDiagnosticsAndStatuses() }
                    },
                    onOpenNativeAmazon: {
                        viewModel.openNativeAmazonApp()
                    }
                )
            }
        }
        .fullScreenCover(item: $viewModel.activeInstance, onDismiss: {
            Task { await viewModel.refreshDiagnosticsAndStatuses() }
        }) { active in
            IsolatedBrowserView(
                instance: active,
                isolationEngine: viewModel.isolationEngine,
                onURLChanged: { url in
                    viewModel.updateLastVisitedURL(for: active.id, url: url)
                },
                onClearData: {
                    await viewModel.clearInstanceData(active)
                },
                onClose: {
                    viewModel.activeInstance = nil
                }
            )
        }
        .sheet(isPresented: $showAddSheet) {
            AddInstanceSheet { appName, url, customName, color, icon, isAmazon in
                viewModel.createInstance(
                    appName: appName,
                    url: url,
                    customName: customName,
                    color: color,
                    icon: icon,
                    isAmazonPriority: isAmazon
                )
            }
        }
        .sheet(item: $editingInstance) { target in
            CustomizeInstanceSheet(instance: target) { name, color, icon in
                viewModel.renameAndCustomize(
                    instance: target,
                    newName: name,
                    newColor: color,
                    newIcon: icon
                )
            }
        }
        .sheet(item: $shortcutInstance) { target in
            ShortcutGuideSheet(instance: target)
        }
        .alert(
            "Limpar dados de \(clearingInstance?.name ?? "")?",
            isPresented: Binding(
                get: { clearingInstance != nil },
                set: { if !$0 { clearingInstance = nil } }
            )
        ) {
            Button("Limpar agora", role: .destructive) {
                if let target = clearingInstance {
                    Task { await viewModel.clearInstanceData(target) }
                }
                clearingInstance = nil
            }
            Button("Cancelar", role: .cancel) {
                clearingInstance = nil
            }
        } message: {
            Text("Os cookies, sessões e arquivos salvos desta instância serão apagados sem afetar nenhuma outra instância.")
        }
        .alert(
            "Excluir \(deletingInstance?.name ?? "")?",
            isPresented: Binding(
                get: { deletingInstance != nil },
                set: { if !$0 { deletingInstance = nil } }
            )
        ) {
            Button("Excluir instância", role: .destructive) {
                if let target = deletingInstance {
                    Task { await viewModel.deleteInstance(target) }
                }
                deletingInstance = nil
            }
            Button("Cancelar", role: .cancel) {
                deletingInstance = nil
            }
        } message: {
            Text("Esta ação apaga permanentemente esta instância e seu contêiner WebKit isolado no iPhone.")
        }
    }
}

private struct iPhoneCapacityCard: View {
    let capabilities: IOSDeviceCapabilities
    let instanceCount: Int
    let onCreateAmazonInstance: () -> Void
    let onOpenNativeAmazon: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Isolamento real no iPhone", systemImage: "shield.lefthalf.filled")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text("iOS \(capabilities.iosVersion)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(MultiSpacePalette.electricBlueBright)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(MultiSpacePalette.electricBlue.opacity(0.2))
                    .clipShape(Capsule())
            }

            HStack(spacing: 10) {
                MetricTile(title: "Instâncias", value: "\(instanceCount) ativas", color: MultiSpacePalette.statusActiveGreen)
                MetricTile(title: "Capacidade", value: "Múltiplas", color: MultiSpacePalette.electricBlueBright)
                MetricTile(title: "Keychain", value: capabilities.keychainProtected ? "Seguro" : "Local", color: MultiSpacePalette.cyanAccent)
            }

            Text(capabilities.isolationSummary)
                .font(.caption)
                .foregroundStyle(MultiSpacePalette.textSecondary)

            HStack(spacing: 10) {
                Button(action: onCreateAmazonInstance) {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle.fill")
                        Text("Nova Amazon")
                    }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(MultiSpacePalette.electricBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Button(action: onOpenNativeAmazon) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up.right.square")
                        Text(capabilities.isNativeAmazonAppInstalled ? "Amazon Nativo" : "App Store")
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(MultiSpacePalette.electricBlueBright)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(MultiSpacePalette.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(MultiSpacePalette.electricBlue.opacity(0.5), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [MultiSpacePalette.electricBlueDark.opacity(0.28), MultiSpacePalette.surfaceDark],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(MultiSpacePalette.electricBlue.opacity(0.4), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

private struct MetricTile: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(MultiSpacePalette.textMuted)
            Text(value)
                .font(.caption.weight(.bold))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(MultiSpacePalette.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct SpaceInstanceCard: View {
    let instance: SpaceInstance
    let status: SpaceSessionStatus
    let onOpen: () -> Void
    let onShortcut: () -> Void
    let onCustomize: () -> Void
    let onClearData: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let accent = instance.color.swiftUIColor

        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ZStack(alignment: .bottomTrailing) {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(MultiSpacePalette.surfaceElevated)
                        .frame(width: 52, height: 52)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(accent, lineWidth: 2)
                        )
                        .overlay(
                            Image(systemName: instance.icon.rawValue)
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(accent)
                        )

                    Image(systemName: "lock.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(accent)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(MultiSpacePalette.surfaceDark, lineWidth: 2))
                        .offset(x: 4, y: 4)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(instance.name)
                            .font(.headline)
                            .foregroundStyle(MultiSpacePalette.textPrimary)
                            .lineLimit(1)
                        if instance.isAmazonPriority {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.caption)
                                .foregroundStyle(MultiSpacePalette.electricBlueBright)
                        }
                    }

                    Text("\(instance.appName) • \(instance.domainDisplay)")
                        .font(.caption)
                        .foregroundStyle(MultiSpacePalette.textSecondary)
                        .lineLimit(1)

                    Text("Contêiner: \(instance.id.uuidString.prefix(8))…")
                        .font(.caption2.monospaced())
                        .foregroundStyle(MultiSpacePalette.textMuted)
                }

                Spacer()

                Menu {
                    Button(action: onCustomize) {
                        Label("Renomear e personalizar", systemImage: "pencil")
                    }
                    Button(action: onShortcut) {
                        Label("Atalho na Tela de Início", systemImage: "square.and.arrow.up.on.square")
                    }
                    Button(action: onClearData) {
                        Label("Limpar dados desta instância", systemImage: "sparkles")
                    }
                    Divider()
                    Button(role: .destructive, action: onDelete) {
                        Label("Excluir instância", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(MultiSpacePalette.textSecondary)
                        .frame(width: 34, height: 34)
                }
            }

            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(status.isActive ? MultiSpacePalette.statusActiveGreen : MultiSpacePalette.statusWarningAmber)
                        .frame(width: 7, height: 7)
                    Text(status.badgeText)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(status.isActive ? MultiSpacePalette.statusActiveGreen : MultiSpacePalette.statusWarningAmber)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background((status.isActive ? MultiSpacePalette.statusActiveGreen : MultiSpacePalette.statusWarningAmber).opacity(0.14))
                .clipShape(Capsule())

                Spacer()

                HStack(spacing: 8) {
                    Button(action: onShortcut) {
                        Label("Atalho", systemImage: "app.badge")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(MultiSpacePalette.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(MultiSpacePalette.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    Button(action: onOpen) {
                        Label("Abrir", systemImage: "arrow.up.right")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(accent)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
        .padding(16)
        .background(MultiSpacePalette.surfaceDark)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(instance.isAmazonPriority ? accent.opacity(0.45) : MultiSpacePalette.surfaceBorder, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

private struct FeedbackBanner: View {
    let message: String
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(MultiSpacePalette.electricBlueBright)
            Text(message)
                .font(.caption)
                .foregroundStyle(MultiSpacePalette.textPrimary)
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(MultiSpacePalette.textSecondary)
            }
        }
        .padding(12)
        .background(MultiSpacePalette.surfaceElevated)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(MultiSpacePalette.electricBlue.opacity(0.5), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

private struct EmptySpacesView: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "bag.badge.plus")
                .font(.system(size: 36))
                .foregroundStyle(MultiSpacePalette.electricBlueBright)
            Text("Nenhuma instância encontrada")
                .font(.headline)
                .foregroundStyle(MultiSpacePalette.textPrimary)
            Text("Crie instâncias isoladas para Amazon Shopping ou outros aplicativos compatíveis.")
                .font(.caption)
                .foregroundStyle(MultiSpacePalette.textSecondary)
                .multilineTextAlignment(.center)
            Button("Adicionar aplicativo", action: onAdd)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(MultiSpacePalette.electricBlue)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(MultiSpacePalette.surfaceDark)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}
