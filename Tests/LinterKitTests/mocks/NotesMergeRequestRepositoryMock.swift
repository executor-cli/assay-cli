import Foundation
import GitProviderModel
import GitProviderNetwork

final class NotesMergeRequestRepositoryMock: NotesMergeRequestRepository, @unchecked Sendable {
    var existing: [MergeRequestNote] = []
    private(set) var created: [String] = []
    private(set) var deleted: [Int] = []
    private(set) var listQuery: QueryParametersNotesMergeRequest?

    static func note(id: Int, body: String) -> MergeRequestNote {
        MergeRequestNote(
            id: id, body: body,
            author: Author(
                id: 1,
                name: "bot",
                username: "bot",
                state: "active",
                avatarURL: "",
                webURL: "",
                locked: nil
            ),
            createdAt: "", updatedAt: "", system: false, noteableID: 1, noteableType: "MergeRequest",
            projectID: 1, resolvable: false, confidential: false, welcomeInternal: false, imported: false,
            importedFrom: "", noteableIid: 1
        )
    }

    func create(
        mergeRequestIID: Int,
        requestBody: NotesMergeRequestRequest?
    ) async throws -> MergeRequestNote {
        created.append(requestBody?.body ?? "")
        return Self.note(id: 99, body: requestBody?.body ?? "")
    }

    func update(
        mergeRequestIID: Int,
        objectID: Int,
        requestBody: NotesMergeRequestRequest?
    ) async throws -> MergeRequestNote {
        Self.note(id: objectID, body: requestBody?.body ?? "")
    }

    func delete(mergeRequestIID: Int, objectID: Int) async throws {
        deleted.append(objectID)
    }

    func list(
        mergeRequestIID: Int,
        queryParameters: QueryParametersNotesMergeRequest?
    ) async throws -> Pagination<MergeRequestNote> {
        listQuery = queryParameters
        return Pagination(
            data: existing, xTotal: nil, xTotalPages: nil, xPrevPage: nil,
            xPerPage: nil, xPage: nil, xNextPage: nil
        )
    }

    func get(mergeRequestIID: Int, objectID: Int) async throws -> MergeRequestNote {
        Self.note(id: objectID, body: "")
    }
}
