# Games Room — the redesign, from the ground up

Status: **proposal**, 2026-12-19. Mock: `design/mock.html` (open in a browser; taps work).
Mission unchanged: **Come for the games. Stay for the conversation.** A relationship machine
masquerading as a gaming club. No feed, no DMs, no profiles.

## The critique that started this

The current app is ten sections stacked on one scroll, every section a card, every card a title
plus metadata plus a button. On the night it's a text form:

- the night's title, date, venue, game list, host line, a host note, an "Edit details" link,
  a square grid of circles, a newcomer sentence, **Claim seat**, "Can't make it", then
  "Notes for next time", Members, Standings, Seasons, How scoring works, a mascot caption.
- one page answers fifteen questions; nobody opens an app to read.
- the app's own icon — a table seen from above, seats around it — appears nowhere in it.
- the mascot narrates, reacts and takes the first person in notes, arrivals and room rows.
- settings are a hub of seven rows whose labels don't say what a person came to change.

"Simple and intuitive, shielding users from complication" is not a smaller version of this. It is
a different shape.

## The new shape: one page, one night, one action

A room page is **the night**. Everything else is a row under it, a sheet, or somewhere else
entirely. Five surfaces:

| Surface | It is | It is not |
|---|---|---|
| **The night** | title, when, where, the table, **I'm in** | a dashboard |
| **Tonight** (live) | your chips, Table talk, three numbers | a control panel |
| **After** (recap) | someone's name, the night's line, the question that books the next one | a report |
| **The ledger** | the season, one line per person, who you sat with | charts |
| **Settings** | what you get told · the room (host) · you | a hub of sub-hubs |

### The table is the centrepiece

The app's mark is a brass table seen from above with seats round it. The night card **is** that
table: claimed seats are faces with first names, open chairs wait, **your** empty seat sits on the
ring in brass, and when you tap **I'm in** your face lands in it and the rest of the night opens.
After the table, the page ends. Nothing under it but two quiet rows (Season · Coming).

### One primary per state, full stop

- night, in: **I'm in** (52pt filled brass) · quiet: Can't make it
- night, in for you: **You're in ✓** (calm brass outline) · quiet: the one thing to do next
- live: **Take chips** / **Cash out** (whichever is next) · the numbers, Table talk
- after: **Same time next week?** · quiet: Pick another time

Nothing gets an outlined box, a second filled button, or a chip.

### Table talk replaces the Question Box

The Question Box was a reader card, a rotation, a timer, a "speaking light", a settings sub-sheet
and a host editor. All of it was machinery around one sentence. Table talk is **one card the table
passes around**: 34pt serif, the asker's name at the top, "pass the phone to the next person",
nothing sent, nothing stored but the question. Questions come from the night's members at RSVP
(or three house ones if nobody). One question a night is enough.

### Commitment instead of nagging

Commitment to come is a social act, not a settings feature. In this shape:

- **I'm in** is the first thing on the page, and it is one tap, from the invite link, before
  sign-in is even a memory.
- the table shows your seat waiting until you take it — visible as social proof, not a reminder.
- **Same time next week?** after the night is the one-tap commitment for the next one.
- the seat deposit (already built: held at claim, returned on arrival, host decides forfeits)
  becomes the host's quiet lever, not a nag. Two lines, no countdowns.
- no streaks, no leaderboards of attendance, no badges. A move that can be scored stops being a move.

### What gets deleted

- the mascot as a character: footer, face, narration, personality, ideology, the Social sheet and
  the create-room "Mascot · starting bonus" block (this pass strips it from every visible surface;
  the notification voice is a later slice)
- the Question Box settings sub-sheet and host editor
- the "Edits save automatically" status row, the hub-of-hubs, 7 settings rows → 4
- "Notes for next time", "How scoring works", "Seasons" as page sections → the ledger

## The iOS-native contract

This is judgeable in the mock and must hold in SwiftUI:

- **Type**: SF for everything a person acts on; Fraunces (the app's serif) only for the voice
  moments — Table talk and Tonight's Star. Numerals in Maple Mono. No all-caps tracking labels;
  one small eyebrow, once per state.
- **Chrome**: the system nav bar, the large title, grouped inset rows in settings, the system
  bottom sheet with its grabber, the system toggle.
- **Motion**: one transition per state change, spring-ish (`.spring(response: 0.3, dampingFraction: 0.7)`),
  your face pops in; the table cross-fades; nothing loops, nothing bounces twice. Reduce Motion
  turns all of it off.
- **Touch**: 52pt primary, 44pt minimum everywhere, nothing tappable smaller than its glyph.
- **Dark only**, the five-colour palette, one brass accent.

## The build (from here)

The prototype on branch `nye/10x-ux` already has the table view, invite links, one-tap chips,
the mascot stripped, and the criteria list. The redesign is the next branch off it:

1. **The night page** — replace `RoomDetailView`'s scroll with `NightPage` (hero + table + one
   action + two rows). Migrate the state machine as-is; keep every sheet.
2. **Tonight + After** — the live hero and the recap hero already exist as `WitnessSlot` /
   `CeremonialCard`; restyle to this type scale, cut the sections they currently carry.
3. **Table talk** — one card, replace the Question Box reader and its settings.
4. **The ledger** — one list, replace Standings + Seasons + Notes sections.
5. **Settings** — six rows, delete the hub sub-sheets.
6. Every visible string and id the screenshot sweep pins moves in the same commits.

Ask first: do the four calls hold — Table talk as a passed card (not timed), the mascot gone,
the ledger folded into one page, and the night page ending at two rows?
