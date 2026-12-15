import Mentor360Core
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

extension PartnerStatus {
    var tvColor: Color {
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

extension UpdateSentiment {
    var tvColor: Color {
        switch self {
        case .positive: .green
        case .neutral: .blue
        case .blocked: .red
        case .unspecified: .secondary
        }
    }
}

extension FollowUpUrgency {
    var tvColor: Color {
        switch self {
        case .overdue: .red
        case .upcomingSoon: .orange
        case .scheduledLater: .blue
        case .none: .secondary
        }
    }
}

extension TagColorToken {
    var tvColor: Color {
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

enum TVImageHelper {
    static func image(from data: Data?) -> Image? {
        #if canImport(UIKit)
        guard let data, let uiImage = UIImage(data: data) else { return nil }
        return Image(uiImage: uiImage)
        #else
        return nil
        #endif
    }
}

struct TVStatusBadge: View {
    let text: String
    var systemImage: String? = nil
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption.weight(.bold))
            }
            Text(text)
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .foregroundStyle(color)
        .background(color.opacity(0.20), in: Capsule())
    }
}
