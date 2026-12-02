import StoreKit
import Foundation

@Observable
class SubscriptionManager {
    static let shared = SubscriptionManager()

    var isPro: Bool = false
    var isLoading: Bool = false
    var message: String?

    // Product IDs (create these in App Store Connect)
    static let weeklyID   = "com.talha.lottolens.weekly"
    static let yearlyID   = "com.talha.lottolens.yearly"
    static let lifetimeID = "com.talha.lottolens.lifetime"

    private var products: [Product] = []

    init() {
        Task { await load() }
    }

    func load() async {
        do {
            products = try await Product.products(for: [
                Self.weeklyID, Self.yearlyID, Self.lifetimeID
            ])
            await updateStatus()
        } catch {
            // In debug or before App Store products exist, products will be empty — that's fine
        }
    }

    func purchase(productID: String) async {
        isLoading = true
        defer { isLoading = false }
        guard let product = products.first(where: { $0.id == productID }) else {
            // Simulate success in debug
            #if DEBUG
            isPro = true
            #else
            message = "Product not available. Try again later."
            #endif
            return
        }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified: isPro = true
                case .unverified: message = "Purchase could not be verified."
                }
            case .userCancelled: break
            case .pending: message = "Purchase is pending approval."
            @unknown default: break
            }
        } catch {
            message = "Purchase failed: \(error.localizedDescription)"
        }
    }

    func restore() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await updateStatus()
            if !isPro { message = "No active subscription found." }
        } catch {
            message = "Restore failed: \(error.localizedDescription)"
        }
    }

    private func updateStatus() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result, !tx.isUpgraded {
                isPro = true
                return
            }
        }
    }
}
