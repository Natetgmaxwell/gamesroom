# Games Room

**Come for the games. Stay for the conversation.**

Games Room runs your regular games night with friends. It fills the seats, sends the reminders, runs the chips and keeps the score, so you sit down and play instead of chasing replies in the group chat.

[![Download on the App Store](https://gamesroom.nateterrence.net/app-store-badge.svg)](https://apps.apple.com/app/gamesroom/id6801997519) · [gamesroom.nateterrence.net](https://gamesroom.nateterrence.net)

## How a night runs

1. The host makes a room and sends a six-character code. Members can invite friends too, inside the quota the host sets.
2. The host books a night: date, time and place. The night page shows who is sitting in. You claim a seat, or say you cannot make it.
3. The night goes live. Everyone takes chips from the bank and plays anything. When you are done, you cash out: scan the stack with the camera, or type the count.
4. The night settles itself. The recap closes the night in the books, the host calls Tonight's Star, and the season keeps the score.

No feed. No followers. No ads. No analytics. Sign in with Apple.

## The design

Dark ink and brass: Fraunces for titles, Maple Mono for numerals, one brass button per screen. `design/mock.html` is the reference for every screen, and `design/REDESIGN.md` holds the rules behind it.

The rule that shapes the app: **one page, one night, one action.** The night ahead, the night in play and the night in the books each get their own page. Nothing from the last night sits above the next one.

## What is in here

| Path | What it holds |
|---|---|
| `GamesRoom/` | The iOS app (SwiftUI) |
| `GamesRoomWatch/`, `GamesRoomWidgets/` | The Watch app and home-screen widgets |
| `Supabase/` | The backend: Postgres migrations, SECURITY DEFINER RPCs, row-level security policies, scheduled jobs |
| `GamesRoomUITests/` | The screenshot sweep that pins 24 named app states on every release |
| `design/` | The design mock (`mock.html`) and the redesign notes |
| `scripts/` | `asc.py` (App Store Connect), Xcode project verification, SwiftUI parse check |
| `docs/STATE-MACHINES.md` | Every state machine in the app, named once, with its owner file and its test |
| `website/` | The marketing site |

## Architecture, in four rules

- **The server owns the rules.** Every read and write goes through SECURITY DEFINER RPCs behind row-level security. The client renders server truth; it does not hold a second copy of a rule.
- **Nights end themselves.** A night's close time is known the moment it is booked (start plus the room's window), so the night's phase is derived at read time. A daily hygiene job converges the stored stamps; correctness never waits on a scheduler.
- **One scoring loop: chips are a bank.** `points_balance` is the bank. Taking chips moves them into your hand. Cashing out puts the stack back and banks the profit into the season. A second scan books the difference. A hand nobody cashes out is forfeited at close. There is no other scoring path.
- **State machines are the contract.** Every "what state is this in" question has one named pure type, a SQL twin for the server, and a table test that pins it.

## Building it

You need Xcode 26+, [xcodegen](https://github.com/yonaskolb/XcodeGen), and your own [Supabase](https://supabase.com) project.

```sh
xcodegen generate
open GamesRoom.xcodeproj
```

`GamesRoom.xcodeproj` is generated from `project.yml`; do not edit it by hand. `GamesRoom/Config.xcconfig` carries the backend endpoint and keys and is not committed. Point it at your own project and apply the migrations in `Supabase/` to run against a backend you control.

## Testing and CI

```sh
./build-and-run-tests.sh          # unit tests, headless swiftc runner
bash scripts/parse-check-swiftui.sh
```

The screenshot sweep (`GamesRoomUITests/ScreenshotSweepTests`) needs a simulator and pins the 24 named app states on every release. CI on `main` runs the unit tests, regenerates the project with xcodegen, verifies it, and runs the parse check.

## Shipping

`scripts/asc.py` talks to the App Store Connect API for TestFlight build notes, build state and App Store review submissions. Version numbers live in `project.yml` (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`).

## Credits

Built by Nathan Maxwell, with Connor.

© 2026 Nathan Maxwell. All rights reserved.
