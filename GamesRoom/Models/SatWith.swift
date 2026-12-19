//
//  SatWith.swift
//  GamesRoom
//
//  NYE redesign — the "who you've sat with" grid, as a pure type.
//
//  Inputs are the season grid (nights x members, from get_season_grid)
//  and the viewer. Output is one row per member: for each season night,
//  whether the viewer and that member were BOTH there, plus their
//  season points and the gap to the viewer's. Foundation only, so the
//  runner can pin it.
//

import Foundation

struct SatWithMember: Identifiable, Equatable {
    let id: UUID
    let name: String
    let together: [Bool]
    let points: Int
    let aheadBy: Int
    let neverSat: Bool
}

enum SatWith {
    /// One row per member other than the viewer, ordered by points.
    /// `nightCount` is the number of season nights; when the grid
    /// carries fewer nights than that, the trailing cells are false
    /// (so a not-yet-played night shows as hollow, never as shared).
    static func rows(grid: SeasonGrid, viewerId: UUID, nightCount: Int? = nil) -> [SatWithMember] {
        let viewerPoints = grid.members.first(where: { $0.id == viewerId })?.total ?? 0
        let nights = grid.nights
        return grid.members
            .filter { $0.id != viewerId }
            .map { m in
                let together = nights.map { n in
                    grid.points(night: n.id, member: viewerId) != nil
                        && grid.points(night: n.id, member: m.id) != nil
                }
                return SatWithMember(
                    id: m.id,
                    name: m.name,
                    together: together,
                    points: Int(m.total),
                    aheadBy: Int(m.total - viewerPoints),
                    neverSat: !together.contains(true)
                )
            }
            .sorted { ($0.points, $1.name) > ($1.points, $0.name) }
    }
}
