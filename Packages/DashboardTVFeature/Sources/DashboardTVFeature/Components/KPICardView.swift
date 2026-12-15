import Mentor360Core
import SwiftUI

struct TVKPICard: View {
    let title: String
    let value: String
    let subtitle: String
    let systemImage: String
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: systemImage)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(accentColor)
                    .frame(width: 46, height: 46)
                    .background(accentColor.opacity(0.18), in: Circle())
                Spacer()
            }

            Text(value)
                .font(.system(size: 54, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

struct TVStageBreakdownBar: View {
    let breakdown: [PartnerDashboardMetrics.StageCount]
    let totalPartners: Int

    private var nonZeroStages: [PartnerDashboardMetrics.StageCount] {
        breakdown.filter { $0.count > 0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Partner Stage Breakdown")
                    .font(.headline)
                Spacer()
                Text("\(totalPartners) Total Partners")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            GeometryReader { geometry in
                HStack(spacing: 4) {
                    if totalPartners == 0 {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.secondary.opacity(0.2))
                    } else {
                        ForEach(nonZeroStages) { item in
                            let proportion = CGFloat(item.count) / CGFloat(max(totalPartners, 1))
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(item.status.tvColor)
                                .frame(width: max(12, geometry.size.width * proportion - 4))
                        }
                    }
                }
            }
            .frame(height: 18)

            HStack(spacing: 24) {
                ForEach(breakdown) { item in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(item.status.tvColor)
                            .frame(width: 12, height: 12)
                        Text(item.status.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(item.count)")
                            .font(.caption.weight(.bold))
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(28)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
