import Foundation

final class VideoPrefetchService {
    static let shared = VideoPrefetchService()

    private let prefetchQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 2
        queue.qualityOfService = .utility
        return queue
    }()

    private var activeTasks: [URL: URLSessionDataTask] = [:]
    private var completedURLs: Set<URL> = []
    private let lock = NSLock()

    private init() {}

    func prefetchVideos(for posts: [FeedPost]) {
        let videoPosts = posts.filter { $0.mediaType == .video }

        for post in videoPosts {
            let url = post.mediaURL

            lock.lock()
            let alreadyCompleted = completedURLs.contains(url)
            let alreadyActive = activeTasks[url] != nil
            let alreadyCached = VideoCacheManager.shared.cachedFileURL(for: url) != nil
            lock.unlock()

            guard !alreadyCompleted, !alreadyActive, !alreadyCached else { continue }

            var request = URLRequest(url: url)
            request.networkServiceType = .background

            let task = URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
                guard let self = self else { return }

                self.lock.lock()
                self.activeTasks.removeValue(forKey: url)
                self.lock.unlock()

                guard let data = data, error == nil else { return }

                VideoCacheManager.shared.cacheVideoData(data, for: url)

                self.lock.lock()
                self.completedURLs.insert(url)
                self.lock.unlock()
            }
            task.priority = URLSessionTask.lowPriority

            lock.lock()
            activeTasks[url] = task
            lock.unlock()

            task.resume()
        }
    }

    func cancelPrefetch(for posts: [FeedPost]) {
        let videoPosts = posts.filter { $0.mediaType == .video }

        lock.lock()
        for post in videoPosts {
            activeTasks[post.mediaURL]?.cancel()
            activeTasks.removeValue(forKey: post.mediaURL)
        }
        lock.unlock()
    }
}
