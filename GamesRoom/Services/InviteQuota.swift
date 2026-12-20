//
//  InviteQuota.swift
//  GamesRoom
//
//  NYE vitality — how many invite codes the caller has left.
//
//  Lives in its own file so the big store/service files (all over the
//  token ratchet) do not grow for one RPC. `invite_quota_left` is a
//  security-definer function: the member cannot read their own
//  join_codes rows under RLS, so the count comes from the server.
//

import Foundation

extension RoomService {
    /// Codes the caller has left this season. `nil` = unknown (no
    /// network, or not a member) — the UI never guesses.
    func inviteQuotaLeft(roomId: UUID) async -> Int? {
        // The screenshot sweep runs on the in-memory store with no
        // backend; answer from the room so the sheet never waits.
        if CommandLine.arguments.contains("-screenshots-bypass-auth") {
            return rooms.first { $0.id == roomId }?.memberInviteQuota
        }
        struct Row: Decodable { let value: Int? }
        return await withTaskGroup(of: Int?.self) { group in
            group.addTask {
                do {
                    let rows: [Row] = try await SupabaseClientProvider.shared
                        .rpc("invite_quota_left", params: ["p_room_id": roomId.uuidString])
                        .execute()
                        .value
                    return rows.first?.value
                } catch { return nil }
            }
            // Four seconds, then unknown: the sheet must never hang on
            // a network that is not there.
            group.addTask {
                try? await Task.sleep(nanoseconds: 4_000_000_000)
                return Int?.none
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }
}
