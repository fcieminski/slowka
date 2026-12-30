import Hummingbird

struct SiteController: Sendable {
    private let card: SiteCard

    init(website: Website?) {
        card = SiteCard(
            operatorName: website?.operatorName, contact: website?.contact.text, sendsCodes: website?.mail != nil,
            isRegistrationOpen: website?.mail?.isRegistrationOpen ?? false, version: website?.version)
    }

    func addRoutes(to group: RouterGroup<VisitorContext>) { group.get("site", use: show) }

    @Sendable private func show(_ request: Request, context: VisitorContext) -> SiteCard { card }
}
