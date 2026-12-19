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
| **The ledger** | the season's scores by name, then your own line with each person | charts, public awards |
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

### The table card replaces the Question Box (and uses the phones)

The Question Box was a reader card, a rotation, a timer, a speaking light, an editor and a settings
sub-sheet around one sentence. All machinery around something the table could do in ten seconds.
But the one-phone "pass it round" version throws away the thing that makes a room full of phones
magical: **everyone has one, in their pocket, all at the same time.**

**The table card.** The question lives on the table, not on a phone. One phone goes face up in the
middle — a dealt card, 30pt serif, a brass border, "Games Room" top-left and who asked top-right.
Phones face down around it. Anyone at the table picks it up and taps **Deal the next**; a new card
deals with a small wrist-flick animation, and the question is drawn from the room's deck — half
from the box, half from a question someone in the room wrote at RSVP. Nothing is sent, nothing is
a score. The phone in the middle *is* the box, and the room's faces are on the seats around it.

Why this is better than a timer, a rotation or a light:

- **It needs no coordination.** No one's phone has to buzz, no order to remember, no host to drive
  it; the table picks it up when there is a lull, which is exactly when a good question earns its
  place. (The evidence from the river of the product is that a timed interrupt is a burden; a card
  you choose to deal is a toy.)
- **It uses everyone's phone for the one thing they're good at in a room — being a thing on the
  table.** No account, no network call at play time; the deck ships on the device.
- **Anyone can contribute.** A member's question is attributed ("from Alex") and sits on the same
  deck as the house ones; the host can seed a night or turn it off, and that is the whole setting.
- **It stays one thing.** One component, one gesture, one sentence. The rotation/light/timer code
  is deleted, not hidden.

Later, if phone-as-card earns it: the card can be dealt to *a* phone by the host with a Share/AirDrop
or a tap, and the reader can tap "next" from their seat. Not first — one phone is enough.

### Commitment and status: the room's record, not the app's

Streaks, attendance badges and "top contributor" boards pull toward the app; they make a person
come for the app's sake. The line to hold: **a number is allowed if it is a fact about the room
that helps two people know each other.** The game's own score is such a fact — the season's
chip tally by name is the club's ledger and it has always been there. The new one is the
relationship layer, and it is private:

- **Your nights** — on the ledger, under the score: one line per person in the room, "Alex · 6
  nights · Alex leads 4–2". Only you see it. It is the app remembering the people you played with,
  not a public ranking; who has played more often is not a trophy, it is why a newcomer gets the
  first job.
- **Who you sat with** — the same idea from the other side; the "you've sat with 4 of the 5
  people in this room" line nudges you to the one you haven't.
- What is *not* built: a top-attendance board, streaks, "most improved", kudos, or any public
  count of how much someone shows up. If a number would make a member feel graded by the app, it
  is the wrong number.

This is a working proposal, not a lock; the game-score ledger stays either way.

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

Ask first: do the calls hold — the table card (one phone face up, anyone deals),
the mascot gone, the ledger folded into one page, and the night page ending at two rows?
The commitment/status layer is an open question; the proposal above is where it currently sits.
