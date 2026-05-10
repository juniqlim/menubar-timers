import Foundation

public enum TimeFormatter {
    public static func formatElapsed(seconds: TimeInterval) -> String {
        let totalSeconds = max(0, Int(seconds.rounded(.down)))
        let hours = totalSeconds / 3_600
        let minutes = (totalSeconds % 3_600) / 60
        let seconds = totalSeconds % 60

        if hours > 0 {
            return "\(pad(hours)):\(pad(minutes)):\(pad(seconds))"
        }

        return "\(pad(minutes)):\(pad(seconds))"
    }

    public static func formatRemaining(seconds: TimeInterval) -> String {
        let totalSeconds = max(0, Int(seconds.rounded(.up)))
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return "\(pad(minutes)):\(pad(seconds))"
    }

    private static func pad(_ value: Int) -> String {
        String(format: "%02d", value)
    }
}
