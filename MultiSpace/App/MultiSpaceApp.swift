import SwiftUI

@main
struct MultiSpaceApp: App {
    @StateObject private var viewModel = MultiSpaceViewModel()

    var body: some Scene {
        WindowGroup {
            DashboardView(viewModel: viewModel)
                .preferredColorScheme(.dark)
                .tint(MultiSpacePalette.electricBlue)
                .onOpenURL { url in
                    viewModel.handleDeepLink(url)
                }
                .onReceive(NotificationCenter.default.publisher(for: .multiSpaceOpenInstanceID)) { note in
                    if let targetID = note.object as? UUID,
                       let found = viewModel.instances.first(where: { $0.id == targetID }) {
                        viewModel.openInstance(found)
                    }
                }
        }
    }
}
