//
//  TimeInterval+Extension.swift
//  AppModules
//
//  Created by Don divin on 5/6/26.
//



import Foundation

extension TimeInterval {
    /// Zero-padded `mm:ss` (`05:03`). Used by call timers and audio elapsed labels.
    /// Negative or non-finite values read as `00:00`.
  public  var formatElapsedTime: String {
        let total = Self.wholeSeconds(self)
        let minutes = total / 60
        let seconds = total % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    /// Media-length style: `m:ss` under an hour (`5:03`), `h:mm:ss` from an hour up
    /// (`1:05:03`). The single formatter for voice notes, video badges, recorders and
    /// players. Negative or non-finite values read as `0:00`.
    public var clockDuration: String {
        let total = Self.wholeSeconds(self)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%d:%02d", minutes, seconds)
    }

   public static var stubTimeInterval: TimeInterval {
        return TimeInterval()
    }

    /// Truncates to whole seconds; `Int(_:)` traps on NaN/infinity, so those read as 0.
    private static func wholeSeconds(_ value: TimeInterval) -> Int {
        guard value.isFinite, value > 0 else { return 0 }
        return Int(value)
    }
}
