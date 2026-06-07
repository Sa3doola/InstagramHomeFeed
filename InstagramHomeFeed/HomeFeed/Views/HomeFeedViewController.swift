import UIKit
import AVFoundation

final class HomeFeedViewController: UIViewController {

    // MARK: - Types

    nonisolated enum Section: Sendable {
        case main
    }

    // MARK: - Properties

    private let viewModel = HomeFeedViewModel()

    private lazy var collectionView: UICollectionView = {
        let cv = UICollectionView(frame: .zero, collectionViewLayout: createLayout())
        cv.backgroundColor = .systemBackground
        cv.translatesAutoresizingMaskIntoConstraints = false
        cv.register(FeedPostCell.self, forCellWithReuseIdentifier: FeedPostCell.reuseIdentifier)
        cv.delegate = self
        cv.prefetchDataSource = self
        cv.isPrefetchingEnabled = true
        return cv
    }()

    private var dataSource: UICollectionViewDiffableDataSource<Section, FeedPost>!
    private var playbackDelayWorkItem: DispatchWorkItem?
    private weak var currentlyPlayingCell: FeedPostCell?
    private var isScrollingFast = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupNavigationBar()
        setupCollectionView()
        configureDataSource()
        loadData()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Ensure layout is complete so visible cells are available
        collectionView.layoutIfNeeded()
        determineVisibleCellAndPlay()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        VideoPlaybackManager.shared.pauseCurrentVideo()
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        isScrollingFast = false
    }

    // MARK: - Setup

    private func setupNavigationBar() {
        let titleLabel = UILabel()
        titleLabel.text = "Instagram"
        titleLabel.font = UIFont(name: "HelveticaNeue-Bold", size: 22) ?? .systemFont(ofSize: 22, weight: .bold)
        navigationItem.leftBarButtonItem = UIBarButtonItem(customView: titleLabel)
        navigationController?.navigationBar.prefersLargeTitles = false
    }

    private func setupCollectionView() {
        view.addSubview(collectionView)
        collectionView.pinToEdges(of: view)
    }

    private func createLayout() -> UICollectionViewCompositionalLayout {
        let itemSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1.0),
            heightDimension: .estimated(500)
        )
        let item = NSCollectionLayoutItem(layoutSize: itemSize)

        let groupSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1.0),
            heightDimension: .estimated(500)
        )
        let group = NSCollectionLayoutGroup.vertical(layoutSize: groupSize, subitems: [item])

        let section = NSCollectionLayoutSection(group: group)
        return UICollectionViewCompositionalLayout(section: section)
    }

    private func configureDataSource() {
        dataSource = UICollectionViewDiffableDataSource<Section, FeedPost>(
            collectionView: collectionView
        ) { [weak self] collectionView, indexPath, post in
            guard let self = self,
                  let cell = collectionView.dequeueReusableCell(
                      withReuseIdentifier: FeedPostCell.reuseIdentifier,
                      for: indexPath
                  ) as? FeedPostCell else {
                return UICollectionViewCell()
            }
            let cellVM = self.viewModel.cellViewModel(for: post)
            cell.configure(with: cellVM)
            cell.delegate = self
            return cell
        }
    }

    private func loadData() {
        viewModel.loadPosts()
        var snapshot = NSDiffableDataSourceSnapshot<Section, FeedPost>()
        snapshot.appendSections([.main])
        snapshot.appendItems(viewModel.posts)
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    // MARK: - Video Visibility

    private func determineVisibleCellAndPlay() {
        let visibleCells = collectionView.visibleCells.compactMap { $0 as? FeedPostCell }
        let bounds = collectionView.bounds

        var bestCell: FeedPostCell?
        var bestRatio: CGFloat = 0
        var bestPost: FeedPost?

        for cell in visibleCells {
            guard let indexPath = collectionView.indexPath(for: cell) else { continue }
            let post = viewModel.posts[indexPath.item]
            guard post.mediaType == .video else { continue }

            let cellFrame = cell.frame
            let intersection = bounds.intersection(cellFrame)
            guard !intersection.isNull else { continue }

            let ratio = intersection.height / cellFrame.height
            if ratio > bestRatio {
                bestRatio = ratio
                bestCell = cell
                bestPost = post
            }
        }

        if bestRatio > 0.6, let cell = bestCell, let post = bestPost {
            if cell === VideoPlaybackManager.shared.currentCell {
                // Same cell still visible — just resume playback
                VideoPlaybackManager.shared.resumeCurrentVideo()
            } else {
                VideoPlaybackManager.shared.playVideo(in: cell, post: post)
            }
            currentlyPlayingCell = cell
        } else if bestRatio < 0.4 {
            VideoPlaybackManager.shared.pauseCurrentVideo()
            currentlyPlayingCell = nil
        }
    }

    private func schedulePlaybackAfterScroll() {
        playbackDelayWorkItem?.cancel()
        let workItem = DispatchWorkItem { [weak self] in
            self?.isScrollingFast = false
            self?.determineVisibleCellAndPlay()
        }
        playbackDelayWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: workItem)
    }
}

// MARK: - UICollectionViewDelegate

extension HomeFeedViewController: UICollectionViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        // Cancel any pending playback start
        playbackDelayWorkItem?.cancel()

        // Pause current video during active scrolling to prevent stutter
        if !isScrollingFast {
            isScrollingFast = true
            VideoPlaybackManager.shared.pauseCurrentVideo()
        }

        // Re-schedule playback 300ms from now
        schedulePlaybackAfterScroll()
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        // Scroll fully stopped — play immediately (cancel the pending delay)
        playbackDelayWorkItem?.cancel()
        isScrollingFast = false
        determineVisibleCellAndPlay()
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate {
            // Finger lifted and no deceleration — play immediately
            playbackDelayWorkItem?.cancel()
            isScrollingFast = false
            determineVisibleCellAndPlay()
        }
    }
}

// MARK: - UICollectionViewDataSourcePrefetching

extension HomeFeedViewController: UICollectionViewDataSourcePrefetching {
    func collectionView(_ collectionView: UICollectionView, prefetchItemsAt indexPaths: [IndexPath]) {
        let posts = indexPaths.compactMap { indexPath -> FeedPost? in
            guard indexPath.item < viewModel.posts.count else { return nil }
            return viewModel.posts[indexPath.item]
        }
        VideoPrefetchService.shared.prefetchVideos(for: posts)
    }

    func collectionView(_ collectionView: UICollectionView, cancelPrefetchingForItemsAt indexPaths: [IndexPath]) {
        let posts = indexPaths.compactMap { indexPath -> FeedPost? in
            guard indexPath.item < viewModel.posts.count else { return nil }
            return viewModel.posts[indexPath.item]
        }
        VideoPrefetchService.shared.cancelPrefetch(for: posts)
    }
}

// MARK: - FeedPostCellDelegate

extension HomeFeedViewController: FeedPostCellDelegate {

    func feedPostCell(_ cell: FeedPostCell, didDoubleTapLikeAt point: CGPoint) {
        guard let indexPath = collectionView.indexPath(for: cell) else { return }
        let post = viewModel.posts[indexPath.item]
        let wasAlreadyLiked = post.isLiked

        FloatingHeartAnimator.animateHeart(
            from: point,
            in: cell.mediaContainer,
            toLikeButton: cell.heartButton,
            alreadyLiked: wasAlreadyLiked
        ) { }

        if !wasAlreadyLiked {
            if let updatedPost = viewModel.setLiked(forPostWithId: post.id) {
                cell.updateLikeState(isLiked: updatedPost.isLiked, likeCount: updatedPost.likeCount, animated: false)
            }
        }
    }

    func feedPostCell(_ cell: FeedPostCell, didTapLikeButton button: UIButton) {
        guard let indexPath = collectionView.indexPath(for: cell) else { return }
        let post = viewModel.posts[indexPath.item]
        if let updatedPost = viewModel.toggleLike(forPostWithId: post.id) {
            cell.updateLikeState(isLiked: updatedPost.isLiked, likeCount: updatedPost.likeCount, animated: true)
        }
    }

    func feedPostCellDidToggleCaption(_ cell: FeedPostCell) {
        UIView.animate(withDuration: 0.3) {
            self.collectionView.performBatchUpdates(nil)
        }
    }

    func feedPostCell(_ cell: FeedPostCell, didTapFullScreenWithPlayer player: AVPlayer, sourceFrame: CGRect) {
        guard let indexPath = collectionView.indexPath(for: cell) else { return }
        let post = viewModel.posts[indexPath.item]

        guard let (handedPlayer, handedLayer) = VideoPlaybackManager.shared.handOffPlayer() else { return }

        let fullScreenVC = FullScreenVideoViewController(
            player: handedPlayer,
            playerLayer: handedLayer,
            post: post,
            sourceFrame: sourceFrame
        )

        fullScreenVC.onDismiss = { [weak cell, post] returnedPlayer, returnedLayer in
            guard let cell = cell else { return }
            VideoPlaybackManager.shared.receivePlayer(returnedPlayer, layer: returnedLayer, backIntoCell: cell, post: post)
            cell.updateMuteButton(isMuted: VideoPlaybackManager.shared.isMuted)
        }

        present(fullScreenVC, animated: true)
    }
}
