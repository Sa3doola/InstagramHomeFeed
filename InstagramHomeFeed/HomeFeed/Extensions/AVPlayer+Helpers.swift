import AVFoundation

extension CMTime {
    var formattedString: String {
        guard isValid, !isIndefinite else { return "0:00" }
        let totalSeconds = Int(CMTimeGetSeconds(self))
        guard totalSeconds >= 0 else { return "0:00" }
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

extension AVPlayer {
    var formattedCurrentTime: String {
        currentTime().formattedString
    }

    var formattedDuration: String {
        currentItem?.duration.formattedString ?? "0:00"
    }
}
