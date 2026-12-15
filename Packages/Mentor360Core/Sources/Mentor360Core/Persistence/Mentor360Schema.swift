import Foundation
import SwiftData

/// Initial versioned schema for Mentor 360 (v1 — Partner Conversations).
///
/// Establishing a `VersionedSchema` and `SchemaMigrationPlan` from v1 ensures
/// future Mentor 360 modules (Pipeline/Deals, KPIs, Tasks, Mentors/Cohorts) can
/// evolve the local and CloudKit-backed store safely.
public enum Mentor360SchemaV1: VersionedSchema {
    public static let versionIdentifier = Schema.Version(1, 0, 0)

    public static var models: [any PersistentModel.Type] {
        [
            Partner.self,
            Contact.self,
            PartnerUpdate.self,
            UpdateAttachment.self,
            PartnerTag.self
        ]
    }
}

public enum Mentor360MigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] {
        [Mentor360SchemaV1.self]
    }

    public static var stages: [MigrationStage] {
        []
    }
}
