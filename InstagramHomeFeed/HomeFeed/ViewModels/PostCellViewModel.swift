import Foundation
import CoreGraphics

struct PostCellViewModel {
    let post: FeedPost

    var username: String { post.user.username }
    var avatarURL: URL? { post.user.avatarURL }
    var isVerified: Bool { post.user.isVerified }
    var mediaURL: URL { post.mediaURL }
    var thumbnailURL: URL? { post.thumbnailURL }
    var mediaType: MediaType { post.mediaType }
    var aspectRatio: CGFloat { post.aspectRatio }
    var isLiked: Bool { post.isLiked }
    var likeCount: Int { post.likeCount }
    var likesText: String { "\(post.likeCount) likes" }
    var caption: String { post.caption }
    var commentCount: Int { post.commentCount }
}
