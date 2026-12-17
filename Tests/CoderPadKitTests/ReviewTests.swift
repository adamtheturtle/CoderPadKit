import CoderPadKit
import CoderPadKitMock
import Foundation
import Testing

@Test func `interview review`() async throws {
    let client = CoderPadClient.mock()
    guard case .preparing = try await client.padArtifacts(padID: "pending"),
          case let .ready(index) = try await client.padArtifacts(padID: "demo"),
          case .preparing = try await client.environmentFile(id: 1, fileID: "pending"),
          case let .ready(text) = try await client.environmentFile(id: 1, fileID: "a&b+c")
    else { Issue.record("Unexpected preparation state"); return }
    #expect(index.artifacts.first?.kind == "session")
    #expect(text == "Demo file: a&b+c")
    await #expect(throws: CoderPadError.self) { try await client.environmentFile(id: 1, fileID: "archived") }
    let page = try JSONDecoder().decode(ContentPage.self, from: Data(
        #"{"items":[],"total":0,"next_page":"?cursor=a%2Bb"}"#.utf8
    ))
    #expect(page.nextCursor == "a+b")
    let question = ExternalQuestion(id: "sample", language: "python")
    try await client.addExternalQuestion(padID: "demo", question: question)
    #expect(try await client.contentItems(cursor: "cursor").items.isEmpty)
    #expect(try await client.contentVocabulary().languages.contains("python"))
    #expect(try await client.organizationFeedback().total == 0)
    let rejected = CoderPadClient.mock(unauthorized: true)
    await #expect(throws: CoderPadError.self) { try await rejected.organizationFeedback() }
}

@Test func `screen review`() async throws {
    let client = ScreenClient.mock(key: UUID().uuidString)
    #expect(try await client.campaignInsights(id: 1).scores != nil)
    #expect(try await !client.campaignAutomation(id: 1).enabled)
    let config = CampaignAutomation(enabled: true, rules: [["enabled": .bool(true)]])
    _ = try await client.setCampaignAutomation(id: 1, automation: config)
    #expect(try await client.campaignAutomation(id: 1).rules == config.rules)
    #expect(try await !client.campaignAutomation(id: 2).enabled)
    let playback = try await client.playbackEvents(testID: 1, questionID: UUID(), verbose: true)
    #expect(playback.events.first?.relativeTimeMs == 500)
    let rejected = ScreenClient.mock(unauthorized: true)
    await #expect(throws: CoderPadError.self) { try await rejected.campaignAutomation(id: 1) }
}
