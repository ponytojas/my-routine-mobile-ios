import Foundation

// MARK: - Routines Repository (PocketBase)
struct RoutinesRepository {
    let client: PocketBaseClient

    func listRoutines(token: String) async throws -> [Routine] {
        let resp: PocketBaseClient.ListResponse<Routine> = try await client.listRecords(collection: "routines", query: [
            "perPage": "200",
            "sort": "name"
        ], token: token)
        return resp.items
    }

    func fetchRoutineBundle(routineId: String, token: String) async throws -> RoutineBundle {
        // 1) Days for routine
        let daysResp: PocketBaseClient.ListResponse<RoutineDay> = try await client.listRecords(collection: "routine_days", query: [
            "perPage": "200",
            "filter": "routine = '" + routineId + "'",
            "sort": "dayIndex"
        ], token: token)
        let days = daysResp.items

        // 2) Items for days
        let dayIds = days.map { $0.id }
        var items: [RoutineItem] = []
        if !dayIds.isEmpty {
            let filterParts = dayIds.map { "routine_day~'\($0)'" }
            let filter = "(\(filterParts.joined(separator: " || ")))"
            
            let list: PocketBaseClient.ListResponse<RoutineItem> = try await client.listRecords(
                collection: "routine_items",
                query: [
                    "perPage": "500",
                    "filter": filter,
                    "sort": "routine_day.dayIndex, order",
                    "expand": "routine_day, equipment"
                ],
                token: token
            )
            items = list.items
        }

        // 3) Equipment for items
        let equipmentById: [String: Equipment] = items.compactMap { $0.expand?.equipment }.reduce(into: [:]) { $0[$1.id] = $1 }

        // 4) Routine self
        // We already know id and will need name; fetch via list filter (PB has /records/{id}, but we keep minimal)
        let routineResp: PocketBaseClient.ListResponse<Routine> = try await client.listRecords(collection: "routines", query: [
            "perPage": "1",
            "filter": "id = '" + routineId + "'"
        ], token: token)
        guard let routine = routineResp.items.first else { throw PocketBaseClient.PBError.decoding }

        return RoutineBundle(routine: routine, days: days, items: items, equipmentById: equipmentById)
    }

    func setSelectedRoutine(userId: String, routineId: String?, token: String) async throws -> PocketBaseClient.PBUser {
        try await client.updateUserSelectedRoutine(userId: userId, routineId: routineId, token: token)
    }
}
