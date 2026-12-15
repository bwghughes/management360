import Mentor360Core
import SwiftUI

public extension PartnerStatus {
    var tintColor: Color {
        switch self {
        case .lead: .indigo
        case .inConversation: .blue
        case .negotiating: .orange
        case .active: .green
        case .paused: .yellow
        case .closed: .secondary
        }
    }
}

public extension PartnerPriority {
    var tintColor: Color {
        switch self {
        case .high: .red
        case .medium: .orange
        case .low: .secondary
        }
    }
}

public extension UpdateSentiment {
    var tintColor: Color {
        switch self {
        case .positive: .green
        case .neutral: .blue
        case .blocked: .red
        case .unspecified: .secondary
        }
    }
}

public extension TagColorToken {
    var color: Color {
        switch self {
        case .blue: .blue
        case .teal: .teal
        case .green: .green
        case .orange: .orange
        case .red: .red
        case .purple: .purple
        case .pink: .pink
        case .indigo: .indigo
        case .slate: .gray
        }
    }
}

public extension FollowUpUrgency {
    var tintColor: Color {
        switch self {
        case .overdue: .red
        case .upcomingSoon: .orange
        case .scheduledLater: .blue
        case .none: .secondary
        }
    }
}

struct BadgePill: View {
    let text: String
    var systemImage: String? = nil
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.semibold))
            }
            Text(text)
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .foregroundStyle(color)
        .background(color.opacity(0.14), in: Capsule())
    }
}

struct TagChip: View {
    let tag: PartnerTag
    var isSelected: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(tag.colorToken.color)
                .frame(width: 7, height: 7)
            Text(tag.name)
                .font(.caption.weight(.medium))
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .foregroundStyle(isSelected ? Color.white : Color.primary)
        .background(
            isSelected ? tag.colorToken.color : tag.colorToken.color.opacity(0.14),
            in: Capsule()
        )
    }
}

/// Simple wrapping horizontal layout for tag chips and participant pills.
struct WrappingChipLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxRowWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > 0 && currentX + size.width > maxWidth {
                currentX = 0
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            rowHeight = max(rowHeight, size.height)
            currentX += size.width + spacing
            maxRowWidth = max(maxRowWidth, currentX - spacing)
        }

        return CGSize(width: min(maxWidth, maxRowWidth), height: currentY + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var currentX = bounds.minX
        var currentY = bounds.minY
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX > bounds.minX && currentX + size.width > bounds.maxX {
                currentX = bounds.minX
                currentY += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: currentX, y: currentY),
                proposal: ProposedViewSize(size)
            )
            rowHeight = max(rowHeight, size.height)
            currentX += size.width + spacing
        }
    }
}

extension View {
    /// Uses `.borderlessButton` menu styling on macOS while preserving default iOS menu presentation.
    @ViewBuilder
    func crossPlatformBorderlessMenuStyle() -> some View {
        #if os(macOS)
        self.menuStyle(.borderlessButton)
        #else
        self
        #endif
    }
}

