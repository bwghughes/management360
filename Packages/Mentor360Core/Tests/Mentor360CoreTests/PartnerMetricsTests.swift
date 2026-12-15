import Foundation
import SwiftData
import Testing
@testable import Mentor360Core

@Suite("PartnerMetricsCalculator Tests")
@MainActor
struct PartnerMetricsTests {
    @Test("Calculates active partners, pipeline, follow-ups, recent updates, and excludes archived partners")
    func dashboardMetricsCalculation() throws {
        let container = try ModelContainerFactory.makeInMemoryContainer()
        let context = container.mainContext
        let referenceDate = Date()

        try SampleDataSeeder.seedSamplePartners(in: context, referenceDate: referenceDate)

        // Add an archived partner that should be excluded from all metrics
        let service = PartnerService(context: context)
        let archived = try service.createPartner(
            PartnerDraft(name: "Archived Legacy Co", status: .active)
        )
        try service.setArchived(archived, isArchived: true)

        let partners = try context.fetch(FetchDescriptor<Partner>())
        let updates = try context.fetch(FetchDescriptor<PartnerUpdate>())

        let metrics = PartnerMetricsCalculator.calculate(
            partners: partners,
            updates: updates,
            referenceDate: referenceDate
        )

        #expect(metrics.totalPartners == 5)
        #expect(metrics.activePartners == 2)
        #expect(metrics.activePipelinePartners == 3)
        #expect(metrics.overdueFollowUps == 1)
        #expect(metrics.upcomingFollowUpsNext7Days == 3)
        #expect(metrics.totalFollowUpsDue == 4)
        #expect(metrics.updatesLoggedLast7Days == 4)
        #expect(metrics.totalContacts == 6)
    }
}
