import SwiftUI

struct SettingsView: View {
    @Environment(LottoStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(SubscriptionManager.self) private var subs
    @State private var showDeleteConfirm = false
    @State private var showDeleteDone    = false

    var body: some View {
        ZStack {
            L.bg.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {

                    // MARK: Appearance
                    settingsSection(title: ls("Appearance", "Apariencia")) {
                        VStack(spacing: 0) {
                            ForEach(AppSettings.SchemeChoice.allCases, id: \.self) { choice in
                                @Bindable var s = settings
                                Button {
                                    withAnimation(.snappy) { s.scheme = choice }
                                } label: {
                                    HStack {
                                        Image(systemName: schemeIcon(choice))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(settings.scheme == choice ? L.green : L.inkSoft)
                                            .frame(width: 28)
                                        Text(choice.label)
                                            .font(.system(size: 15, weight: .medium))
                                            .foregroundStyle(L.ink)
                                        Spacer()
                                        if settings.scheme == choice {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 13, weight: .bold))
                                                .foregroundStyle(L.green)
                                        }
                                    }
                                    .padding(.vertical, 13)
                                    .padding(.horizontal, 4)
                                }
                                .buttonStyle(.plain)
                                if choice != AppSettings.SchemeChoice.allCases.last {
                                    Divider().background(L.hairline)
                                }
                            }
                        }
                        .lCard()
                    }

                    // MARK: Language
                    settingsSection(title: ls("Language", "Idioma")) {
                        VStack(spacing: 0) {
                            ForEach(AppSettings.Lang.allCases, id: \.self) { lang in
                                @Bindable var s = settings
                                Button {
                                    withAnimation(.snappy) { s.language = lang }
                                } label: {
                                    HStack {
                                        Text(lang == .english ? "🇺🇸" : "🇲🇽")
                                            .font(.system(size: 20))
                                            .frame(width: 28)
                                        Text(lang.label)
                                            .font(.system(size: 15, weight: .medium))
                                            .foregroundStyle(L.ink)
                                        Spacer()
                                        if settings.language == lang {
                                            Image(systemName: "checkmark")
                                                .font(.system(size: 13, weight: .bold))
                                                .foregroundStyle(L.green)
                                        }
                                    }
                                    .padding(.vertical, 13)
                                    .padding(.horizontal, 4)
                                }
                                .buttonStyle(.plain)
                                if lang != AppSettings.Lang.allCases.last {
                                    Divider().background(L.hairline)
                                }
                            }
                        }
                        .lCard()
                    }

                    // MARK: Notifications
                    settingsSection(title: ls("Notifications", "Notificaciones")) {
                        VStack(spacing: 0) {
                            notifRow(
                                icon: "clock.badge",
                                title: ls("5 min before draw", "5 min antes del sorteo"),
                                subtitle: ls("Powerball, Mega Millions & Cash4Life",
                                            "Powerball, Mega Millions y Cash4Life")
                            ) {
                                NotificationManager.shared.schedulePreDrawNotifications()
                            }
                            Divider().background(L.hairline)
                            notifRow(
                                icon: "calendar.badge.clock",
                                title: ls("Daily Cash4Life reminder", "Recordatorio diario Cash4Life"),
                                subtitle: ls("Every day at 8:00 PM", "Todos los días a las 8:00 PM")
                            ) {
                                NotificationManager.shared.scheduleDailyDrawReminder()
                            }
                        }
                        .lCard()
                    }

                    // MARK: Subscription
                    if !subs.isPro {
                        settingsSection(title: ls("Subscription", "Suscripción")) {
                            VStack(spacing: 12) {
                                HStack(spacing: 12) {
                                    Image(systemName: "crown.fill")
                                        .font(.system(size: 22))
                                        .foregroundStyle(L.gold)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(ls("Go Pro", "Hazte Pro"))
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(L.ink)
                                        Text(ls("Unlimited scans · Jackpot alerts · Smart Picks",
                                                "Escaneos ilimitados · Alertas de premio · Picks"))
                                            .font(.system(size: 12))
                                            .foregroundStyle(L.inkSoft)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(L.inkSoft)
                                        .font(.system(size: 13))
                                }
                            }
                            .lCard()
                        }
                    }

                    // MARK: Privacy & Data
                    settingsSection(title: ls("Privacy & Data", "Privacidad y Datos")) {
                        VStack(spacing: 0) {
                            Link(destination: URL(string: "https://tdalbudak.github.io/lottolens-app/privacy.html")!) {
                                settingsLinkRow(icon: "lock.shield", title: ls("Privacy Policy", "Política de Privacidad"))
                            }
                            Divider().background(L.hairline)
                            Link(destination: URL(string: "https://tdalbudak.github.io/lottolens-app/terms.html")!) {
                                settingsLinkRow(icon: "doc.text", title: ls("Terms of Use", "Términos de Uso"))
                            }
                            Divider().background(L.hairline)
                            Button {
                                showDeleteConfirm = true
                            } label: {
                                HStack {
                                    Image(systemName: "trash.fill")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(.red)
                                        .frame(width: 28)
                                    Text(ls("Delete All My Data", "Eliminar Todos Mis Datos"))
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(.red)
                                    Spacer()
                                }
                                .padding(.vertical, 13)
                                .padding(.horizontal, 4)
                            }
                            .buttonStyle(.plain)
                        }
                        .lCard()
                    }

                    Text(ls("Lotto Scan does not store data on external servers. All ticket data lives only on this device.",
                            "Lotto Scan no almacena datos en servidores externos. Todos los datos de boletos viven solo en este dispositivo."))
                        .font(.system(size: 11))
                        .foregroundStyle(L.inkSoft.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 4)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 100)
            }
        }
        .navigationTitle(ls("Settings", "Ajustes"))
        .confirmationDialog(
            ls("Delete All Data?", "¿Eliminar todos los datos?"),
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button(ls("Delete Everything", "Eliminar todo"), role: .destructive) {
                store.deleteAllData()
                showDeleteDone = true
            }
            Button(ls("Cancel", "Cancelar"), role: .cancel) {}
        } message: {
            Text(ls("This will permanently delete all your saved tickets, scan history, and preferences. This cannot be undone.",
                    "Esto eliminará permanentemente todos tus boletos guardados, historial de escaneos y preferencias. Esta acción no se puede deshacer."))
        }
        .alert(ls("Data Deleted", "Datos eliminados"), isPresented: $showDeleteDone) {
            Button("OK") {}
        } message: {
            Text(ls("All your data has been removed from this device.",
                    "Todos tus datos han sido eliminados de este dispositivo."))
        }
    }

    // MARK: - Helpers
    private func settingsSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(L.inkSoft)
                .padding(.leading, 4)
            content()
        }
    }

    private func notifRow(icon: String, title: String, subtitle: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(L.green)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(L.ink)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(L.inkSoft)
                }
                Spacer()
                Text(ls("Enable", "Activar"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(L.green)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(L.green.opacity(0.12), in: .capsule)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 4)
        }
        .buttonStyle(.plain)
    }

    private func settingsLinkRow(icon: String, title: String) -> some View {
        HStack {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(L.inkSoft)
                .frame(width: 28)
            Text(title)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(L.ink)
            Spacer()
            Image(systemName: "arrow.up.right")
                .font(.system(size: 12))
                .foregroundStyle(L.inkSoft)
        }
        .padding(.vertical, 13)
        .padding(.horizontal, 4)
    }

    private func schemeIcon(_ choice: AppSettings.SchemeChoice) -> String {
        switch choice {
        case .system: return "circle.lefthalf.filled"
        case .dark:   return "moon.fill"
        case .light:  return "sun.max.fill"
        }
    }
}
