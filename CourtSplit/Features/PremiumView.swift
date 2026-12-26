import StoreKit
import SwiftUI

struct PremiumView: View {
    @Environment(PremiumStore.self) private var premium
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    CourtLogoMark()
                        .frame(width: 96, height: 96)
                        .accessibilityHidden(true)
                    Text("Court Split Premium")
                        .font(.system(.title, design: .rounded, weight: .bold))
                    Text("Maak een groep per speelmoment of vriendengroep. Gebruik dezelfde speler in meerdere groepen en deel teams in voor de groep die vandaag speelt.")
                        .foregroundStyle(.secondary)
                    Text("Blik na het spelen terug op de teams. Stel spelers bij en krijg na meerdere avonden suggesties voor hun niveau.")
                        .foregroundStyle(.secondary)
                    if premium.isPremium {
                        Label("Premium is actief", systemImage: "checkmark.seal.fill")
                            .font(.headline)
                    } else {
                        purchaseActions
                    }
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
                .padding(24)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Gereed") { dismiss() }
                }
            }
            .task { if !premium.isPremium { await premium.loadProduct() } }
            .alert("Court Split Premium", isPresented: Binding(
                get: { premium.notice != nil },
                set: { if !$0 { premium.notice = nil } }
            )) {
                Button("OK", role: .cancel) { premium.notice = nil }
            } message: {
                if let notice = premium.notice { Text(notice) }
            }
        }
    }

    private var purchaseActions: some View {
        VStack(spacing: 12) {
            if premium.isLoading || premium.isBusy {
                ProgressView()
            } else if let product = premium.product {
                Button {
                    Task { await premium.purchase() }
                } label: {
                    Text("Koop Premium voor \(product.displayPrice)")
                }
                .buttonStyle(CourtPrimaryButtonStyle())
                .accessibilityIdentifier("buy-premium")
            } else {
                Text("De prijs is momenteel niet beschikbaar.")
                    .foregroundStyle(.secondary)
                Button("Probeer opnieuw") { Task { await premium.loadProduct() } }
            }
            Text("Eenmalige aankoop")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Button("Aankoop herstellen") { Task { await premium.restore() } }
                .disabled(premium.isBusy)
        }
    }
}
