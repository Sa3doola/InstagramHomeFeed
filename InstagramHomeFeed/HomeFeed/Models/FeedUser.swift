import Foundation

nonisolated struct FeedUser: Hashable, Sendable {
    let id: String
    let username: String
    let avatarURL: URL?
    let isVerified: Bool
}
