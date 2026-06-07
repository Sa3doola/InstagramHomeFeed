# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

iOS UIKit app (Swift) — Instagram Home Feed clone with MVVM architecture. Fully programmatic UI (no storyboards). Features video autoplay, double-tap like animations, expandable captions, and full-screen video with custom transitions.

## Build & Run

- **Open in Xcode**: `open InstagramHomeFeed.xcodeproj`
- **Build from CLI**: `xcodebuild -project InstagramHomeFeed.xcodeproj -scheme InstagramHomeFeed -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17' build`
- **Zero third-party dependencies** — pure UIKit + AVFoundation + CryptoKit
- **No test targets** exist yet

## Key Build Settings

- **Bundle ID**: `com.aait.InstagramHomeFeed`
- **Deployment Target**: iOS 26.2 (Xcode 26.2 toolchain)
- **Swift Version**: 5.0
- **Swift Concurrency**: `MainActor` default isolation — all types are implicitly `@MainActor`. Model types (`FeedPost`, `FeedUser`, `MediaType`) use `nonisolated` to opt out for `Sendable` conformance needed by `NSDiffableDataSource`.

## Architecture

- **Entry point**: `SceneDelegate` → `HomeFeedViewController` (programmatic, no storyboard)
- **Pattern**: MVVM — `HomeFeedViewModel` manages post data, `PostCellViewModel` wraps individual posts
- **Data flow**: `NSDiffableDataSource<Section, FeedPost>` drives the `UICollectionViewCompositionalLayout`
- **Video playback**: Single `AVPlayer` managed by `VideoPlaybackManager` singleton — attaches/detaches to cells as they scroll
- **Video caching**: Disk cache via `VideoCacheManager` (SHA256-keyed, 500MB limit). Uncached videos stream directly via HTTPS (AVPlayer native streaming). `VideoPrefetchService` downloads videos in the background for future plays.
- **Image loading**: `ImageLoaderService` singleton with `NSCache` (200 item limit) and off-main-thread decoding via `CGImageSource`

## Key File Structure

```
InstagramHomeFeed/HomeFeed/
├── Models/          — FeedPost, FeedUser (nonisolated Sendable structs)
├── Views/
│   ├── HomeFeedViewController.swift  — Main feed with compositional layout
│   ├── Cells/       — FeedPostCell (unified image+video), PlayerContainerView
│   ├── Components/  — PostHeaderView, PostActionsBar, ExpandableCaptionView, FloatingHeartAnimator, CircularAvatarImageView
│   └── FullScreenVideo/ — FullScreenVideoViewController, VideoZoomTransitionAnimator, SwipeToDismissInteractionController
├── ViewModels/      — HomeFeedViewModel, PostCellViewModel
├── Services/        — VideoPlaybackManager, VideoCacheManager, VideoPrefetchService, ImageLoaderService
├── MockData/        — MockDataProvider (20 posts with picsum/pravatar URLs)
└── Extensions/      — UIView+Layout, UIImageView+Loading, AVPlayer+Helpers
```

## Delegation Chain

`FeedPostCell` → `FeedPostCellDelegate` (implemented by `HomeFeedViewController`) for: double-tap like, like button tap, caption toggle, full-screen video. `ExpandableCaptionView` → `ExpandableCaptionViewDelegate` (implemented by `FeedPostCell`).

## Video Playback Flow

- **Scroll handling**: `scrollViewDidScroll` pauses video and schedules playback 300ms later. `scrollViewDidEndDecelerating`/`scrollViewDidEndDragging` trigger immediate playback. A loading spinner shows on the thumbnail while buffering.
- **Visibility detection**: `determineVisibleCellAndPlay()` finds the video cell with >60% visible area. If it's the same cell already attached, it calls `resumeCurrentVideo()` (not `playVideo()` which would early-return). If <40% visible, pauses.
- **Caching strategy**: `VideoCacheManager.asset(for:)` returns local `AVURLAsset` if cached on disk, otherwise returns an asset with the original HTTPS URL for native streaming. `VideoPrefetchService` downloads ±3 cells ahead in the background.

## Video Handoff (Full-Screen)

1. **Enter**: `handOffPlayer()` restores the cell's thumbnail, detaches player/layer, clears state. Cell shows thumbnail while full-screen is active.
2. **Dismiss**: `viewWillDisappear` uses `transitionCoordinator` completion (handles both close button and swipe-to-dismiss, skips on cancel). `performHandOff()` moves player back to cell via `receivePlayer(_:layer:backIntoCell:post:)`.
3. **Transition**: `VideoZoomTransitionAnimator` captures a real snapshot of the video frame via `snapshotView(afterScreenUpdates: false)` for the zoom animation.
