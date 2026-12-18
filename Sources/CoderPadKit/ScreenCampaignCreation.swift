import Foundation

/// An ordered campaign question or randomly selected question set.
public nonisolated enum ScreenCampaignQuestion: Codable, Hashable, Sendable {
    case question(UUID)
    case questionWithFollowUp(UUID, followUp: UUID)
    case randomQuestionSet(ScreenRandomQuestionConfiguration)

    enum CodingKeys: String, CodingKey {
        case type, configuration, blocks
        case questionID = "question_id"
    }

    private struct FollowUp: Codable {
        enum Kind: String, Codable { case question = "QUESTION" }
        let type: Kind
        let questionID: UUID

        enum CodingKeys: String, CodingKey {
            case type
            case questionID = "question_id"
        }
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(String.self, forKey: .type) {
        case "QUESTION":
            let id = try container.decode(UUID.self, forKey: .questionID)
            let blocks = try container.decodeIfPresent([FollowUp].self, forKey: .blocks) ?? []
            guard blocks.count <= 1 else {
                throw DecodingError.dataCorruptedError(forKey: .blocks, in: container,
                                                       debugDescription: "Only one follow-up is supported.")
            }
            if let block = blocks.first {
                self = .questionWithFollowUp(id, followUp: block.questionID)
            } else {
                self = .question(id)
            }
        case "RANDOM_QUESTION_SET":
            self = try .randomQuestionSet(container.decode(ScreenRandomQuestionConfiguration.self,
                                                           forKey: .configuration))
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container,
                                                   debugDescription: "Unknown campaign question type.")
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .question(id):
            try container.encode("QUESTION", forKey: .type)
            try container.encode(id, forKey: .questionID)
        case let .questionWithFollowUp(id, followUp):
            try container.encode("QUESTION", forKey: .type)
            try container.encode(id, forKey: .questionID)
            try container.encode([FollowUp(type: .question, questionID: followUp)], forKey: .blocks)
        case let .randomQuestionSet(configuration):
            guard configuration.domain == nil || configuration.domainID == nil else {
                throw CoderPadError.decode("Domain name and ID are mutually exclusive.")
            }
            guard configuration.includedQuestionIDs == nil || configuration.excludedQuestionIDs == nil else {
                throw CoderPadError.decode("Included and excluded question IDs are mutually exclusive.")
            }
            try container.encode("RANDOM_QUESTION_SET", forKey: .type)
            try container.encode(configuration, forKey: .configuration)
        }
    }
}

/// A campaign create request. Team defaults apply to omitted settings.
public nonisolated struct ScreenCampaignCreation: Encodable, Hashable, Sendable {
    public enum Product: String, Codable, Hashable, Sendable {
        case screen = "SCREEN"
        case qualify = "QUALIFY"
    }

    public let product: Product?
    public let automation: CampaignAutomation?
    public let communication: [String: JSONValue]?
    public let name: String
    public let questions: [ScreenCampaignQuestion]
    public let settings: ScreenCampaignSettings?
    public let teamID: UUID?

    public init(name: String, questions: [ScreenCampaignQuestion],
                settings: ScreenCampaignSettings? = nil, teamID: UUID? = nil,
                product: Product? = nil, automation: CampaignAutomation? = nil,
                communication: [String: JSONValue]? = nil) {
        self.product = product
        self.automation = automation
        self.communication = communication
        self.name = name
        self.questions = questions
        self.settings = settings
        self.teamID = teamID
    }

    enum CodingKeys: String, CodingKey {
        case name, questions, settings, product, automation, communication
        case teamID = "team_id"
    }
}

/// The integer identity returned with HTTP 201 after creation.
public nonisolated struct ScreenCreatedCampaign: Decodable, Hashable, Sendable {
    public let id: Int
}

public nonisolated extension ScreenClient {
    /// Creates a campaign with one request. Creation is never automatically retried.
    func createCampaign(_ campaign: ScreenCampaignCreation) async throws -> ScreenCreatedCampaign {
        guard (3 ... 64).contains(campaign.name.count), !campaign.questions.isEmpty else {
            throw CoderPadError.decode("Campaigns require a name of 3 to 64 characters and at least one question.")
        }
        return try await send(ScreenCreatedCampaign.self, method: "POST", path: "/campaigns", body: campaign)
    }
}
