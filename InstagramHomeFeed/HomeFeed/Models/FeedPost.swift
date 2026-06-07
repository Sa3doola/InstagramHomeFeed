import Foundation
import CoreGraphics

nonisolated enum MediaType: Hashable, Sendable {
    case image
    case video
}

nonisolated struct FeedPost: Hashable, Sendable {
    let id: String
    let user: FeedUser
    let mediaType: MediaType
    let mediaURL: URL
    let thumbnailURL: URL?
    let aspectRatio: CGFloat
    let caption: String
    var isLiked: Bool
    var likeCount: Int
    let commentCount: Int
    let createdAt: Date

    static func == (lhs: FeedPost, rhs: FeedPost) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
