import SwiftUI

enum Activite { case musique, minuteur, appel, charge }

struct DynamicIsland: View {
    @State private var actives: [Activite] = []   // la première est affichée en grand
    @State private var ouvert = false
    @State private var lecture = true
    @State private var fin = Date.now
    @State private var batterie = 0

    private var principale: Activite? { actives.first }

    var body: some View {
        ZStack(alignment: .top) {
            Color(.systemBackground)
                .onTapGesture { animer { ouvert = false } }

            // Boutons de démonstration
            VStack(spacing: 16) {
                Button("Musique") { lancer(.musique) }
                Button("Minuteur 1 min") {
                    fin = .now.addingTimeInterval(60)
                    lancer(.minuteur)
                }
                Button("Appel (simulé)") { lancer(.appel) }
                Button("Charge") { montrerCharge() }
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 320)

            ile
            // Deuxième activité : petite bulle à droite
            if !ouvert, actives.count > 1 {
                icone(actives[1])
                    .frame(width: 34, height: 34)
                    .background(.black, in: Circle())
                    .offset(x: 190)
                    .onTapGesture { animer { actives.swapAt(0, 1) } }
                    .transition(.scale)
            }
        }
        .ignoresSafeArea()
        .statusBarHidden(principale != nil)
        // Branchement réel du chargeur
        .onAppear { UIDevice.current.isBatteryMonitoringEnabled = true }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryStateDidChangeNotification)) { _ in
            if UIDevice.current.batteryState == .charging { montrerCharge() }
        }
        // Retire le minuteur quand il est fini
        .task(id: fin) {
            try? await Task.sleep(for: .seconds(max(0, fin.timeIntervalSinceNow)))
            if !Task.isCancelled { retirer(.minuteur) }
        }
    }

    private var ile: some View {
        let rayon: CGFloat = ouvert ? 44 : 22
        let forme = UnevenRoundedRectangle(bottomLeadingRadius: rayon, bottomTrailingRadius: rayon, style: .continuous)
        let largeur: CGFloat = ouvert ? 400 : (principale == nil ? 212 : 340)

        return ZStack(alignment: .bottom) {
            forme.fill(.black)
            if let a = principale {
                if ouvert {
                    HStack(spacing: 16) {
                        icone(a).font(.largeTitle)
                        Text(titre(a)).font(.headline)
                        Spacer()
                        info(a).font(.title2)
                        commande(a).font(.largeTitle)
                    }
                    .padding(24)
                } else {
                    HStack {
                        icone(a)
                        Spacer()   // l'encoche est au milieu
                        info(a)
                    }
                    .font(.subheadline)
                    .padding(.horizontal, 18)
                    .frame(height: 34)
                }
            }
        }
        .foregroundStyle(.white)
        .frame(width: largeur, height: ouvert ? 150 : 34)
        .clipShape(forme)
        .contentShape(forme)
        // Toucher ou appui long : agrandir
        .onTapGesture { if principale != nil { animer { ouvert.toggle() } } }
        .onLongPressGesture { if principale != nil { animer { ouvert = true } } }
        // Balayer : vers le haut réduit, sur le côté supprime
        .gesture(DragGesture(minimumDistance: 20).onEnded { g in
            if g.translation.height < -20 { animer { ouvert = false } }
            else if abs(g.translation.width) > 40, let a = principale { retirer(a) }
        })
    }

    @ViewBuilder private func icone(_ a: Activite) -> some View {
        switch a {
        case .musique:
            Image(systemName: "waveform").foregroundStyle(.pink)
                .symbolEffect(.variableColor, isActive: lecture)
        case .minuteur: Image(systemName: "timer").foregroundStyle(.orange)
        case .appel: Image(systemName: "phone.fill").foregroundStyle(.green)
        case .charge: Image(systemName: "bolt.fill").foregroundStyle(.green)
        }
    }

    @ViewBuilder private func info(_ a: Activite) -> some View {
        switch a {
        case .musique: Image(systemName: "music.note")
        case .minuteur:
            Text(timerInterval: Date.now...max(fin, .now), countsDown: true)
                .monospacedDigit().foregroundStyle(.orange)
                .frame(width: 50)
        case .appel: Text("En ligne").foregroundStyle(.green)
        case .charge: Text("\(batterie) %").foregroundStyle(.green)
        }
    }

    @ViewBuilder private func commande(_ a: Activite) -> some View {
        switch a {
        case .musique:
            Button { lecture.toggle() } label: {
                Image(systemName: lecture ? "pause.fill" : "play.fill")
            }
        case .minuteur, .appel:
            Button { retirer(a) } label: {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
            }
        case .charge: EmptyView()
        }
    }

    private func titre(_ a: Activite) -> String {
        switch a {
        case .musique: "Mon morceau"
        case .minuteur: "Minuteur"
        case .appel: "Appel"
        case .charge: "En charge"
        }
    }

    private func animer(_ action: () -> Void) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7), action)
    }

    private func lancer(_ a: Activite) {
        animer {
            actives.removeAll { $0 == a }
            actives.insert(a, at: 0)
            ouvert = false
        }
    }

    private func retirer(_ a: Activite) {
        animer {
            if principale == a { ouvert = false }
            actives.removeAll { $0 == a }
        }
    }

    private func montrerCharge() {
        batterie = max(0, Int((UIDevice.current.batteryLevel * 100).rounded()))
        lancer(.charge)
        Task {
            try? await Task.sleep(for: .seconds(3))
            retirer(.charge)
        }
    }
}

#Preview {
    DynamicIsland()
}
