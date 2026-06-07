import UIKit
import AVFoundation

final class VideoPlaybackManager {
    static let shared = VideoPlaybackManager()

    private(set) var currentPlayer: AVPlayer?
    private(set) var currentPlayerLayer: AVPlayerLayer?
    weak var currentCell: FeedPostCell?
    private(set) var currentPost: FeedPost?

    var isMuted: Bool {
        didSet {
            currentPlayer?.isMuted = isMuted
            UserDefaults.standard.set(isMuted, forKey: "videoMuteState")
        }
    }

    private var statusObservation: NSKeyValueObservation?
    private var endObserver: NSObjectProtocol?

    private init() {
        isMuted = UserDefaults.standard.object(forKey: "videoMuteState") as? Bool ?? true
    }

    func playVideo(in cell: FeedPostCell, post: FeedPost) {
        guard cell !== currentCell else { return }

        detachCurrentCell()

        let asset = VideoCacheManager.shared.asset(for: post.mediaURL)
        let playerItem = AVPlayerItem(asset: asset)

        if let player = currentPlayer {
            player.replaceCurrentItem(with: playerItem)
        } else {
            currentPlayer = AVPlayer(playerItem: playerItem)
        }

        guard let player = currentPlayer else { return }

        player.isMuted = isMuted
        player.automaticallyWaitsToMinimizeStalling = true

        let playerLayer = AVPlayerLayer(player: player)
        playerLayer.videoGravity = .resizeAspectFill
        currentPlayerLayer = playerLayer

        cell.attachPlayer(player, layer: playerLayer)
        cell.showLoadingSpinner()
        currentCell = cell
        currentPost = post

        statusObservation = playerItem.observe(\.status, options: [.new]) { [weak self, weak cell] item, _ in
            guard let self = self, let cell = cell else { return }
            if item.status == .readyToPlay {
                DispatchQueue.main.async {
                    cell.hideLoadingSpinner()
                    cell.hideThumbnail(animated: true)
                    self.currentPlayer?.play()
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { [weak self] _ in
            self?.currentPlayer?.seek(to: .zero)
            self?.currentPlayer?.play()
        }
    }

    func pauseCurrentVideo() {
        currentPlayer?.pause()
    }

    func resumeCurrentVideo() {
        currentPlayer?.play()
    }

    @discardableResult
    func toggleMute() -> Bool {
        isMuted.toggle()
        return isMuted
    }

    func detachFromCell(_ cell: FeedPostCell) {
        guard currentCell === cell else { return }
        detachCurrentCell()
    }

    func handOffPlayer() -> (AVPlayer, AVPlayerLayer)? {
        guard let player = currentPlayer, let layer = currentPlayerLayer else { return nil }
        statusObservation?.invalidate()
        statusObservation = nil
        if let observer = endObserver {
            NotificationCenter.default.removeObserver(observer)
            endObserver = nil
        }
        // Restore thumbnail so the cell isn't black while full-screen is active
        currentCell?.showThumbnail()
        currentCell = nil
        currentPost = nil
        return (player, layer)
    }

    func receivePlayer(_ player: AVPlayer, layer: AVPlayerLayer, backIntoCell cell: FeedPostCell, post: FeedPost) {
        currentPlayer = player
        currentPlayerLayer = layer
        currentCell = cell
        currentPost = post
        cell.attachPlayer(player, layer: layer)

        player.isMuted = isMuted

        if let item = player.currentItem {
            endObserver = NotificationCenter.default.addObserver(
                forName: .AVPlayerItemDidPlayToEndTime,
                object: item,
                queue: .main
            ) { [weak self] _ in
                self?.currentPlayer?.seek(to: .zero)
                self?.currentPlayer?.play()
            }
        }

        player.play()
        cell.hideThumbnail(animated: false)
    }

    private func detachCurrentCell() {
        currentPlayer?.pause()
        statusObservation?.invalidate()
        statusObservation = nil
        if let observer = endObserver {
            NotificationCenter.default.removeObserver(observer)
            endObserver = nil
        }
        currentCell?.detachPlayer()
        currentCell = nil
        currentPost = nil
    }
}
