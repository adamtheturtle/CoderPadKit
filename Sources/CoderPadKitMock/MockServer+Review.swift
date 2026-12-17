import CoderPadKit
import Foundation

extension MockResponses {
    nonisolated static func reviewRoute(method: String, path: String, query: [String: String],
                                        body: Data?) -> (Int, Data)? {
        let parts = path.split(separator: "/")
        if parts.count == 4, parts[1] == "pads" {
            if method == "GET", parts[3] == "artifacts" {
                if parts[2] == "pending" { return (202, Data()) }
                return (200, jsonString(["pad": String(parts[2]), "version": 1,
                                         "generated_at": "2026-01-01T00:00:00Z",
                                         "artifacts": [["name": "session.json", "kind": "session"]]]))
            }
            if method == "POST", parts[3] == "add_question", let body,
               (try? JSONDecoder().decode(ExternalQuestion.self, from: body)) != nil {
                return (204, Data())
            }
        }
        guard method == "GET" else { return nil }
        if parts.count == 4, parts[1] == "pad_environments", parts[3] == "file", let id = query["file_id"] {
            if id == "pending" { return (202, Data()) }
            if id == "archived" { return (410, Data()) }
            return (200, Data("Demo file: \(id)".utf8))
        }
        return reviewListing(path)
    }

    nonisolated private static func reviewListing(_ path: String) -> (Int, Data)? {
        switch path {
        case "/api/content_items":
            return (200, jsonString(["items": [], "total": 0]))
        case "/api/content_items/vocabulary":
            return (200, jsonString(["tags": [], "languages": ["python"], "project_templates": [],
                                     "difficulties": [], "links": [:]]))
        case "/api/organization/pad_feedbacks":
            return (200, jsonString(["pad_feedbacks": [], "total": 0]))
        default: return nil
        }
    }
}
