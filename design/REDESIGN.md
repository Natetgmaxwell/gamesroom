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

### No cash hold at claim (Nathan, 2026-12-19)

Claiming a seat is free: no points are held or moved when you say "I'm in". The points only move
when you **take chips** at the table (into your hand, out of the bank) and when you **cash out**
(what came back). The seat deposit escrow that exists in the shipped app is removed from the flow.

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

You allowed leaderboards and status if they serve relationship building, not engagement. That is
the right line and it has a test: **a number is allowed when it is a fact about the room that helps
two people know each other; it is wrong when it makes someone feel graded by the app.**

What ships, in order of how much it does for the room:

- **Who you've sat with** (the ledger's second half, private to you). One **dot per night** —
  filled when you were both there, hollow when you weren't — one row per person in the room. On
  the right, plain **season points** with the gap to yours spelled out: `240 · 120 ahead`,
  `60 · 60 behind`; Mike `40 · first night Fri`. A cell grid you read in one glance, the same way
  you read a seating plan: who have I actually shared nights with, and who haven't I met yet. The
  one hollow row with a dashed `+` is the invitation (your first night with Mike, on Friday).
  This is Currier's *repeated interaction* made visible — the strongest condition for friendship
  (Currier, NFX 2020; Project Horseshoe 2016, "Proximity").
- **The season ledger** (public): chip totals by name. It has always been there, it is the game's
  own record, and it keeps its meaning.
- **What is not built:** a top-attendance board, streaks, "most improved", kudos, or any public
  count of how often someone shows up. If a number would make a member feel graded, it is the
  wrong number. A number that shows two people they keep ending up in the same room is the right
  one.

### Where the research points next (brain + Horseshoe 2016 + Lostgarden 2018)

Design principles from the friendship-formation literature that the app can serve without becoming
the medium (read: Project Horseshoe 2016 "Game design patterns that facilitate strangers becoming
friends"; Lostgarden 2018 "Social design practices for human-scale online games"; and the brain's
[[concepts/friendship-substrate]] / [[concepts/2026-11-10-engineer-the-room]]):

1. **The hard problem is co-play(2)** — getting people who played together once to play together
   again (Horseshoe 2016). Everything about retention is the *next* night existing. Already built:
   one-tap "Same time next week?" at settle. Worth adding: the room page's first line on the
   morning after should be the next date, not the last one.
2. **Reciprocity loops are the engine** (Lostgarden 2018): opening → opportunity → response →
   acknowledgement. The app should make small, low-cost reciprocations easy *after* the night:
   "glad you came" is one (already built); "same time next week" is another; a one-line note from
   the host when they book the next night ("bringing the nice chips this time") is a third. Each
   is a low-cost loop; none is scored.
3. **Disclosure is how a bond deepens** (Horseshoe 2016, "Disclosure"): both the Table card (a
   question that invites a real answer, attributed to whoever asked it) and the "currently into"
   line are disclosure instruments. The card does the disclosure; the "currently into" line gives
   the room a *similarity* handle before anyone sits (Horseshoe: perceived similarity > actual).
4. **Make the newcomer's first loop cheap** (Horseshoe 2016, "High initial interaction costs";
   Ben Franklin effect): the "newcomer job" (already built — "Sam's first night. Give them the
   bank.") is exactly this — the system pays for the first interaction so the newcomer has a role
   from minute one. Extend it: on their first night, seat them beside the person who brought them
   (brought-by is built) and the table card is dealt *to them* first.
5. **Personal legends, not public scores** (Horseshoe 2016, "Friendship metrics"; Lostgarden 2018
   Dunbar): the "who you've sat with" grid is a *personal* metric by design — it is a property of
   the friendships, not of a ranking your friends see. Keep the Liking Gap work already shipped
   ("glad you came", Kumar & Epley 2018, Boothby et al. 2018).

**The open question, stated plainly for you to decide.** Nathan confirmed (2026-12-19): go with this recommendation — private grid, no public attendance row. The grid is where the status line stops: it
is private, it is about nights together, it shows gaps rather than ranks. The alternative you
might want is a *room-level* view of "who's here most" (a public attendance row) — that is the
one I'd withhold because it turns showing up into a score. The leaderboard that works is the game
one; the status that works is the personal one.

## The luxury layer (2026-12-19, second pass)

"10x more into the luxury feel": the app is a brass-and-ink club, not a utility.

- **Ink + gold glow.** Each screen opens on a near-black ink (`#070708`) with a soft brass
  radial wash at the top. Hairlines between rows are gold-tinted (`.22` alpha) instead of grey.
- **Serif where it counts.** Screen titles are Fraunces (38pt), not bold SF — the same face as
  the website and the Table card. The room's name and the night's name carry the page; SF stays
  for actions and rows.
- **One brass button.** Primary is a horizontal gradient (light top, darker bottom) with an inner
  highlight and a soft drop shadow; secondary actions are quiet text.
- **The table is the icon**, and now looks like it: radial-lit brass slab with a dark inner shadow,
  seats on a gold ring, your seat dashed in gold.
- **Gold is for records.** Points and gains are the only gold text; everything else is ink and
  parchment.

## Casino chips: the mechanics behind the social layer

Every night is scored in chips (locked 2026-11-10). The mechanics, per the brain's reservation
model (`points-economy-entitlement-settlement-model`), and how the UI makes them effortless:

1. **Take chips = your points become chips in your hand.** One screen: the amount in 76pt mono,
   three round chips on the ladder (50 / 120 / 200 — the sum is the amount), then **one plain
   sentence**: *120 in your hand. 80 stays in the bank.* It updates with the chip. No stepper, no
   slider, no words to decode. One button: **Take 120**. Footnote: *nothing is spent; when you
   cash out the camera counts what you bring back; you end the night with what you started with,
   plus what you won, minus what you lost.*
2. **Cash out = point the camera at your stack.** The camera screen is the only dark-chrome
   screen in the app; a gold corner frame, a soft scan line, and each detected stack lit with a
   gold outline and a one-line label (`red · 5 × 4 = 20`). Under it, in 58pt mono, the total
   (`170`) and the dots-and-counts line. One button: **That's right · cash out**. One quiet
   secondary: **Scan again**. The scan IS the cash-out; there is no second confirmation.
3. **The delta is the score.** `scanned − held = tonight's result`; a rescan after more play
   re-settles the marginal difference. The UI never shows a ledger of debits and credits — it
   shows the hand (in play), the total (at cash-out), and the night's number (after). The
   host-side header is the same screen with "Hand out chips" as the host's one action.
4. **What is deliberately not shown:** chip denominations in the withdraw ladder are named, not
   counted (`50 RED`, `120 MIXED`, `200 ALL IN`); the bank's arithmetic happens for you.

## Stats for nerds: your numbers, night by night

A screen inside the ledger, **private to the member**, answering one question with three things:

- **Your season, night by night** — one gold line (80 → 120), the current total big, a trend chip
  ("▲ Trending up · best night +40").
- **Each night** — a small bar chart, gains gold, losses quiet grey.
- **The shape of your game** — six plain rows: nights played, best night, worst night, won or
  broke even, longest winning run, biggest stack cashed out, average night.

It is the "nerdy" counterpart to the social ledger: no ranks, nobody else sees it. It belongs
behind a `Stats` row on the ledger, labelled simply — not a tab.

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
