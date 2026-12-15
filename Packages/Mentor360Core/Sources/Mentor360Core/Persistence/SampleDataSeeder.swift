import Foundation
import SwiftData

/// Populates realistic Mentor 360 sample partners, contacts, updates, and tags
/// for Xcode Previews, development, and verifying the tvOS Executive Overview.
@MainActor
public enum SampleDataSeeder {
    public static func seedIfEmpty(in context: ModelContext) throws {
        let existing = try context.fetch(FetchDescriptor<Partner>())
        guard existing.isEmpty else { return }
        try seedSamplePartners(in: context)
    }

    public static func seedSamplePartners(in context: ModelContext, referenceDate: Date = Date()) throws {
        let service = PartnerService(context: context)
        let calendar = Calendar.current

        let ukTag = try service.findOrCreateTag(name: "UK Market", colorToken: .blue)
        let enterpriseTag = try service.findOrCreateTag(name: "Enterprise", colorToken: .purple)
        let cohortTag = try service.findOrCreateTag(name: "Q1 Cohort", colorToken: .teal)
        let strategicTag = try service.findOrCreateTag(name: "Strategic", colorToken: .orange)

        // 1. Active Corporate Partner
        let northstar = try service.createPartner(
            PartnerDraft(
                name: "Northstar Leadership Group",
                status: .active,
                partnerType: .corporateEnterprise,
                priority: .high,
                websiteURLString: "northstarleadership.example.com",
                location: "London, UK",
                overviewNotes: "Enterprise leadership development partner referring senior managers into Mentor 360 executive cohorts."
            ),
            tags: [ukTag, enterpriseTag, strategicTag]
        )

        let claire = try service.addContact(
            ContactDraft(
                fullName: "Claire Bennett",
                roleTitle: "VP of People & Capability",
                email: "claire.bennett@northstar.example.com",
                phone: "+44 20 7946 0182",
                linkedInURLString: "linkedin.com/in/claire-bennett-example",
                isPrimary: true,
                notes: "Prefers brief Tuesday morning calls."
            ),
            to: northstar
        )

        let marcus = try service.addContact(
            ContactDraft(
                fullName: "Marcus Patel",
                roleTitle: "L&D Programme Manager",
                email: "marcus.patel@northstar.example.com",
                phone: "+44 20 7946 0199",
                isPrimary: false
            ),
            to: northstar
        )

        try service.addUpdate(
            PartnerUpdateDraft(
                occurredAt: calendar.date(byAdding: .day, value: -1, to: referenceDate) ?? referenceDate,
                interactionType: .meeting,
                title: "Q1 Executive Cohort Kickoff Review",
                notes: "Reviewed onboarding feedback from the first 12 leaders. Strong engagement scores; Claire wants to expand to 25 seats for Q2.",
                sentiment: .positive,
                nextStep: "Send Q2 expansion proposal and revised seat pricing",
                followUpDate: calendar.date(byAdding: .day, value: 3, to: referenceDate)
            ),
            to: northstar,
            participants: [claire, marcus]
        )

        // 2. Negotiating Academic Partner (Overdue follow-up for testing urgency badges)
        let cambridgeExec = try service.createPartner(
            PartnerDraft(
                name: "Thames Valley Business School",
                status: .negotiating,
                partnerType: .academicEducation,
                priority: .high,
                websiteURLString: "tvbs.example.edu",
                location: "Oxford, UK",
                overviewNotes: "Exploring an alumni mentoring track powered by Mentor 360."
            ),
            tags: [ukTag, cohortTag]
        )

        let hannah = try service.addContact(
            ContactDraft(
                fullName: "Dr. Hannah Okafor",
                roleTitle: "Director of Executive Education",
                email: "h.okafor@tvbs.example.edu",
                phone: "+44 1865 550 214",
                isPrimary: true
            ),
            to: cambridgeExec
        )

        try service.addUpdate(
            PartnerUpdateDraft(
                occurredAt: calendar.date(byAdding: .day, value: -5, to: referenceDate) ?? referenceDate,
                interactionType: .call,
                title: "Draft MoU & Revenue Share Terms",
                notes: "Walked through legal comments on data governance and revenue split. Procurement requested a 1-page security summary.",
                sentiment: .neutral,
                nextStep: "Deliver security one-pager and confirm legal sign-off date",
                followUpDate: calendar.date(byAdding: .day, value: -1, to: referenceDate)
            ),
            to: cambridgeExec,
            participants: [hannah]
        )

        // 3. In Conversation Referral Partner
        let apexFounders = try service.createPartner(
            PartnerDraft(
                name: "Apex Founders Collective",
                status: .inConversation,
                partnerType: .communityAssociation,
                priority: .medium,
                websiteURLString: "apexfounders.example.org",
                location: "Manchester, UK",
                overviewNotes: "Community of 400+ scale-up founders looking for structured peer and executive mentoring."
            ),
            tags: [ukTag, cohortTag]
        )

        let daniel = try service.addContact(
            ContactDraft(
                fullName: "Daniel Brooks",
                roleTitle: "Community Director",
                email: "daniel@apexfounders.example.org",
                isPrimary: true
            ),
            to: apexFounders
        )

        try service.addUpdate(
            PartnerUpdateDraft(
                occurredAt: calendar.date(byAdding: .day, value: -2, to: referenceDate) ?? referenceDate,
                interactionType: .email,
                title: "Shared Founder Workshop Outline",
                notes: "Sent over the 60-minute mentoring readiness session outline for their member summit.",
                sentiment: .positive,
                nextStep: "Confirm summit slot and co-marketing copy",
                followUpDate: calendar.date(byAdding: .day, value: 5, to: referenceDate)
            ),
            to: apexFounders,
            participants: [daniel]
        )

        // 4. Technology Partner Lead
        let pulseHR = try service.createPartner(
            PartnerDraft(
                name: "PulseHR Platform",
                status: .lead,
                partnerType: .technologyPlatform,
                priority: .medium,
                websiteURLString: "pulsehr.example.io",
                location: "Remote / Europe",
                overviewNotes: "HRIS & performance management SaaS exploring mentoring ecosystem integrations."
            ),
            tags: [strategicTag]
        )

        let sofia = try service.addContact(
            ContactDraft(
                fullName: "Sofia Lindqvist",
                roleTitle: "Head of Partnerships",
                email: "sofia@pulsehr.example.io",
                isPrimary: true
            ),
            to: pulseHR
        )

        try service.addUpdate(
            PartnerUpdateDraft(
                occurredAt: calendar.date(byAdding: .day, value: -3, to: referenceDate) ?? referenceDate,
                interactionType: .message,
                title: "Intro via LinkedIn",
                notes: "Warm introduction through mutual advisor. Sofia is interested in an initial 20-minute discovery call.",
                sentiment: .positive,
                nextStep: "Propose two intro call slots next week",
                followUpDate: calendar.date(byAdding: .day, value: 2, to: referenceDate)
            ),
            to: pulseHR,
            participants: [sofia]
        )

        // 5. Active Delivery / Coaching Partner
        let strideCoaching = try service.createPartner(
            PartnerDraft(
                name: "Stride Executive Coaching",
                status: .active,
                partnerType: .deliveryCoaching,
                priority: .medium,
                location: "Edinburgh, UK",
                overviewNotes: "Accredited mentor and coach network supplying specialist industry mentors."
            ),
            tags: [ukTag]
        )

        let ewan = try service.addContact(
            ContactDraft(
                fullName: "Ewan MacLeod",
                roleTitle: "Managing Partner",
                email: "ewan@stridecoaching.example.co.uk",
                phone: "+44 131 555 0144",
                isPrimary: true
            ),
            to: strideCoaching
        )

        try service.addUpdate(
            PartnerUpdateDraft(
                occurredAt: calendar.date(byAdding: .day, value: -9, to: referenceDate) ?? referenceDate,
                interactionType: .call,
                title: "Mentor Capacity Check-In",
                notes: "Confirmed 8 additional accredited mentors available for fintech and healthcare tracks.",
                sentiment: .positive
            ),
            to: strideCoaching,
            participants: [ewan]
        )
    }
}
