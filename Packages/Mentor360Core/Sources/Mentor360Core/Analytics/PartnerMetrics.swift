import Foundation

/// Aggregated business metrics computed from live SwiftData partner records.
///
/// Used by the tvOS Executive Overview in v1 and designed to expand cleanly as
/// Mentor 360 adds Pipeline, Revenue KPIs, and Mentor Cohort modules.
public struct PartnerDashboardMetrics: Sendable, Equatable {
    public struct StageCount: Sendable, Equatable, Identifiable {
        public let status: PartnerStatus
        public let count: Int

        public var id: String { status.rawValue }

        public init(status: PartnerStatus, count: Int) {
            self.status = status
            self.count = count
        }
    }

    public let totalPartners: Int
    public let activePartners: Int
    public let activePipelinePartners: Int
    public let overdueFollowUps: Int
    public let upcomingFollowUpsNext7Days: Int
    public let updatesLoggedLast7Days: Int
    public let totalContacts: Int
    public let stageBreakdown: [StageCount]

    public var totalFollowUpsDue: Int {
        overdueFollowUps + upcomingFollowUpsNext7Days
    }

    public init(
        totalPartners: Int,
        activePartners: Int,
        activePipelinePartners: Int,
        overdueFollowUps: Int,
        upcomingFollowUpsNext7Days: Int,
        updatesLoggedLast7Days: Int,
        totalContacts: Int,
        stageBreakdown: [StageCount]
    ) {
        self.totalPartners = totalPartners
        self.activePartners = activePartners
        self.activePipelinePartners = activePipelinePartners
        self.overdueFollowUps = overdueFollowUps
        self.upcomingFollowUpsNext7Days = upcomingFollowUpsNext7Days
        self.updatesLoggedLast7Days = updatesLoggedLast7Days
        self.totalContacts = totalContacts
        self.stageBreakdown = stageBreakdown
    }
}

public enum PartnerMetricsCalculator {
    /// Computes executive overview metrics across non-archived partners and updates.
    public static func calculate(
        partners: [Partner],
        updates: [PartnerUpdate],
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> PartnerDashboardMetrics {
        let nonArchivedPartners = partners.filter { !$0.isArchived }
        let startOfToday = calendar.startOfDay(for: referenceDate)
        let sevenDaysAgo = calendar.date(byAdding: .day, value: -7, to: referenceDate) ?? referenceDate

        var countsByStatus: [PartnerStatus: Int] = [:]
        var overdueCount = 0
        var upcomingCount = 0
        var totalContacts = 0

        for partner in nonArchivedPartners {
            countsByStatus[partner.status, default: 0] += 1
            totalContacts += (partner.contacts ?? []).count

            switch partner.followUpUrgency(referenceDate: startOfToday, calendar: calendar) {
            case .overdue:
                overdueCount += 1
            case .upcomingSoon:
                upcomingCount += 1
            case .scheduledLater, .none:
                break
            }
        }

        let recentUpdatesCount = updates.filter { update in
            guard let partner = update.partner, !partner.isArchived else { return false }
            return update.occurredAt >= sevenDaysAgo
        }.count

        let orderedStages: [PartnerStatus] = [
            .active, .negotiating, .inConversation, .lead, .paused, .closed
        ]
        let breakdown = orderedStages.map { status in
            PartnerDashboardMetrics.StageCount(status: status, count: countsByStatus[status, default: 0])
        }

        let activeCount = countsByStatus[.active, default: 0]
        let pipelineCount = PartnerStatus.allCases
            .filter(\.isInPipeline)
            .reduce(0) { $0 + countsByStatus[$1, default: 0] }

        return PartnerDashboardMetrics(
            totalPartners: nonArchivedPartners.count,
            activePartners: activeCount,
            activePipelinePartners: pipelineCount,
            overdueFollowUps: overdueCount,
            upcomingFollowUpsNext7Days: upcomingCount,
            updatesLoggedLast7Days: recentUpdatesCount,
            totalContacts: totalContacts,
            stageBreakdown: breakdown
        )
    }
}
