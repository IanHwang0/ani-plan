import StreakCore
import SwiftUI

/// Sizes shared by the planner and its previews in the Appearance window, so a preview is the
/// planner drawn smaller, never a look-alike.
enum PlannerMetrics {
    static let width: CGFloat = 248
    static let padding: CGFloat = 14
    static let topPadding: CGFloat = 12
    static let spacing: CGFloat = 8
    /// The panel's corner radius on the opaque sheets (glass uses 18).
    static let cornerRadius: CGFloat = 20
    static let titleSize: CGFloat = 16
    static let itemSize: CGFloat = 13
    static let smallItemSize: CGFloat = 12
    static let checkSize: CGFloat = 16
    static let smallCheckSize: CGFloat = 13
    static let dayStampSize: CGFloat = 14
}

extension Hum {
    /// The streak flame: amber at the base, orange-red at the tip. The only place this colour is used.
    static let flame = LinearGradient(colors: [Color(nsColor: NSColor(hex: 0xEF5A24)), Color(nsColor: NSColor(hex: 0xFFB321))],
                                      startPoint: .top, endPoint: .bottom)
}

/// The done mark: a plain check on a pear disc. Not done is an empty ring.
struct CheckMark: View {
    var done: Bool
    var size: CGFloat

    var body: some View {
        ZStack {
            if done {
                Circle().fill(Hum.pear)
                Circle().strokeBorder(Hum.pearLip, lineWidth: 1)
                Image(systemName: "checkmark")
                    .font(.system(size: size * 0.5, weight: .bold))
                    .foregroundStyle(Color(nsColor: NSColor(hex: 0x12161C)))
                    .transition(.scale(scale: 0.4).combined(with: .opacity))
            } else {
                Circle().strokeBorder(Hum.ink3, lineWidth: 1.5)
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(done ? "Done" : "Not done")
    }
}

/// The streak in the planner's top corner: a flame and the day count, best and rest days under it.
/// The flame is lit while there is a streak and grey at zero; it gives a small hop when the count changes.
struct StreakBadge: View {
    var current: Int
    var best: Int
    var restDays: Int

    var body: some View {
        VStack(alignment: .trailing, spacing: 1) {
            HStack(spacing: 4) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(current > 0 ? AnyShapeStyle(Hum.flame) : AnyShapeStyle(Hum.ink3.opacity(0.55)))
                    .symbolEffect(.bounce, value: current)
                Text("\(current)")
                    .font(.system(size: 18, weight: .semibold).monospacedDigit())
                    .foregroundStyle(Hum.ink)
                    .contentTransition(.numericText())
                    .animation(Hum.spring, value: current)
            }
            HStack(spacing: 4) {
                Text("best \(best)")
                if restDays > 0 {
                    Image(systemName: "bed.double")
                    Text("\(restDays)")
                }
            }
            .font(.system(size: 10).monospacedDigit())
            .foregroundStyle(Hum.ink3)
            .help(restDays > 0
                  ? "Rest day saved: miss one day and your streak stays"
                  : "Finish 7 days to save a rest day")
        }
        .help("Days in a row with every item done")
    }
}

/// One day in the week strip: a check when done, a small dot when missed, a dashed ring with no
/// record, and an open ring for today until it's done.
struct DayStamp: View {
    var state: DayMark.State
    var size: CGFloat = PlannerMetrics.dayStampSize

    var body: some View {
        Group {
            switch state {
            case .done, .today(done: true):
                CheckMark(done: true, size: size)
            case .missed:
                Circle().fill(Hum.ink3.opacity(0.28)).frame(width: 6, height: 6)
            case .noRecord:
                Circle().strokeBorder(Hum.ink3.opacity(0.45), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                    .frame(width: size * 0.62, height: size * 0.62)
            case .today:
                Circle().strokeBorder(Hum.ink, lineWidth: 1.5)
            }
        }
        .frame(width: size, height: size)
    }
}

/// An item's check and text, as a row of the planner draws it.
struct ItemLine: View {
    var text: String
    var done: Bool
    var small = false
    /// Previews cut long items to one line so every thumbnail keeps its shape.
    var oneLine = false
    /// A routine: a small repeat mark after the text.
    var repeats = false
    /// A quiet line under the text, such as "since Dec 13".
    var note: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            CheckMark(done: done, size: small ? PlannerMetrics.smallCheckSize : PlannerMetrics.checkSize)
                .alignmentGuide(.firstTextBaseline) { d in d[VerticalAlignment.center] + (small ? 4 : 4.5) }
            VStack(alignment: .leading, spacing: 1) {
                Text(text)
                    .font(.system(size: small ? PlannerMetrics.smallItemSize : PlannerMetrics.itemSize))
                    .strikethrough(done, color: Hum.ink3)
                    .foregroundStyle(done ? Hum.ink3 : (small ? Hum.ink2 : Hum.ink))
                    .multilineTextAlignment(.leading)
                    .lineLimit(oneLine ? 1 : nil)
                    .fixedSize(horizontal: false, vertical: !oneLine)
                if let note {
                    Text(note)
                        .font(.system(size: 10))
                        .foregroundStyle(Hum.ink3)
                }
            }
            Spacer(minLength: 0)
            if repeats {
                Image(systemName: "repeat")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(Hum.ink3.opacity(0.8))
                    .accessibilityLabel("Repeats")
            }
        }
        .padding(.vertical, small ? 2 : 3)
    }
}
