import UIKit
import ImageIO

final class ImageLoaderService {
    static let shared = ImageLoaderService()

    private let imageCache = NSCache<NSString, UIImage>()
    private var activeTasks: [UUID: URLSessionDataTask] = [:]
    private let lock = NSLock()

    private init() {
        imageCache.countLimit = 200
    }

    @discardableResult
    func loadImage(from url: URL, completion: @escaping (UIImage?) -> Void) -> UUID {
        let taskId = UUID()
        let key = url.absoluteString as NSString

        if let cached = imageCache.object(forKey: key) {
            DispatchQueue.main.async { completion(cached) }
            return taskId
        }

        let task = URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            guard let self = self, let data = data, error == nil else {
                DispatchQueue.main.async { completion(nil) }
                return
            }

            self.lock.lock()
            self.activeTasks.removeValue(forKey: taskId)
            self.lock.unlock()

            let decoded = self.downsample(data: data, scale: 3.0)
            if let image = decoded {
                self.imageCache.setObject(image, forKey: key)
            }
            DispatchQueue.main.async { completion(decoded) }
        }

        lock.lock()
        activeTasks[taskId] = task
        lock.unlock()

        task.resume()
        return taskId
    }

    func cancel(taskId: UUID) {
        lock.lock()
        let task = activeTasks.removeValue(forKey: taskId)
        lock.unlock()
        task?.cancel()
    }

    private func downsample(data: Data, scale: CGFloat) -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceShouldCache: false
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, options as CFDictionary) else {
            return UIImage(data: data)
        }

        let maxDimension = 1080 * scale
        let downsampleOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension
        ]

        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, downsampleOptions as CFDictionary) else {
            return UIImage(data: data)
        }

        return UIImage(cgImage: cgImage)
    }
}
