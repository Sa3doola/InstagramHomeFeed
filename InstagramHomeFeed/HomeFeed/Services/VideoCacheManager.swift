import Foundation
import AVFoundation
import CryptoKit

final class VideoCacheManager {
    static let shared = VideoCacheManager()

    private let diskCacheURL: URL
    private let maxDiskSize: UInt64 = 500_000_000
    private let fileManager = FileManager.default
    private let ioQueue = DispatchQueue(label: "com.feed.videocache", qos: .utility)

    private init() {
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        diskCacheURL = caches.appendingPathComponent("VideoCache", isDirectory: true)
        try? fileManager.createDirectory(at: diskCacheURL, withIntermediateDirectories: true)
    }

    func cachedFileURL(for remoteURL: URL) -> URL? {
        let key = cacheKey(for: remoteURL)
        let fileURL = diskCacheURL.appendingPathComponent("\(key).mp4")
        guard fileManager.fileExists(atPath: fileURL.path) else { return nil }
        try? fileManager.setAttributes(
            [.modificationDate: Date()],
            ofItemAtPath: fileURL.path
        )
        return fileURL
    }

    func cacheVideoData(_ data: Data, for remoteURL: URL) {
        ioQueue.async { [weak self] in
            guard let self = self else { return }
            let key = self.cacheKey(for: remoteURL)
            let fileURL = self.diskCacheURL.appendingPathComponent("\(key).mp4")
            try? data.write(to: fileURL, options: .atomic)
            self.trimCacheIfNeeded()
        }
    }

    func asset(for remoteURL: URL) -> AVURLAsset {
        if let localURL = cachedFileURL(for: remoteURL) {
            return AVURLAsset(
                url: localURL,
                options: [AVURLAssetPreferPreciseDurationAndTimingKey: true]
            )
        }

        // Use original HTTPS URL directly — AVPlayer handles streaming natively.
        // The prefetch service caches videos in the background for future plays.
        return AVURLAsset(url: remoteURL)
    }

    private func cacheKey(for url: URL) -> String {
        let data = Data(url.absoluteString.utf8)
        let hash = SHA256.hash(data: data)
        return hash.map { String(format: "%02x", $0) }.joined()
    }

    private func trimCacheIfNeeded() {
        guard let enumerator = fileManager.enumerator(
            at: diskCacheURL,
            includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return }

        var files: [(url: URL, date: Date, size: UInt64)] = []
        var totalSize: UInt64 = 0

        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey]),
                  let date = values.contentModificationDate,
                  let size = values.fileSize else { continue }
            let fileSize = UInt64(size)
            files.append((fileURL, date, fileSize))
            totalSize += fileSize
        }

        guard totalSize > maxDiskSize else { return }

        files.sort { $0.date < $1.date }
        for file in files {
            guard totalSize > maxDiskSize else { break }
            try? fileManager.removeItem(at: file.url)
            totalSize -= file.size
        }
    }
}
