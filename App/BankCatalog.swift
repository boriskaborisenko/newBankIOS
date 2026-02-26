import Foundation

struct BankIdentity: Identifiable, Hashable {
    let id: String
    let name: String
    let whiteLogoAssetName: String
    let blackLogoAssetName: String
}

enum BankCatalog {
    static let all: [BankIdentity] = [
        .init(
            id: "monobank",
            name: "Monobank",
            whiteLogoAssetName: "MonobankLogoWhite",
            blackLogoAssetName: "MonobankLogoBlack"
        ),
        .init(
            id: "maib",
            name: "MAIB",
            whiteLogoAssetName: "MAIBLogoWhite",
            blackLogoAssetName: "MAIBLogoBlack"
        )
    ]

    static func bank(for id: String?) -> BankIdentity? {
        guard let id else { return nil }
        return all.first(where: { $0.id == id })
    }
}
