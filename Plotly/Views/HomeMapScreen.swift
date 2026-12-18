import SwiftData
import SwiftUI
import UIKit

extension Notification.Name {
    static let plotlyDismissKeyboard = Notification.Name("plotlyDismissKeyboard")
}

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @AppStorage("activeUserID") private var activeUserIDString = ""
    @State private var activeAccount: UserAccountSnapshot?
    @State private var isLoadingAccount = true

    var body: some View {
        Group {
            if isLoadingAccount {
                AccountLoadingView()
            } else if let activeAccount {
                HomeMapScreen(
                    viewModel: HomeMapViewModel(
                        repository: SwiftDataPlanRepository(
                            modelContext: modelContext,
                            userID: activeAccount.id
                        )
                    ),
                    account: activeAccount,
                    onSignOut: signOut
                )
                .id(activeAccount.id)
            } else {
                LoginScreen(
                    viewModel: LoginViewModel(
                        repository: SwiftDataAccountRepository(modelContext: modelContext),
                        onSignedIn: signIn,
                        onSkipped: continueAsGuest
                    )
                )
            }
        }
        .task {
            loadActiveAccount()
        }
    }

    private func loadActiveAccount() {
        defer { isLoadingAccount = false }

        guard let accountID = UUID(uuidString: activeUserIDString) else {
            activeAccount = nil
            activeUserIDString = ""
            return
        }

        if accountID == UserAccountSnapshot.guestID {
            activeAccount = .guest
            return
        }

        do {
            let repository = SwiftDataAccountRepository(modelContext: modelContext)
            activeAccount = try repository.account(id: accountID)
            if activeAccount == nil {
                activeUserIDString = ""
            }
        } catch {
            activeAccount = nil
            activeUserIDString = ""
        }
    }

    private func signIn(_ account: UserAccountSnapshot) {
        activeUserIDString = account.id.uuidString
        activeAccount = account
        isLoadingAccount = false
    }

    private func continueAsGuest(_ account: UserAccountSnapshot) {
        activeUserIDString = account.id.uuidString
        activeAccount = account
        isLoadingAccount = false
    }

    private func signOut() {
        activeUserIDString = ""
        activeAccount = nil
        isLoadingAccount = false
    }
}

private struct AccountLoadingView: View {
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()

            ProgressView()
                .controlSize(.large)
                .accessibilityLabel("Loading account")
        }
    }
}

struct HomeMapScreen: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var viewModel: HomeMapViewModel
    private let account: UserAccountSnapshot
    private let onSignOut: () -> Void
    @State private var sheetDetent: PlanSheetDetent = .collapsed
    @State private var isMainMenuPresented = false
    @State private var isRoutePlannerPresented = false
    @State private var isRouteEditorPresented = false
    @State private var keyboardHeight: CGFloat = 0
    @State private var routeOverviewRequest: UUID?
    @State private var isArrivalPromptPresented = false

    init(
        viewModel: HomeMapViewModel,
        account: UserAccountSnapshot,
        onSignOut: @escaping () -> Void
    ) {
        _viewModel = StateObject(wrappedValue: viewModel)
        self.account = account
        self.onSignOut = onSignOut
    }

    var body: some View {
        ZStack(alignment: .top) {
            PlannerMapView(
                stops: viewModel.stops,
                isRouteOptimized: viewModel.routePlanningMode != .manual,
                selectedStopID: $viewModel.selectedStopID,
                draftMapPinCoordinate: viewModel.draftMapPinCoordinate,
                userCoordinate: viewModel.userCoordinate,
                visibleInsets: mapVisibleInsets,
                mapFocusRequest: viewModel.mapFocusRequest,
                routeOverviewRequest: routeOverviewRequest,
                onMapTap: { coordinate in
                    dismissKeyboard()
                    viewModel.stageMapPin(at: coordinate)
                },
                onMapFeatureSelection: { mapFeature in
                    dismissKeyboard()
                    viewModel.stageMapFeature(mapFeature)
                }
            )
            .ignoresSafeArea()

            VStack(spacing: 10) {
                SearchPanel(
                    viewModel: viewModel,
                    onOpenMenu: {
                        dismissKeyboard()
                        viewModel.refreshBookmarkedPlans()
                        viewModel.refreshRecentPlans()
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
                            isMainMenuPresented = true
                        }
                    }
                )

                if let errorMessage = viewModel.errorMessage {
                    ErrorBanner(message: errorMessage) {
                        viewModel.errorMessage = nil
                    }
                }

                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .ignoresSafeArea(.keyboard, edges: .bottom)
            .zIndex(1)

            if viewModel.draftMapPinCoordinate != nil {
                VStack {
                    HStack {
                        Spacer()
                        DraftMapPinConfirmationControl(
                            onCancel: {
                                dismissKeyboard()
                                viewModel.cancelDraftMapPin()
                            },
                            onConfirm: {
                                dismissKeyboard()
                                viewModel.confirmDraftMapPin()
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                                    sheetDetent = .expanded
                                }
                            }
                        )
                    }
                    Spacer()
                }
                .padding(.top, 74)
                .padding(.trailing, 14)
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            if viewModel.stops.count > 1, viewModel.draftMapPinCoordinate == nil, sheetDetent != .full {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        RouteOverviewMapButton {
                            dismissKeyboard()
                            viewModel.selectedStopID = nil
                            routeOverviewRequest = UUID()
                        }
                    }
                }
                .padding(.trailing, 14)
                .padding(.bottom, routeOverviewButtonBottomPadding)
                .transition(.scale.combined(with: .opacity))
            }

            VStack {
                Spacer()
                PlanSheet(
                    viewModel: viewModel,
                    detent: $sheetDetent,
                    isKeyboardVisible: keyboardHeight > 0,
                    onEditRoute: {
                        dismissKeyboard()
                        isRouteEditorPresented = true
                    },
                    onPlanRoute: {
                        dismissKeyboard()
                        isRoutePlannerPresented = true
                    }
                )
            }
            .offset(y: -keyboardSheetLift)
            .ignoresSafeArea(edges: .bottom)
            .zIndex(sheetDetent == .full ? 1.5 : 0)

            if isMainMenuPresented {
                Color.black.opacity(0.24)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
                            isMainMenuPresented = false
                        }
                    }
                    .transition(.opacity)
                    .zIndex(2)

                MainMenuDrawer(
                    viewModel: viewModel,
                    account: account,
                    onSignOut: onSignOut,
                    sheetDetent: $sheetDetent,
                    isPresented: $isMainMenuPresented
                )
                .transition(.move(edge: .leading).combined(with: .opacity))
                .zIndex(3)
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .animation(.spring(response: 0.34, dampingFraction: 0.88), value: isMainMenuPresented)
        .task {
            viewModel.load()
        }
        .onChange(of: viewModel.isAddingStop) { _, isAdding in
            guard isAdding else { return }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                sheetDetent = .expanded
            }
        }
        .onChange(of: viewModel.stops.count) { oldCount, newCount in
            guard newCount > oldCount else { return }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                sheetDetent = .expanded
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                viewModel.resumeFromForeground()
            } else {
                viewModel.suspendForBackground()
            }
        }
        .modifier(ArrivalConfirmationModifier(viewModel: viewModel, isPresented: $isArrivalPromptPresented))
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { notification in
            updateKeyboardHeight(from: notification)
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { notification in
            updateKeyboardHeight(from: notification)
        }
        .sheet(item: $viewModel.noteEditorStop) { stop in
            NoteEditorSheet(stop: stop, note: $viewModel.noteDraft) {
                viewModel.saveNote()
            }
        }
        .sheet(isPresented: $isRoutePlannerPresented) {
            RoutePlannerSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $isRouteEditorPresented) {
            RouteEditorSheet(viewModel: viewModel)
        }
    }

    private var mapVisibleInsets: MapVisibleInsets {
        MapVisibleInsets(
            top: 104,
            bottom: visibleSheetHeight + keyboardSheetLift
        )
    }

    private var keyboardSheetLift: CGFloat {
        0
    }

    private var visibleSheetHeight: CGFloat {
        sheetDetent.sheetHeight(
            stopCount: viewModel.stops.count,
            isAddingStop: viewModel.isAddingStop,
            isKeyboardVisible: keyboardHeight > 0
        )
    }

    private var routeOverviewButtonBottomPadding: CGFloat {
        visibleSheetHeight + 18
    }

    private func dismissKeyboard() {
        NotificationCenter.default.post(name: .plotlyDismissKeyboard, object: nil)
    }

    private func updateKeyboardHeight(from notification: Notification) {
        guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else {
            return
        }

        let height = notification.name == UIResponder.keyboardWillHideNotification ? 0 : frame.height
        let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double ?? 0.25

        withAnimation(.easeOut(duration: duration)) {
            keyboardHeight = height
        }
    }
}

private enum PlanSheetDetent {
    case collapsed
    case expanded
    case full

    func sheetHeight(stopCount: Int, isAddingStop: Bool = false, isKeyboardVisible: Bool = false) -> CGFloat {
        let hasStops = stopCount > 0
        let fullHeight = Self.fullSheetHeight

        if isKeyboardVisible {
            switch (self, hasStops) {
            case (.collapsed, false):
                return 160
            case (.collapsed, true):
                return 176
            case (.expanded, false):
                return 210
            case (.expanded, true):
                return min(292, dynamicExpandedHeight(stopCount: stopCount, isAddingStop: isAddingStop))
            case (.full, _):
                return fullHeight
            }
        }

        switch (self, hasStops) {
        case (.collapsed, false):
            return 190
        case (.collapsed, true):
            return 196
        case (.expanded, false):
            return 260
        case (.expanded, true):
            return min(460, dynamicExpandedHeight(stopCount: stopCount, isAddingStop: isAddingStop))
        case (.full, _):
            return fullHeight
        }
    }

    private func dynamicExpandedHeight(stopCount: Int, isAddingStop: Bool) -> CGFloat {
        let sheetChromeHeight: CGFloat = 80
        let routeMetaHeight: CGFloat = 32
        let estimatedStopRowHeight: CGFloat = 82
        let addingStopHeight: CGFloat = isAddingStop ? 58 : 0
        let listBottomPadding: CGFloat = 12
        let optimizeButtonAreaHeight: CGFloat = 80
        return sheetChromeHeight
            + routeMetaHeight
            + (CGFloat(stopCount) * estimatedStopRowHeight)
            + addingStopHeight
            + listBottomPadding
            + optimizeButtonAreaHeight
    }

    private static var fullSheetHeight: CGFloat {
        let searchTopPadding: CGFloat = 10
        let fullModeBottomGap: CGFloat = 10
        let topSafeArea = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.windows.first(where: \.isKeyWindow)?.safeAreaInsets.top }
            .first ?? 0
        let screenHeight = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.screen.bounds.height }
            .first ?? 0

        return max(screenHeight - topSafeArea - searchTopPadding - fullModeBottomGap, 0)
    }
}

private struct RouteOverviewMapButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .frame(width: 46, height: 46)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .background(.regularMaterial, in: Circle())
        .overlay {
            Circle()
                .strokeBorder(.white.opacity(0.28), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.16), radius: 12, y: 4)
        .accessibilityLabel("Show full route")
    }
}

private struct DraftMapPinConfirmationControl: View {
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.headline.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.primary)
            .background(.regularMaterial, in: Circle())
            .accessibilityLabel("Cancel selected map location")

            Button(action: onConfirm) {
                Image(systemName: "checkmark")
                    .font(.headline.weight(.bold))
                    .frame(width: 48, height: 48)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .background(Color(.systemBlue), in: Circle())
            .shadow(color: Color(.systemBlue).opacity(0.28), radius: 12, y: 4)
            .accessibilityLabel("Add selected map location to route")
        }
    }
}

private struct MainMenuDrawer: View {
    @AppStorage("appAppearanceMode") private var appAppearanceModeRawValue = AppAppearanceMode.system.rawValue
    @ObservedObject var viewModel: HomeMapViewModel
    let account: UserAccountSnapshot
    let onSignOut: () -> Void
    @Binding var sheetDetent: PlanSheetDetent
    @Binding var isPresented: Bool
    @State private var isNewRouteConfirmationPresented = false
    @State private var isRecentRoutesExpanded = false
    @State private var areBookmarkedRoutesExpanded = false

    private var appAppearanceMode: AppAppearanceMode {
        AppAppearanceMode.normalized(appAppearanceModeRawValue)
    }

    private var visibleBookmarkedPlans: [PlanSnapshot] {
        Array(viewModel.bookmarkedPlans.prefix(3))
    }

    private var hiddenBookmarkedRouteCount: Int {
        max(viewModel.bookmarkedPlans.count - 3, 0)
    }

    private func close() {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
            isPresented = false
        }
    }

    private func showNewRoute() {
        withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
            sheetDetent = .expanded
            isPresented = false
        }
    }

    var body: some View {
        GeometryReader { proxy in
            NavigationStack {
                List {
                    Section {
                        Button {
                            if viewModel.stops.isEmpty || viewModel.isPlanFavorite {
                                viewModel.createNewRoute()
                                showNewRoute()
                            } else {
                                isNewRouteConfirmationPresented = true
                            }
                        } label: {
                            Label {
                                Text("New route")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Color.primary)
                            } icon: {
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(Color(.systemBlue))
                            }
                        }
                        .buttonStyle(.plain)
                    } header: {
                        DrawerSectionHeader("Create")
                    }

                    Section {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                isRecentRoutesExpanded.toggle()
                            }
                        } label: {
                            DrawerRouteToggleLabel(
                                title: "Recent routes",
                                systemImage: "clock",
                                count: viewModel.recentPlans.count,
                                isExpanded: isRecentRoutesExpanded
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(isRecentRoutesExpanded ? "Expanded" : "Collapsed")

                        if isRecentRoutesExpanded {
                            if !viewModel.recentPlans.isEmpty {
                                ForEach(viewModel.recentPlans) { plan in
                                    Button {
                                        viewModel.selectRecentPlan(plan)
                                        close()
                                    } label: {
                                        RouteDrawerRow(
                                            plan: plan,
                                            currentPlanID: viewModel.currentPlanID,
                                            systemImage: plan.isFavorite ? "bookmark.fill" : "clock",
                                            iconColor: Color(.systemBlue)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            } else {
                                DrawerEmptyStateRow(
                                    title: "No recent routes",
                                    subtitle: "Routes you create will appear here.",
                                    systemImage: "clock"
                                )
                            }
                        }

                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                areBookmarkedRoutesExpanded.toggle()
                            }
                        } label: {
                            DrawerRouteToggleLabel(
                                title: "Bookmarked routes",
                                systemImage: "bookmark.fill",
                                count: viewModel.bookmarkedPlans.count,
                                isExpanded: areBookmarkedRoutesExpanded
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(areBookmarkedRoutesExpanded ? "Expanded" : "Collapsed")

                        if areBookmarkedRoutesExpanded {
                            if !viewModel.bookmarkedPlans.isEmpty {
                                ForEach(visibleBookmarkedPlans) { plan in
                                    Button {
                                        viewModel.selectBookmarkedPlan(plan)
                                        close()
                                    } label: {
                                        RouteDrawerRow(
                                            plan: plan,
                                            currentPlanID: viewModel.currentPlanID,
                                            systemImage: "bookmark.fill",
                                            iconColor: Color(.systemBlue)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }

                                if hiddenBookmarkedRouteCount > 0 {
                                    NavigationLink {
                                        BookmarkedRoutesList(
                                            viewModel: viewModel,
                                            close: close
                                        )
                                    } label: {
                                        Label {
                                            Text("More bookmarked routes")
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(.primary)
                                        } icon: {
                                            Image(systemName: "ellipsis.circle")
                                                .foregroundStyle(Color(.systemBlue))
                                        }
                                    }
                                }
                            } else {
                                DrawerEmptyStateRow(
                                    title: "No bookmarked routes",
                                    subtitle: "Bookmarked routes will appear here.",
                                    systemImage: "bookmark"
                                )
                            }
                        }
                    } header: {
                        DrawerSectionHeader("Routes")
                    }

                    Section {
                        HStack(spacing: 12) {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.title2)
                                .foregroundStyle(Color(.systemBlue))
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(account.displayName)
                                    .font(.subheadline.weight(.semibold))
                                Text(account.email)
                                    .font(.caption)
                                    .foregroundStyle(Color(.secondaryLabel))
                            }
                        }

                        Picker(selection: $appAppearanceModeRawValue) {
                            ForEach(AppAppearanceMode.allCases) { mode in
                                Label(mode.title, systemImage: mode.iconName)
                                    .tag(mode.rawValue)
                            }
                        } label: {
                            Label {
                                Text("Appearance")
                                    .foregroundStyle(.primary)
                            } icon: {
                                Image(systemName: appAppearanceMode.iconName)
                                    .foregroundStyle(Color(.systemBlue))
                            }
                        }
                        .pickerStyle(.menu)

                        Button {
                            close()
                            onSignOut()
                        } label: {
                            Label {
                                Text(account.isGuest ? "Leave guest mode" : "Sign out")
                                    .foregroundStyle(account.isGuest ? Color(.systemBlue) : Color.primary)
                            } icon: {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .foregroundStyle(Color(.systemBlue))
                            }
                        }
                    } header: {
                        DrawerSectionHeader("Account")
                    }
                }
                .scrollContentBackground(.hidden)
                .navigationTitle("Plotly")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            close()
                        }
                        .foregroundStyle(.primary)
                    }
                }
            }
            .frame(width: min(340, proxy.size.width * 0.84))
            .frame(maxHeight: .infinity)
            .background(.regularMaterial)
            .tint(Color(.systemBlue))
            .clipShape(
                UnevenRoundedRectangle(
                    bottomTrailingRadius: 22,
                    topTrailingRadius: 22,
                    style: .continuous
                )
            )
            .shadow(color: .black.opacity(0.22), radius: 18, x: 6, y: 0)
            .ignoresSafeArea(edges: .vertical)
            .confirmationDialog(
                "Start a new route?",
                isPresented: $isNewRouteConfirmationPresented,
                titleVisibility: .visible
            ) {
                Button("Save current and start new") {
                    viewModel.createNewRoute()
                    showNewRoute()
                }

                Button("Discard current route", role: .destructive) {
                    viewModel.discardCurrentRouteAndCreateNew()
                    showNewRoute()
                }

                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Your current route can stay in Recent routes, or you can discard it before starting fresh.")
            }
        }
    }
}

private struct BookmarkedRoutesList: View {
    @ObservedObject var viewModel: HomeMapViewModel
    let close: () -> Void

    var body: some View {
        List {
            if viewModel.bookmarkedPlans.isEmpty {
                ContentUnavailableView(
                    "No Bookmarked Routes",
                    systemImage: "bookmark",
                    description: Text("Bookmarked routes will appear here.")
                )
            } else {
                ForEach(viewModel.bookmarkedPlans) { plan in
                    Button {
                        viewModel.selectBookmarkedPlan(plan)
                        close()
                    } label: {
                        RouteDrawerRow(
                            plan: plan,
                            currentPlanID: viewModel.currentPlanID,
                            systemImage: "bookmark.fill",
                            iconColor: Color(.systemBlue)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .navigationTitle("Bookmarked Routes")
        .navigationBarTitleDisplayMode(.inline)
        .tint(Color(.systemBlue))
    }
}

private struct DrawerSectionHeader: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.caption2.weight(.medium))
            .foregroundStyle(Color(.secondaryLabel))
            .textCase(nil)
    }
}

private struct DrawerRouteToggleLabel: View {
    let title: String
    let systemImage: String
    let count: Int
    let isExpanded: Bool

    var body: some View {
        HStack(spacing: 10) {
            Label {
                Text(title)
                    .foregroundStyle(.primary)
            } icon: {
                Image(systemName: systemImage)
                    .foregroundStyle(Color(.systemBlue))
            }
                .font(.subheadline.weight(.semibold))

            Spacer(minLength: 8)

            Text(count.formatted())
                .font(.caption.weight(.medium).monospacedDigit())
                .foregroundStyle(.secondary)

            Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color(.systemBlue))
                .frame(width: 20, height: 20)
        }
    }
}

private struct DrawerEmptyStateRow: View {
    let title: String
    let subtitle: String
    let systemImage: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(Color(.systemBlue))
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color(.secondaryLabel))
            }
        }
        .padding(.vertical, 2)
    }
}

private struct RouteDrawerRow: View {
    let plan: PlanSnapshot
    let currentPlanID: UUID?
    let systemImage: String
    let iconColor: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(iconColor)
                .frame(width: 26)

            VStack(alignment: .leading, spacing: 3) {
                Text(plan.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(plan.isCompleted ? Color(.secondaryLabel) : Color.primary)
                    .lineLimit(1)
                Text("\(plan.stops.count) \(plan.stops.count == 1 ? "stop" : "stops")")
                    .font(.caption)
                    .foregroundStyle(Color(.secondaryLabel))
            }

            Spacer()

            if plan.isCompleted {
                Text("Completed")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            } else if plan.id == currentPlanID {
                Text("Current")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct SearchPanel: View {
    @ObservedObject var viewModel: HomeMapViewModel
    let onOpenMenu: () -> Void
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button(action: onOpenMenu) {
                Image(systemName: "line.3.horizontal")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .frame(width: 48, height: 48)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .background(.regularMaterial, in: Circle())
            .overlay {
                Circle()
                    .strokeBorder(.white.opacity(0.26), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.16), radius: 12, y: 4)
            .accessibilityLabel("Open menu")

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)

                    TextField("Search places", text: $viewModel.searchText)
                        .textInputAutocapitalization(.words)
                        .disableAutocorrection(true)
                        .submitLabel(.search)
                        .focused($isSearchFocused)
                        .accessibilityIdentifier("place-search-field")

                    if viewModel.isSearching || viewModel.isAddingStop {
                        ProgressView()
                            .controlSize(.small)
                    } else if viewModel.hasSearchText {
                        Button {
                            dismissSearchKeyboard()
                            viewModel.clearSearch()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Clear search")
                    }
                }
                .frame(minHeight: 48)
                .padding(.horizontal, 14)

                if !viewModel.suggestions.isEmpty {
                    Divider()

                    VStack(spacing: 0) {
                        ForEach(viewModel.suggestions.prefix(6)) { suggestion in
                            Button {
                                dismissSearchKeyboard()
                                viewModel.addStop(from: suggestion)
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "mappin.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(.red)

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(suggestion.primaryText)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.primary)
                                            .lineLimit(1)
                                        if !suggestion.secondaryText.isEmpty {
                                            Text(suggestion.secondaryText)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                    }

                                    Spacer()
                                    Image(systemName: "plus")
                                        .font(.subheadline.weight(.bold))
                                        .foregroundStyle(Color(.systemBlue))
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 11)
                            }
                            .buttonStyle(.plain)

                            if suggestion.id != viewModel.suggestions.prefix(6).last?.id {
                                Divider().padding(.leading, 46)
                            }
                        }
                    }
                }
            }
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .shadow(color: .black.opacity(0.16), radius: 12, y: 4)
        }
        .onReceive(NotificationCenter.default.publisher(for: .plotlyDismissKeyboard)) { _ in
            dismissSearchKeyboard()
        }
    }

    private func dismissSearchKeyboard() {
        isSearchFocused = false
    }
}

private struct PlanSheet: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject var viewModel: HomeMapViewModel
    @Binding var detent: PlanSheetDetent
    let isKeyboardVisible: Bool
    let onEditRoute: () -> Void
    let onPlanRoute: () -> Void
    @GestureState private var dragOffset: CGFloat = 0
    @State private var isRestartTripConfirmationPresented = false
    @State private var isEditingRouteTitle = false
    @State private var routeTitleDraft = ""
    @FocusState private var isRouteTitleFocused: Bool

    private var isExpanded: Bool {
        detent == .expanded || detent == .full
    }

    private var isFull: Bool {
        detent == .full
    }

    private var showsRouteList: Bool {
        detent != .collapsed
    }

    private var collapsedContentHeight: CGFloat {
        PlanSheetDetent.collapsed.sheetHeight(
            stopCount: viewModel.stops.count,
            isAddingStop: viewModel.isAddingStop,
            isKeyboardVisible: isKeyboardVisible
        )
    }

    private var expandedContentHeight: CGFloat {
        PlanSheetDetent.expanded.sheetHeight(
            stopCount: viewModel.stops.count,
            isAddingStop: viewModel.isAddingStop,
            isKeyboardVisible: isKeyboardVisible
        )
    }

    private var fullContentHeight: CGFloat {
        PlanSheetDetent.full.sheetHeight(
            stopCount: viewModel.stops.count,
            isAddingStop: viewModel.isAddingStop,
            isKeyboardVisible: isKeyboardVisible
        )
    }

    private var activeHeight: CGFloat {
        switch detent {
        case .collapsed:
            return collapsedContentHeight
        case .expanded:
            return expandedContentHeight
        case .full:
            return fullContentHeight
        }
    }

    private var displayedHeight: CGFloat {
        min(fullContentHeight, max(collapsedContentHeight, activeHeight + dragOffset))
    }

    private var showsOptimizeButton: Bool {
        !viewModel.stops.isEmpty
    }

    private var hasCompletedAllStops: Bool {
        !viewModel.stops.isEmpty && viewModel.stops.allSatisfy { $0.progressState == .completed }
    }

    var body: some View {
        VStack(spacing: 14) {
            dragHandle
            sheetHeader
            if showsOptimizeButton {
                VStack(spacing: 14) {
                    sheetContent
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .clipped()

                    if hasCompletedAllStops {
                        TripCompletionBanner(stopCount: viewModel.stops.count)
                            .padding(.horizontal, 16)
                            .transition(
                                reduceMotion
                                    ? .opacity
                                    : .scale(scale: 0.94).combined(with: .opacity)
                            )
                    } else {
                        OptimizeRouteButton(
                            isEnabled: viewModel.stops.count >= 2,
                            isOptimized: viewModel.routePlanningMode != .manual,
                            action: onPlanRoute
                        )
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.bottom, isFull ? 24 : 18)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            } else {
                sheetContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
        }
        .frame(height: displayedHeight, alignment: .top)
        .clipped()
        .background(sheetBackground)
        .overlay(sheetBorder)
        .shadow(color: .black.opacity(0.18), radius: 16, y: -4)
        .padding(.horizontal, 0)
        .padding(.bottom, isFull ? 10 : 0)
        .animation(.spring(response: 0.32, dampingFraction: 0.86), value: detent)
        .animation(.spring(response: 0.32, dampingFraction: 0.86), value: viewModel.stops.count)
        .animation(
            reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.78),
            value: hasCompletedAllStops
        )
        .animation(.easeInOut(duration: 0.18), value: viewModel.isAddingStop)
        .onChange(of: viewModel.planTitle) { _, newTitle in
            guard !isEditingRouteTitle else { return }
            routeTitleDraft = newTitle
        }
        .onChange(of: isRouteTitleFocused) { _, isFocused in
            if !isFocused, isEditingRouteTitle {
                saveRouteTitle()
            }
        }
        .overlay(alignment: .bottom) {
            if let deletedStopUndo = viewModel.deletedStopUndo {
                DeleteUndoToast(
                    stopName: deletedStopUndo.stop.name,
                    onUndo: viewModel.undoDeleteStop,
                    onDismiss: viewModel.clearDeleteUndo
                )
                .padding(.horizontal, 16)
                .padding(.bottom, showsOptimizeButton ? 82 : 18)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    @ViewBuilder
    private var sheetBackground: some View {
        if isFull {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.thinMaterial)
        } else {
            UnevenRoundedRectangle(topLeadingRadius: 22, topTrailingRadius: 22)
                .fill(.thinMaterial)
        }
    }

    @ViewBuilder
    private var sheetBorder: some View {
        if isFull {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color(.separator).opacity(0.38), lineWidth: 1)
        } else {
            UnevenRoundedRectangle(topLeadingRadius: 22, topTrailingRadius: 22)
                .strokeBorder(Color(.separator).opacity(0.38), lineWidth: 1)
        }
    }

    private var dragHandle: some View {
        Capsule()
            .fill(.secondary.opacity(0.35))
            .frame(width: 42, height: 5)
            .frame(maxWidth: .infinity, minHeight: 28)
            .padding(.top, 3)
            .contentShape(Rectangle())
            .onTapGesture {
                clearRouteInteraction()
                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                    switch detent {
                    case .collapsed:
                        detent = .expanded
                    case .expanded:
                        detent = .full
                    case .full:
                        detent = .expanded
                    }
                }
            }
            .gesture(sheetDragGesture)
    }

    private var sheetDragGesture: some Gesture {
        DragGesture(minimumDistance: 8)
            .updating($dragOffset) { value, state, _ in
                let translation = value.translation.height
                if isFull {
                    state = min(180, max(-12, translation))
                } else if isExpanded {
                    state = min(80, max(-40, translation))
                } else {
                    state = min(40, max(-160, translation))
                }
            }
            .onEnded { value in
                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                    if detent == .full {
                        if value.translation.height > 160 {
                            detent = .collapsed
                        } else if value.translation.height > 48 {
                            detent = .expanded
                        }
                    } else if detent == .expanded {
                        if value.translation.height > 48 {
                            detent = .collapsed
                        } else if value.translation.height < -48 {
                            detent = .full
                        }
                    } else if value.translation.height < -130 {
                        detent = .full
                    } else if value.translation.height > 36 {
                        detent = .collapsed
                    } else if value.translation.height < -36 {
                        detent = .expanded
                    }
                }
            }
    }

    private var sheetHeader: some View {
        HStack(spacing: 12) {
            Image(systemName: "point.topleft.down.curvedto.point.bottomright.up")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(viewModel.isPlanCompleted ? Color(.systemGray) : Color(.systemBlue), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                if isEditingRouteTitle {
                    TextField("Route name", text: $routeTitleDraft)
                        .font(.headline.weight(.semibold))
                        .textInputAutocapitalization(.words)
                        .disableAutocorrection(true)
                        .submitLabel(.done)
                        .focused($isRouteTitleFocused)
                        .onSubmit(saveRouteTitle)
                        .padding(.horizontal, 8)
                        .frame(height: 32)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .accessibilityLabel("Route title")
                } else {
                    Button(action: startEditingRouteTitle) {
                        HStack(spacing: 5) {
                            Text(viewModel.planTitle)
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(viewModel.isPlanCompleted ? Color.secondary : Color.primary)
                                .lineLimit(1)

                            Image(systemName: "pencil")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Edit route title")
                }

                Text(statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                viewModel.toggleRouteFavorite()
            } label: {
                Image(systemName: viewModel.isPlanFavorite ? "bookmark.fill" : "bookmark")
                    .font(.headline)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color(.systemBlue))
            .accessibilityLabel(viewModel.isPlanFavorite ? "Remove route bookmark" : "Bookmark route")

            Menu {
                if viewModel.isPlanCompleted {
                    Button("Reopen trip", systemImage: "arrow.uturn.backward", action: viewModel.reopenRoute)
                } else {
                    Button("Mark trip complete", systemImage: "checkmark.circle", action: viewModel.completeRoute)
                        .disabled(viewModel.stops.isEmpty)
                }

                Button("Restart trip", systemImage: "arrow.counterclockwise") {
                    isRestartTripConfirmationPresented = true
                }
                .disabled(viewModel.stops.isEmpty)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.headline)
                    .foregroundStyle(Color(.systemBlue))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Trip actions")
            .confirmationDialog(
                "Restart this trip?",
                isPresented: $isRestartTripConfirmationPresented,
                titleVisibility: .visible
            ) {
                Button("Restart trip", role: .destructive, action: viewModel.restartRoute)
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Progress for every stop will be reset. Your destinations, order, and notes will stay.")
            }
        }
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
        .onTapGesture(perform: clearRouteInteraction)
        .gesture(sheetDragGesture)
    }

    @ViewBuilder
    private var sheetContent: some View {
        if viewModel.stops.isEmpty {
            if isFull {
                VStack {
                    Spacer(minLength: 0)
                    EmptyPlanPrompt(
                        isAdding: viewModel.isAddingStop,
                        pendingStopName: viewModel.pendingStopName,
                        isFullSheet: true
                    )
                    .padding(.horizontal, 16)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                EmptyPlanPrompt(
                    isAdding: viewModel.isAddingStop,
                    pendingStopName: viewModel.pendingStopName
                )
                .padding(.horizontal, 16)
            }
        } else if showsRouteList {
            ScrollView(showsIndicators: false) {
                ZStack(alignment: .top) {
                    Color(.systemBackground)
                        .opacity(0.001)
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: clearRouteInteraction)

                    LazyVStack(spacing: 12) {
                        HStack {
                            if viewModel.routePlanningMode != .manual {
                                RoutePlanStatusBadge(mode: viewModel.routePlanningMode)
                            }

                            Spacer()
                            RouteCountBadge(count: viewModel.stops.count)
                        }

                        Label("Use Optimize Route to adjust stop order", systemImage: "sparkles")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        if viewModel.isAddingStop {
                            AddingStopRow(name: viewModel.pendingStopName)
                        }

                        VStack(spacing: 0) {
                            ForEach(Array(viewModel.stops.enumerated()), id: \.element.id) { index, stop in
                                StopRow(
                                    stop: stop,
                                    role: RouteStopRole(index: index, total: viewModel.stops.count),
                                    isSelected: viewModel.selectedStopID == stop.id,
                                    isRecentlyAdded: viewModel.recentlyAddedStopID == stop.id,
                                    isPlannedRoute: viewModel.routePlanningMode != .manual,
                                    isVisited: viewModel.visitedStopIDs.contains(stop.id),
                                    isNextNavigationStop: viewModel.nextNavigationStop()?.id == stop.id,
                                    isActiveNavigationStop: viewModel.activeNavigationStopID == stop.id,
                                    isRouteCompleted: viewModel.isPlanCompleted,
                                    showsSeparator: index < viewModel.stops.count - 1,
                                    onSelect: { viewModel.selectedStopID = stop.id },
                                    onGoNext: viewModel.goToNextNavigationStop,
                                    onGoToStop: { viewModel.goToStop(stop) },
                                    onEditNote: { viewModel.startEditingNote(for: stop) },
                                    onMarkCompleted: { viewModel.markStopCompleted(stop) },
                                    onMarkIncomplete: { viewModel.markStopIncomplete(stop) },
                                    onMarkNotStarted: { viewModel.markStopNotStarted(stop) },
                                    onDelete: { viewModel.deleteStop(stop) }
                                )
                            }
                        }
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
                .frame(maxWidth: .infinity, alignment: .top)
            }
            .contentShape(Rectangle())
            .frame(maxHeight: .infinity)
        } else {
            let nextStop = viewModel.nextNavigationStop()
            let previewStop = nextStop ?? viewModel.stops.last ?? viewModel.stops[0]
            CompactStopPreview(
                stop: previewStop,
                count: viewModel.stops.count,
                isAdding: viewModel.isAddingStop,
                isNextStop: nextStop != nil,
                pendingStopName: viewModel.pendingStopName,
                onGo: viewModel.goToNextNavigationStop,
                onExpand: {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        detent = .expanded
                    }
                }
            )
            .padding(.horizontal, 16)
        }
    }

    private var statusText: String {
        if let pendingStopName = viewModel.pendingStopName {
            return "Adding \(pendingStopName)"
        }

        if viewModel.isPlanCompleted {
            return "Completed trip · \(viewModel.visitedStopIDs.count) of \(viewModel.stops.count) stops completed"
        }

        if hasCompletedAllStops {
            return "Trip complete"
        }

        let inProgressCount = viewModel.stops.filter { $0.progressState == .inProgress }.count
        if inProgressCount > 0 {
            return "\(viewModel.visitedStopIDs.count) completed · \(inProgressCount) in progress"
        }

        switch viewModel.stops.count {
        case 0:
            return "Search above to build your route"
        case 1:
            return "Saved stop"
        default:
            return "Saved in visit order"
        }
    }

    private func clearRouteInteraction() {
        viewModel.selectedStopID = nil
    }

    private func startEditingRouteTitle() {
        clearRouteInteraction()
        routeTitleDraft = viewModel.planTitle
        isEditingRouteTitle = true
        DispatchQueue.main.async {
            isRouteTitleFocused = true
        }
    }

    private func saveRouteTitle() {
        let title = routeTitleDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        isEditingRouteTitle = false
        isRouteTitleFocused = false
        viewModel.saveRouteDetails(title: title, isFavorite: viewModel.isPlanFavorite)
    }
}

private struct RouteCountBadge: View {
    let count: Int

    var body: some View {
        Text("\(count) \(count == 1 ? "stop" : "stops")")
            .font(.caption2.weight(.bold))
            .foregroundStyle(count == 0 ? Color.secondary : Color(.systemBlue))
            .frame(minHeight: 20)
            .padding(.horizontal, 8)
            .background(Color(.secondarySystemBackground), in: Capsule())
            .accessibilityLabel("\(count) stops")
    }
}

private struct RoutePlanStatusBadge: View {
    let mode: RoutePlanningMode

    var body: some View {
        Label("Optimized by \(mode.title)", systemImage: "sparkles")
            .font(.caption2.weight(.semibold))
            .foregroundStyle(Color(.systemBlue))
            .padding(.horizontal, 8)
            .frame(minHeight: 20)
            .background(Color(.systemBlue).opacity(0.10), in: Capsule())
    }
}

private struct OptimizeRouteButton: View {
    let isEnabled: Bool
    let isOptimized: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(
                isOptimized ? "Optimized" : "Optimize Route",
                systemImage: isOptimized ? "checkmark.circle.fill" : "arrow.triangle.branch"
            )
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 40)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(isEnabled ? Color(.systemBlue) : Color(.systemGray4))
        .foregroundStyle(isEnabled ? .white : Color(.secondaryLabel))
        .controlSize(.regular)
        .disabled(!isEnabled)
        .accessibilityLabel(isOptimized ? "Route optimized. Change optimization" : "Optimize route")
    }
}

private struct TripCompletionBanner: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let stopCount: Int
    @State private var isAnimated = false

    var body: some View {
        HStack(spacing: 13) {
            ZStack {
                Circle()
                    .fill(Color(.systemGreen).opacity(0.16))
                    .frame(width: 42, height: 42)

                Image(systemName: "checkmark")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Color(.systemGreen))
                    .scaleEffect(isAnimated || reduceMotion ? 1 : 0.45)
                    .opacity(isAnimated || reduceMotion ? 1 : 0)
                    .animation(
                        reduceMotion ? nil : .spring(response: 0.78, dampingFraction: 0.76),
                        value: isAnimated
                    )

                Image(systemName: "sparkles")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(.systemYellow))
                    .offset(x: 15, y: -15)
                    .scaleEffect(isAnimated || reduceMotion ? 1 : 0.4)
                    .opacity(isAnimated || reduceMotion ? 1 : 0)
                    .animation(
                        reduceMotion ? nil : .easeOut(duration: 0.55).delay(0.28),
                        value: isAnimated
                    )
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Trip complete")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)

                Text("All \(stopCount) \(stopCount == 1 ? "stop" : "stops") completed")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGreen).opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color(.systemGreen).opacity(0.22), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .opacity(isAnimated || reduceMotion ? 1 : 0)
        .offset(y: isAnimated || reduceMotion ? 0 : 5)
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.7),
            value: isAnimated
        )
        .onAppear {
            isAnimated = true
        }
    }
}

private struct DeleteUndoToast: View {
    let stopName: String
    let onUndo: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "trash")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            Text("\(stopName) deleted")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Spacer(minLength: 8)

            Button("Undo", action: onUndo)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Color(.systemBlue))

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss undo")
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(.white.opacity(0.22), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.18), radius: 12, y: 4)
        .accessibilityElement(children: .combine)
    }
}

private struct RouteNavigationControl: View {
    @ObservedObject var viewModel: HomeMapViewModel

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.18))
                Image(systemName: viewModel.isNavigatingRoute ? "location.north.line.fill" : "location.north.line")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.76))
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if viewModel.isNavigatingRoute {
                Button {
                    viewModel.stopRouteNavigation()
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderedProminent)
                .tint(.white.opacity(0.18))
                .foregroundStyle(.white)
                .accessibilityLabel("Stop navigation")

                Button {
                    viewModel.advanceRouteNavigation()
                } label: {
                    Label(nextButtonTitle, systemImage: isFinalStop ? "checkmark" : "arrow.forward")
                }
                .buttonStyle(.borderedProminent)
                .tint(.white)
                .foregroundStyle(Color(.systemBlue))
                .controlSize(.small)
            } else {
                Button {
                    viewModel.startRouteNavigation()
                } label: {
                    Label("Start", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(.white)
                .foregroundStyle(Color(.systemBlue))
                .controlSize(.small)
                .disabled(viewModel.nextNavigationStop() == nil)
                .accessibilityLabel("Start navigating")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(navigationBackground, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .shadow(color: Color(.systemBlue).opacity(viewModel.nextNavigationStop() == nil ? 0 : 0.22), radius: 12, y: 4)
    }

    private var activeStop: PlanStopSnapshot? {
        guard let activeNavigationStopID = viewModel.activeNavigationStopID else { return nil }
        return viewModel.stops.first(where: { $0.id == activeNavigationStopID })
    }

    private var activeStopIndex: Int? {
        guard let activeNavigationStopID = viewModel.activeNavigationStopID else { return nil }
        return viewModel.stops.firstIndex(where: { $0.id == activeNavigationStopID })
    }

    private var isFinalStop: Bool {
        guard let activeStopIndex else { return false }
        return activeStopIndex == viewModel.stops.indices.last
    }

    private var title: String {
        if viewModel.isPlanCompleted {
            return "Trip completed"
        }

        if viewModel.isNavigatingRoute, let activeStop {
            return "Navigating to \(activeStop.name)"
        }

        if let nextStop = viewModel.nextNavigationStop() {
            return "Start from \(nextStop.name)"
        }

        return "All stops visited"
    }

    private var subtitle: String {
        if viewModel.isPlanCompleted {
            return "\(viewModel.visitedStopIDs.count) of \(viewModel.stops.count) stops completed"
        }

        if viewModel.isNavigatingRoute {
            return "\(viewModel.visitedStopIDs.count) completed"
        }

        if viewModel.nextNavigationStop() == nil {
            return "All \(viewModel.visitedStopIDs.count) stops completed"
        }

        return "Your navigation app will use your current location"
    }

    private var nextButtonTitle: String {
        "Complete leg"
    }

    private var navigationBackground: Color {
        viewModel.nextNavigationStop() == nil ? Color(.tertiaryLabel) : Color(.systemBlue)
    }
}

private enum RouteStopRole {
    case single
    case start
    case waypoint
    case destination

    init(index: Int, total: Int) {
        if total <= 1 {
            self = .single
        } else if index == 0 {
            self = .start
        } else if index == total - 1 {
            self = .destination
        } else {
            self = .waypoint
        }
    }

    var label: String {
        switch self {
        case .single:
            return "Stop"
        case .start:
            return "Start"
        case .waypoint:
            return "Waypoint"
        case .destination:
            return "Stop"
        }
    }

    var systemImage: String {
        switch self {
        case .single, .destination:
            return "mappin"
        case .start:
            return "location.fill"
        case .waypoint:
            return "circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .start:
            return Color(.systemTeal)
        case .single, .destination:
            return Color(.systemRed).opacity(0.82)
        case .waypoint:
            return Color(.tertiaryLabel)
        }
    }

    var showsTopConnector: Bool {
        switch self {
        case .single, .start:
            return false
        case .waypoint, .destination:
            return true
        }
    }

    var showsBottomConnector: Bool {
        switch self {
        case .single, .destination:
            return false
        case .start, .waypoint:
            return true
        }
    }
}

private struct StopRow: View {
    let stop: PlanStopSnapshot
    let role: RouteStopRole
    let isSelected: Bool
    let isRecentlyAdded: Bool
    let isPlannedRoute: Bool
    let isVisited: Bool
    let isNextNavigationStop: Bool
    let isActiveNavigationStop: Bool
    let isRouteCompleted: Bool
    let showsSeparator: Bool
    let onSelect: () -> Void
    let onGoNext: () -> Void
    let onGoToStop: () -> Void
    let onEditNote: () -> Void
    let onMarkCompleted: () -> Void
    let onMarkIncomplete: () -> Void
    let onMarkNotStarted: () -> Void
    let onDelete: () -> Void
    @GestureState private var swipeTranslation: CGFloat = 0
    @State private var swipeOffset: CGFloat = 0
    @State private var rowWidth: CGFloat = 0
    @State private var isCommittingDelete = false

    private let swipeActionWidth: CGFloat = 86

    var body: some View {
        ZStack {
            activeSwipeColor

            swipeActionsBackground

            rowContent
                .offset(x: effectiveSwipeOffset)
                .gesture(swipeGesture)
        }
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear {
                        rowWidth = proxy.size.width
                    }
                    .onChange(of: proxy.size.width) { _, width in
                        rowWidth = width
                    }
            }
        }
        .clipped()
        .accessibilityIdentifier("plan-stop-row")
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private var swipeActionsBackground: some View {
        if effectiveSwipeOffset > 0 {
            HStack(spacing: 0) {
                editAction
                Spacer(minLength: 0)
            }
        } else if effectiveSwipeOffset < 0 {
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                deleteAction
                    .frame(width: max(swipeActionWidth, abs(effectiveSwipeOffset)))
            }
        }
    }

    private var rowContent: some View {
        HStack(alignment: .top, spacing: 12) {
            RouteStopIndicator(
                role: role,
                isSelected: isSelected,
                isPlannedRoute: isPlannedRoute,
                isVisited: isVisited,
                isActiveNavigationStop: isActiveNavigationStop
            )

            VStack(alignment: .leading, spacing: 4) {
                Text(roleText)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(roleLabelColor)
                    .textCase(.uppercase)
                Text(stop.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isVisited ? Color.secondary : Color.primary)
                    .lineLimit(1)
                Text(stop.formattedAddress)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                if !stop.note.isEmpty {
                    Text(stop.note)
                        .font(.caption)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .padding(.top, 2)
                }
            }

            Spacer(minLength: 8)

            HStack(spacing: 6) {
                if isNextNavigationStop {
                    Button(action: onGoNext) {
                        Label("Go", systemImage: "location.north.fill")
                            .labelStyle(.titleAndIcon)
                            .font(.caption.weight(.bold))
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                    .accessibilityLabel("Go to \(stop.name)")
                }

                Menu {
                    if !isRouteCompleted {
                        Section("Navigation") {
                            Button(navigationActionTitle, systemImage: "location.north.line", action: onGoToStop)
                        }

                        Section("Progress") {
                            if stop.progressState != .completed {
                                Button("Mark completed", systemImage: "checkmark.circle", action: onMarkCompleted)
                            }
                            if stop.progressState != .inProgress {
                                Button("Mark in progress", systemImage: "location.circle", action: onMarkIncomplete)
                            }
                            if stop.progressState != .notStarted {
                                Button("Mark not started", systemImage: "circle", action: onMarkNotStarted)
                            }
                        }
                    }

                    Section {
                        Button("Edit stop", systemImage: "pencil", action: onEditNote)
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 34, height: 34)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Stop actions")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(.systemBackground))
        .overlay(alignment: .leading) {
            if isSelected || isActiveNavigationStop {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Color(.systemBlue).opacity(isActiveNavigationStop ? 0.7 : 0.34))
                    .frame(width: 3)
                    .padding(.vertical, 12)
            }
        }
        .overlay(alignment: .bottom) {
            if showsSeparator {
                Divider()
                    .padding(.leading, 58)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if swipeOffset == 0 {
                onSelect()
            } else {
                closeSwipe()
            }
        }
    }

    private var editAction: some View {
        Button(action: editFromSwipe) {
            VStack(spacing: 4) {
                Image(systemName: "pencil")
                    .font(.subheadline.weight(.bold))
                Text("Edit")
                    .font(.caption2.weight(.bold))
            }
            .foregroundStyle(.white)
            .frame(width: swipeActionWidth)
            .frame(maxHeight: .infinity)
            .background(Color(.systemBlue))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Edit \(stop.name)")
    }

    private var deleteAction: some View {
        Button(action: deleteFromSwipe) {
            VStack(spacing: 4) {
                Image(systemName: "trash.fill")
                    .font(.subheadline.weight(.bold))
                Text("Delete")
                    .font(.caption2.weight(.bold))
            }
            .foregroundStyle(.white)
            .frame(width: swipeActionWidth)
            .frame(maxHeight: .infinity)
            .background(Color(.systemRed))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Delete \(stop.name)")
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 16)
            .updating($swipeTranslation) { value, state, _ in
                guard !isCommittingDelete else { return }
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                state = value.translation.width
            }
            .onEnded { value in
                guard !isCommittingDelete else { return }
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                let proposedOffset = swipeOffset + value.translation.width
                let fullSwipeThreshold = max(rowWidth * 0.62, swipeActionWidth + 34)

                if proposedOffset < -fullSwipeThreshold {
                    commitDeleteSwipe()
                    return
                }

                withAnimation(.interactiveSpring(response: 0.28, dampingFraction: 0.86)) {
                    if proposedOffset > swipeActionWidth * 0.34 {
                        swipeOffset = swipeActionWidth
                    } else if proposedOffset < -swipeActionWidth * 0.34 {
                        swipeOffset = -swipeActionWidth
                    } else {
                        swipeOffset = 0
                    }
                }
            }
    }

    private var effectiveSwipeOffset: CGFloat {
        if isCommittingDelete {
            return swipeOffset
        }

        let fullSwipeLimit = max(rowWidth, swipeActionWidth)
        return min(swipeActionWidth, max(-fullSwipeLimit, swipeOffset + swipeTranslation))
    }

    private var activeSwipeColor: Color {
        if isCommittingDelete || effectiveSwipeOffset < -swipeActionWidth {
            return Color(.systemRed)
        }

        if effectiveSwipeOffset > 0 {
            return Color(.systemBlue)
        }

        return .clear
    }

    private func closeSwipe() {
        withAnimation(.spring(response: 0.24, dampingFraction: 0.88)) {
            swipeOffset = 0
        }
    }

    private func deleteFromSwipe() {
        closeSwipe()
        onDelete()
    }

    private func editFromSwipe() {
        closeSwipe()
        onEditNote()
    }

    private func commitDeleteSwipe() {
        isCommittingDelete = true
        let offscreenOffset = -max(rowWidth, swipeActionWidth * 2)

        withAnimation(.easeOut(duration: 0.22)) {
            swipeOffset = offscreenOffset
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
            onDelete()
        }
    }

    private var roleText: String {
        if isActiveNavigationStop {
            return "In navigation"
        }

        if stop.progressState == .completed {
            return "Completed"
        }

        if stop.progressState == .inProgress {
            return "In progress"
        }

        if isNextNavigationStop {
            return "Next to travel"
        }

        if isRecentlyAdded {
            return "Added"
        }

        return role.label
    }

    private var navigationActionTitle: String {
        switch stop.progressState {
        case .notStarted: return "Go to stop"
        case .inProgress: return "Resume navigation"
        case .completed: return "Go again"
        }
    }

    private var roleLabelColor: Color {
        if isVisited {
            return Color(.secondaryLabel)
        }

        if isActiveNavigationStop {
            return Color(.systemBlue)
        }

        return isSelected ? Color(.secondaryLabel) : role.color
    }
}

private struct RouteStopIndicator: View {
    let role: RouteStopRole
    let isSelected: Bool
    let isPlannedRoute: Bool
    let isVisited: Bool
    let isActiveNavigationStop: Bool

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(connectorColor(role.showsTopConnector))
                .frame(width: isPlannedRoute ? 3 : 2, height: 10)

            ZStack {
                Circle()
                    .fill(markerFill)
                    .frame(width: isPlannedRoute ? 32 : 30, height: isPlannedRoute ? 32 : 30)

                if role == .waypoint {
                    if isVisited {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(markerColor)
                    } else {
                        Circle()
                            .fill(markerColor)
                            .frame(width: isPlannedRoute ? 10 : 8, height: isPlannedRoute ? 10 : 8)
                    }
                } else {
                    Image(systemName: isVisited ? "checkmark" : role.systemImage)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(markerColor)
                }
            }
            .overlay {
                if isPlannedRoute || isActiveNavigationStop {
                    Circle()
                        .strokeBorder(Color(.systemBlue).opacity(isSelected || isActiveNavigationStop ? 0.46 : 0.28), lineWidth: 1)
                }
            }

            Rectangle()
                .fill(connectorColor(role.showsBottomConnector))
                .frame(width: isPlannedRoute ? 3 : 2)
                .frame(maxHeight: .infinity)
        }
        .frame(width: 34)
        .frame(minHeight: 58)
        .padding(.top, -10)
    }

    private var markerColor: Color {
        if isVisited {
            return Color(.systemGreen)
        }

        if isPlannedRoute || isActiveNavigationStop {
            return Color(.systemBlue)
        }

        return role.color
    }

    private var markerFill: Color {
        markerColor.opacity(isSelected ? 0.16 : (isPlannedRoute ? 0.12 : 0.08))
    }

    private func connectorColor(_ isVisible: Bool) -> Color {
        guard isVisible else { return .clear }
        return isPlannedRoute ? Color(.systemBlue).opacity(0.38) : Color.secondary.opacity(0.28)
    }
}

private struct EmptyPlanPrompt: View {
    let isAdding: Bool
    let pendingStopName: String?
    var isFullSheet = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isAdding {
                AddingStopRow(name: pendingStopName)
            } else if isFullSheet {
                VStack(spacing: 12) {
                    Image(systemName: "mappin.slash")
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(.secondary)

                    VStack(spacing: 6) {
                        Text("No stops added yet")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text("Search for places above to start building this route.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary.opacity(0.82))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20)
                .padding(.vertical, 28)
                .background(Color(.secondarySystemBackground).opacity(0.58), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "magnifyingglass.circle.fill")
                        .font(.title2)
                        .foregroundStyle(Color(.systemBlue))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Start with a place search")
                            .font(.subheadline.weight(.semibold))
                        Text("Added locations will appear here as stops, with markers on the map.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(13)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
    }
}

private struct AddingStopRow: View {
    let name: String?

    var body: some View {
        HStack(spacing: 12) {
            ProgressView()
                .controlSize(.small)
                .frame(width: 24, height: 24)

            VStack(alignment: .leading, spacing: 3) {
                Text("Adding stop")
                    .font(.subheadline.weight(.semibold))
                Text(name ?? "Fetching place details")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()
        }
        .padding(13)
        .background(Color(.systemBlue).opacity(0.08), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct CompactStopPreview: View {
    let stop: PlanStopSnapshot
    let count: Int
    let isAdding: Bool
    let isNextStop: Bool
    let pendingStopName: String?
    let onGo: () -> Void
    let onExpand: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onExpand) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(.systemBlue).opacity(0.14))
                        Image(systemName: isAdding ? "clock" : "location.north.circle.fill")
                            .font(.headline)
                            .foregroundStyle(Color(.systemBlue))
                    }
                    .frame(width: 38, height: 38)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(labelText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(isAdding ? (pendingStopName ?? "Adding stop") : stop.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                    }

                    Spacer()

                    Text(count == 1 ? "View" : "View all")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(.systemBlue))
                }
            }
            .buttonStyle(.plain)

            if isNextStop {
                Button(action: onGo) {
                    Label("Go", systemImage: "location.north.fill")
                        .labelStyle(.iconOnly)
                        .font(.subheadline.weight(.bold))
                        .frame(width: 38, height: 38)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityLabel("Go to \(stop.name)")
            }
        }
        .padding(13)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var labelText: String {
        if isAdding {
            return "Updating route list"
        }

        return isNextStop ? "Next to travel" : "Route complete"
    }
}

private struct AddressImportSheet: View {
    @ObservedObject var viewModel: HomeMapViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var addressesText = ""
    @State private var resultMessage: String?
    @State private var importTask: Task<Void, Never>?
    @FocusState private var isEditorFocused: Bool

    private var hasAddressText: Bool {
        addressesText
            .components(separatedBy: .newlines)
            .contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextEditor(text: $addressesText)
                        .frame(minHeight: 190)
                        .focused($isEditorFocused)
                        .textInputAutocapitalization(.words)
                        .disableAutocorrection(true)
                        .accessibilityIdentifier("address-import-editor")
                } footer: {
                    Text("Paste one address per line. Numbered and bulleted lists are okay.")
                        .font(.footnote)
                        .textCase(nil)
                }

                if let progress = viewModel.addressImportProgress {
                    Section {
                        HStack(spacing: 12) {
                            ProgressView()
                                .controlSize(.small)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Resolving \(progress.currentIndex) of \(progress.totalCount)")
                                    .font(.subheadline.weight(.semibold))
                                Text(progress.currentAddress)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                    }
                }

                if let resultMessage {
                    Section {
                        Text(resultMessage)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Import Addresses")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .disabled(viewModel.isImportingStops)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        importAddresses()
                    } label: {
                        if viewModel.isImportingStops {
                            ProgressView()
                        } else {
                            Text("Import")
                        }
                    }
                    .disabled(!hasAddressText || viewModel.isImportingStops)
                }
            }
            .interactiveDismissDisabled(viewModel.isImportingStops)
            .task {
                isEditorFocused = true
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase != .active else { return }
                importTask?.cancel()
                importTask = nil
            }
            .onDisappear {
                importTask?.cancel()
                importTask = nil
            }
        }
    }

    private func importAddresses() {
        resultMessage = nil
        isEditorFocused = false
        importTask?.cancel()

        importTask = Task {
            let result = await viewModel.importStops(from: addressesText)
            guard !Task.isCancelled else { return }
            if result.failedCount == 0, result.addedCount > 0 {
                dismiss()
            } else {
                resultMessage = message(for: result)
            }
            importTask = nil
        }
    }

    private func message(for result: AddressImportResult) -> String {
        if result.totalCount == 0 {
            return "Paste at least one address to import."
        }

        if result.addedCount == 0 {
            return "No stops were added. Check the addresses and try again."
        }

        return result.summary
    }
}

private struct RoutePlannerSheet: View {
    @ObservedObject var viewModel: HomeMapViewModel
    @State private var mode: RoutePlanningMode = .shortest
    @State private var fixedStartStopID: UUID?
    @State private var fixedEndStopID: UUID?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Set how Plotly arranges the stops in this route.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 12)

                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(RoutePlanningMode.allCases.filter { $0 != .manual }) { option in
                            RoutePlanningOptionCard(
                                mode: option,
                                isSelected: mode == option,
                                action: { mode = option }
                            )
                        }

                        RoutePlanningOptionCard(
                            mode: .manual,
                            isSelected: mode == .manual,
                            action: { mode = .manual }
                        )
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Optionally choose where your route starts and ends.")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        VStack(spacing: 0) {
                            RouteEndpointMenu(
                                title: "Start from",
                                defaultTitle: defaultStartTitle,
                                stops: viewModel.stops,
                                selection: $fixedStartStopID
                            )

                            Divider()
                                .padding(.leading, 14)

                            RouteEndpointMenu(
                                title: "Finish at",
                                defaultTitle: "No fixed end",
                                stops: viewModel.stops.filter { $0.id != fixedStartStopID },
                                selection: $fixedEndStopID
                            )
                        }
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }

                    Label {
                        Text("Order suggestions use straight-line distance. They do not calculate driving distance, traffic, or travel time.")
                    } icon: {
                        Image(systemName: "info.circle")
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Optimize Route")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        viewModel.applyRoutePlan(
                            mode: mode,
                            fixedStartStopID: fixedStartStopID,
                            fixedEndStopID: fixedEndStopID
                        )
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(viewModel.stops.count < 2)
                }
            }
            .onChange(of: fixedStartStopID) { _, newValue in
                if fixedEndStopID == newValue {
                    fixedEndStopID = nil
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .tint(Color(.systemBlue))
    }

    private var defaultStartTitle: String {
        viewModel.userCoordinate == nil ? "First stop" : "Current location"
    }
}

private struct RoutePlanningOptionCard: View {
    let mode: RoutePlanningMode
    let isSelected: Bool
    let action: () -> Void

    private var title: String {
        mode == .manual ? "Keep current order" : mode.title
    }

    private var detail: String {
        switch mode {
        case .manual:
            return "Leave stops in the order shown in your itinerary."
        case .shortest:
            return "Visit the nearest next stop at each step."
        case .farthestFirst:
            return "Start with the farthest stop, then visit the nearest next."
        }
    }

    private var symbol: String {
        switch mode {
        case .manual: return "list.number"
        case .shortest: return "location.north.circle"
        case .farthestFirst: return "arrow.up.right.circle"
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(isSelected ? Color(.systemBlue) : .secondary)
                    .frame(width: 38, height: 38)
                    .background(
                        isSelected ? Color(.systemBlue).opacity(0.10) : Color(.tertiarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color(.systemBlue) : Color(.tertiaryLabel))
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                isSelected ? Color(.systemBlue).opacity(0.10) : Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color(.systemBlue).opacity(0.5) : Color(.separator).opacity(0.25),
                        lineWidth: 1
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct RouteEndpointMenu: View {
    let title: String
    let defaultTitle: String
    let stops: [PlanStopSnapshot]
    @Binding var selection: UUID?

    private var selectedTitle: String {
        stops.first(where: { $0.id == selection })?.name ?? defaultTitle
    }

    var body: some View {
        Menu {
            Button(defaultTitle) {
                selection = nil
            }

            ForEach(stops) { stop in
                Button(stop.name) {
                    selection = stop.id
                }
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(selectedTitle)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(.systemBlue))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(selectedTitle)")
    }
}

private struct RouteEditorSheet: View {
    @ObservedObject var viewModel: HomeMapViewModel
    @State private var routeName: String
    @State private var isFavorite: Bool
    @Environment(\.dismiss) private var dismiss

    init(viewModel: HomeMapViewModel) {
        self.viewModel = viewModel
        _routeName = State(initialValue: viewModel.planTitle)
        _isFavorite = State(initialValue: viewModel.isPlanFavorite)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Route name", text: $routeName)
                        .textInputAutocapitalization(.words)
                        .accessibilityIdentifier("route-name-field")

                    Toggle(isOn: $isFavorite) {
                        Label("Bookmarked", systemImage: isFavorite ? "bookmark.fill" : "bookmark")
                    }
                }

                Section {
                    HStack {
                        Text("Stops")
                        Spacer()
                        Text("\(viewModel.stops.count)")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Edit Route")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        viewModel.saveRouteDetails(title: routeName, isFavorite: isFavorite)
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct NoteEditorSheet: View {
    let stop: PlanStopSnapshot
    @Binding var note: String
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(stop.name)
                        .font(.headline)
                    Text(stop.formattedAddress)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                ZStack(alignment: .topLeading) {
                    TextEditor(text: $note)
                        .scrollContentBackground(.hidden)
                        .accessibilityLabel("Stop note")
                        .accessibilityHint("Add details or reminders about this stop.")
                        .accessibilityIdentifier("stop-note-editor")

                    if note.isEmpty {
                        Text("Add a note about this stop…")
                            .foregroundStyle(.tertiary)
                            .padding(.leading, 12)
                            .padding(.top, 14)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                    .frame(minHeight: 180)
                    .padding(8)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))

                Spacer()
            }
            .padding()
            .navigationTitle("Stop note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave()
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct ErrorBanner: View {
    let message: String
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text(message)
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Button(action: onDismiss) {
                Image(systemName: "xmark")
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss error")
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isModal)
    }
}

private struct ArrivalConfirmationModifier: ViewModifier {
    @ObservedObject var viewModel: HomeMapViewModel
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        content
            .onChange(of: viewModel.arrivalConfirmationStop) { _, stop in
                isPresented = stop != nil
            }
            .alert(
                "Have you completed this stop?",
                isPresented: $isPresented,
                presenting: viewModel.arrivalConfirmationStop
            ) { _ in
                Button("Complete leg") {
                    viewModel.confirmArrivalForActiveStop()
                }
                Button("Still in progress", role: .cancel) {
                    viewModel.keepActiveStopInProgress()
                }
            } message: { stop in
                Text("You're within 200 m of \(stop.name). Confirm before continuing to the next leg.")
            }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [UserAccount.self, Plan.self, PlanStop.self], inMemory: true)
}
