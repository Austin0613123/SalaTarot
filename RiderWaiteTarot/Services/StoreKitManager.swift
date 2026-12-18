import Foundation
import StoreKit

struct CompletedPurchase {
    let transactionId: String
    let displayPrice: String
    let finish: () async -> Void
}

enum StorePurchaseError: LocalizedError {
    case userCancelled
    case pendingApproval
    case unverified
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .userCancelled:
            return "已取消付款。"
        case .pendingApproval:
            return "付款正在等待家人同意或 Apple 核准中。"
        case .unverified:
            return "無法驗證 Apple 付款憑證，請稍後再試。"
        case .failed(let msg):
            return msg
        }
    }
}

/// Apple StoreKit 2 消耗型與月費訂閱內購管理器（塔羅親算＋每月點蠟燭儀式）
@MainActor
final class StoreKitManager: ObservableObject {
    static let shared = StoreKitManager()

    @Published private(set) var productsByID: [String: Product] = [:]
    @Published private(set) var isLoaded = false
    @Published private(set) var isUsingLocalTestFallback = false
    @Published private(set) var hasActiveCandleSubscription = false

    private var updatesTask: Task<Void, Never>?

    private init() {
        updatesTask = Task {
            for await result in Transaction.updates {
                if case .verified(let tx) = result {
                    await tx.finish()
                }
            }
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProducts() async {
        let ids = ConsultationPlan.allCases.map(\.productID) + CandlePlan.allCases.map(\.productID)
        do {
            let fetched = try await Product.products(for: ids)
            var map: [String: Product] = [:]
            for p in fetched {
                map[p.id] = p
            }
            productsByID = map
            isUsingLocalTestFallback = map.isEmpty
            isLoaded = true
        } catch {
            isUsingLocalTestFallback = true
            isLoaded = true
        }
    }

    func displayPrice(for plan: ConsultationPlan) -> String {
        productsByID[plan.productID]?.displayPrice ?? plan.fallbackPrice
    }

    func displayPrice(for plan: CandlePlan) -> String {
        if let p = productsByID[plan.productID] {
            return plan == .monthly ? "\(p.displayPrice) / 月" : p.displayPrice
        }
        return plan.fallbackPrice
    }

    func purchase(plan: ConsultationPlan) async throws -> CompletedPurchase {
        try await purchaseProduct(productID: plan.productID, fallbackPrice: plan.fallbackPrice)
    }

    func purchase(candlePlan: CandlePlan) async throws -> CompletedPurchase {
        try await purchaseProduct(productID: candlePlan.productID, fallbackPrice: candlePlan.fallbackPrice)
    }

    func refreshActiveEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result,
               tx.productID == CandlePlan.monthly.productID,
               tx.revocationDate == nil {
                active = true
            }
        }
        hasActiveCandleSubscription = active
    }

    func restorePurchases() async throws -> Bool {
        try await AppStore.sync()
        await refreshActiveEntitlements()
        return hasActiveCandleSubscription
    }

    private func purchaseProduct(productID: String, fallbackPrice: String) async throws -> CompletedPurchase {
        if !isLoaded {
            await loadProducts()
        }

        if let product = productsByID[productID] {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    throw StorePurchaseError.unverified
                }
                return CompletedPurchase(
                    transactionId: String(transaction.id),
                    displayPrice: product.displayPrice,
                    finish: {
                        await transaction.finish()
                    }
                )
            case .userCancelled:
                throw StorePurchaseError.userCancelled
            case .pending:
                throw StorePurchaseError.pendingApproval
            @unknown default:
                throw StorePurchaseError.failed("付款流程發生未知狀態，請稍後再試。")
            }
        }

        #if DEBUG
        let simulatedTxId = "SIM_TX_\(Int(Date().timeIntervalSince1970))_\(Int.random(in: 1000...9999))"
        return CompletedPurchase(
            transactionId: simulatedTxId,
            displayPrice: fallbackPrice,
            finish: {}
        )
        #else
        throw StorePurchaseError.failed("尚未載入 Apple Store 商品資訊，請確認網路連線後重試。")
        #endif
    }
}
