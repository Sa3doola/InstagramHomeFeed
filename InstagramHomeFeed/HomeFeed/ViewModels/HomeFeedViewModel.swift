import Foundation

final class HomeFeedViewModel {
    private(set) var posts: [FeedPost] = []

    func loadPosts() {
        posts = MockDataProvider.generatePosts()
    }

    @discardableResult
    func toggleLike(forPostWithId id: String) -> FeedPost? {
        guard let index = posts.firstIndex(where: { $0.id == id }) else { return nil }
        posts[index].isLiked.toggle()
        if posts[index].isLiked {
            posts[index].likeCount += 1
        } else {
            posts[index].likeCount -= 1
        }
        return posts[index]
    }

    func setLiked(forPostWithId id: String) -> FeedPost? {
        guard let index = posts.firstIndex(where: { $0.id == id }) else { return nil }
        guard !posts[index].isLiked else { return posts[index] }
        posts[index].isLiked = true
        posts[index].likeCount += 1
        return posts[index]
    }

    func cellViewModel(for post: FeedPost) -> PostCellViewModel {
        if let index = posts.firstIndex(where: { $0.id == post.id }) {
            return PostCellViewModel(post: posts[index])
        }
        return PostCellViewModel(post: post)
    }
}
