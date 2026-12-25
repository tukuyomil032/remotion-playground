import AVFoundation
import SwiftUI

/// The scene's time in seconds. `slow` = 2 plays at half speed; the edit speeds
/// the film up again, so late frames do not show.
@Observable
final class StageClock {
    let slow: Double
    private(set) var startDate: Date?
    /// Plays the scene fast once before filming, so nothing is drawn for the first time on film.
    private var rehearsal: (start: Date, speed: Double)?
    private(set) var startHostTime = CMTime.zero

    init(slow: Double) { self.slow = slow }

    func rehearse(speed: Double) { rehearsal = (Date(), speed) }

    /// Back to the first picture, waiting for `start`.
    func hold() { rehearsal = nil }

    func start() {
        rehearsal = nil
        startHostTime = CMClockGetTime(CMClockGetHostTimeClock())
        startDate = Date()
    }

    func time(at date: Date) -> Double {
        if let rehearsal { return max(0, date.timeIntervalSince(rehearsal.start) * rehearsal.speed) }
        return filmTime(at: date)
    }

    private func filmTime(at date: Date) -> Double {
        startDate.map { max(0, date.timeIntervalSince($0) / slow) } ?? 0
    }
}

func mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

/// Ease in-out between `a` and `b`.
func ease(_ t: Double, _ a: Double, _ b: Double) -> Double {
    let x = min(max((t - a) / (b - a), 0), 1)
    return x * x * x * (x * (x * 6 - 15) + 10)
}

/// A SwiftUI-style spring from 0 to 1 that starts at `at`.
func spring(_ t: Double, at: Double, response: Double = 0.5, damping: Double = 0.8) -> Double {
    let x = t - at
    guard x > 0 else { return 0 }
    let w = 2 * .pi / response
    if damping >= 1 { return 1 - exp(-w * x) * (1 + w * x) }
    let d = w * (1 - damping * damping).squareRoot()
    return 1 - exp(-damping * w * x) * (cos(d * x) + damping * w / d * sin(d * x))
}
