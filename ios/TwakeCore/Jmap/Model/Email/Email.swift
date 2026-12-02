import Foundation

struct Email: Codable {
    let id: String
    let subject: String?
    let preview: String?
    let from: [EmailAddress]?
    let receivedAt: String?
    let mailboxIds: [String: Bool]?
    let keywords: [String: Bool]?

    /// Mail the user already read, or wrote (drafts, and sent mail which the
    /// server marks seen), does not deserve a notification.
    var isNotifiable: Bool {
        guard let keywords = keywords else { return true }
        return keywords["$seen"] != true && keywords["$draft"] != true
    }
    
    func getSenderName() -> String? {
        if (from == nil || from?.isEmpty == true) {
            return nil
        }
        return from?.first?.name ?? from?.first?.email
    }
}
