import Foundation
import StoreKit

/// StoreKit 2: the "Deep Field" level pack (non-consumable) and hint bundles (consumable).
@MainActor
final class StoreManager: ObservableObject {
    static let shared = StoreManager()

    static let deepFieldID = "com.mabram12.pullstar.deepfield"
    static let hints10ID = "com.mabram12.pullstar.hints10"
    static let hints30ID = "com.mabram12.pullstar.hints30"
    static let allIDs = [deepFieldID, hints10ID, hints30ID]

    @Published private(set) var products: [Product] = []
    @Published private(set) var loading = false
    @Published var message: String?

    private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                await self?.handle(result)
            }
        }
    }

    func product(_ id: String) -> Product? { products.first { $0.id == id } }

    func load() async {
        loading = true
        defer { loading = false }
        do {
            products = try await Product.products(for: StoreManager.allIDs)
                .sorted { $0.price < $1.price }
        } catch {
            message = "The store is unavailable right now."
        }
        await refreshEntitlements()
    }

    func refreshEntitlements() async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == StoreManager.deepFieldID, t.revocationDate == nil {
                PlayerProgress.shared.deepFieldOwned = true
            }
        }
    }

    func buy(_ product: Product) async {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                await handle(verification)
            case .pending:
                message = "Purchase pending approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = "Purchase failed: \(error.localizedDescription)"
        }
    }

    func restore() async {
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            message = PlayerProgress.shared.deepFieldOwned ? "Deep Field restored." : "Nothing to restore."
        } catch {
            message = "Restore failed."
        }
    }

    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let t) = result else { return }
        switch t.productID {
        case StoreManager.deepFieldID:
            PlayerProgress.shared.deepFieldOwned = t.revocationDate == nil
            if t.revocationDate == nil { message = "Deep Field unlocked." }
        case StoreManager.hints10ID:
            PlayerProgress.shared.addHints(10)
            message = "+10 hints"
        case StoreManager.hints30ID:
            PlayerProgress.shared.addHints(30)
            message = "+30 hints"
        default:
            break
        }
        await t.finish()
    }
}
