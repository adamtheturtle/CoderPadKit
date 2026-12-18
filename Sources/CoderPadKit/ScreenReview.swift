import Foundation

public nonisolated struct CampaignInsights: Codable, Sendable {
    enum CodingKeys: String, CodingKey {
        case id
        case invitations
        case candidates
        case scores
        case candidateFeedbackRatings = "candidate_feedback_ratings"
        case timeSpentSeconds = "time_spent_seconds"
    }

    public let id: Int?
    public let invitations: JSONValue?
    public let candidates: JSONValue?
    public let scores: JSONValue?
    public let candidateFeedbackRatings: JSONValue?
    public let timeSpentSeconds: JSONValue?
}

public nonisolated struct CampaignAutomation: Codable, Hashable, Sendable {
    public var enabled: Bool
    public var rules: [[String: JSONValue]]?

    public init(enabled: Bool, rules: [[String: JSONValue]]? = nil) {
        self.enabled = enabled
        self.rules = rules
    }
}

public nonisolated struct QuestionPlayback: Codable, Sendable {
    public struct Event: Codable, Sendable {
        enum CodingKeys: String, CodingKey {
            case type
            case relativeTimeMs = "relative_time_ms"
            case data
        }

        public let type: String
        public let relativeTimeMs: Int?
        public let data: JSONValue?
    }

    public let events: [Event]
}

public nonisolated extension ScreenClient {
    func campaignInsights(id: Int) async throws -> CampaignInsights {
        try await get(CampaignInsights.self, path: "/campaigns/\(id)/insights")
    }

    func campaignAutomation(id: Int) async throws -> CampaignAutomation {
        try await get(CampaignAutomation.self, path: "/campaigns/\(id)/automation")
    }

    /// Replaces the entire configuration. Disabling removes all rules.
    func setCampaignAutomation(id: Int, automation: CampaignAutomation) async throws -> CampaignAutomation {
        var request = try authorizedRequest(path: "/campaigns/\(id)/automation", method: "PUT")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(automation)
        return try await decode(CampaignAutomation.self, from: data(for: request).0)
    }

    func playbackEvents(testID: Int, questionID: UUID, verbose: Bool = false) async throws -> QuestionPlayback {
        let path = "/tests/\(testID)/questions/\(questionID.uuidString.lowercased())/playback-events"
        return try await get(QuestionPlayback.self, path: path,
                             query: [URLQueryItem(name: "include_verbose_events", value: String(verbose))])
    }
}
