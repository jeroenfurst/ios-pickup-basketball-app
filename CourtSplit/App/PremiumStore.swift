import Foundation
import Observation
import StoreKit

@MainActor
@Observable
final class PremiumStore {
    static let productID = "courtsplit.premium"

    private(set) var isPremium = false
    private(set) var product: Product?
    private(set) var isLoading = false
    private(set) var isBusy = false
    var notice: LocalizedStringResource?
    private var entitlementCheck = 0

    private let testEntitlement: Bool? = {
        #if DEBUG && targetEnvironment(simulator)
        let environment = ProcessInfo.processInfo.environment
        guard let testStore = environment["COURT_SPLIT_TEST_STORE"],
              UUID(uuidString: testStore) != nil else { return nil }
        switch environment["COURT_SPLIT_TEST_PREMIUM"] {
        case "1": return true
        case "0": return false
        default: return nil
        }
        #else
        return nil
        #endif
    }()

    init() {
        isPremium = testEntitlement ?? false
    }

    func observeTransactions() async {
        guard testEntitlement == nil else { return }
        for await update in Transaction.updates {
            guard case .verified(let transaction) = update,
                  transaction.productID == Self.productID else { continue }
            await refreshEntitlement()
            await transaction.finish()
        }
    }

    func refreshEntitlement() async {
        guard testEntitlement == nil else { return }
        entitlementCheck += 1
        let check = entitlementCheck
        var ownsPremium = false
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                ownsPremium = true
                break
            }
        }
        guard check == entitlementCheck, !Task.isCancelled else { return }
        isPremium = ownsPremium
    }

    func loadProduct() async {
        guard product == nil, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        product = try? await Product.products(for: [Self.productID]).first
    }

    func purchase() async {
        guard let product, !isPremium, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        notice = nil

        do {
            switch try await product.purchase() {
            case .success(let result):
                guard case .verified(let transaction) = result,
                      transaction.productID == Self.productID,
                      transaction.revocationDate == nil else {
                    notice = "De aankoop kon niet worden geverifieerd."
                    return
                }
                entitlementCheck += 1
                isPremium = true
                await transaction.finish()
            case .pending:
                notice = "De aankoop wacht op goedkeuring."
            case .userCancelled:
                break
            @unknown default:
                notice = "Aankopen is niet gelukt. Probeer het opnieuw."
            }
        } catch StoreKitError.userCancelled {
            return
        } catch {
            notice = "Aankopen is niet gelukt. Probeer het opnieuw."
        }
    }

    func restore() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        notice = nil

        do {
            try await AppStore.sync()
            await refreshEntitlement()
            if !isPremium { notice = "Er is geen Premium-aankoop gevonden." }
        } catch StoreKitError.userCancelled {
            return
        } catch {
            await refreshEntitlement()
            if !isPremium { notice = "Herstellen is niet gelukt. Probeer het opnieuw." }
        }
    }
}
