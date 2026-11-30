# Leaderboard — "the arena board"

Phase 8 of the visual redesign. Presentation only: the board config, the RPC,
the ordering and the podium split are untouched.

## The idea

An arcade scoreboard. A red glow falls from the ceiling onto three placards, and
every other collector lines up on a scored board underneath. The room is dark so
the podium can be the only lit thing in it.

## Structure

| band | what it is |
| --- | --- |
| sign | `RANKINGS` kicker, `LEADERBOARD`, the board's player count on a plate |
| tabs | five boards (Level / Cards / Rare+ / Badges / Value) as chips; the lit one is gold |
| stage | #2 left, #1 centre and taller on a red step with a gold `1` disc, #3 right on black |
| board | rank tab, avatar, name + `Lv · cards · rare+` line, score at the right edge |
| you | a red row with a taped rank tab; when your rank is off the page, a pinned bar carries it |

## Detail

- Rank numerals sit in their own tab; 1–3 are gold / silver / bronze and stay
  visible in the list as well as on the stage.
- Rows alternate tint by `nth-child(even)` rather than by rank, so the pattern
  survives filtering.
- `.lb-pod.p1` is lifted 8px, ringed in gold, and given a `1` disc on a gold
  circle — first place is the only place with a glow.
- The empty and signed-out states get the mascot sitting above the copy instead
  of a bare sentence.

## Two layout traps fixed

1. **The tab row was 4px tall.** The base sheet gives `.lb-tabs` only padding and
   `overflow-y:auto`, so the chips were laid out inside a clipped box. It now has
   `min-height`, `flex-wrap` and no overflow clipping — five tabs wrap rather
   than scroll, which also removes the risk of horizontal overflow at 360.
2. **Desktop split the screen in two.** The base sheet sizes the podium to 440px
   and the list to 680px and lets them sit side by side at ≥900, which read as
   two unrelated halves. The screen is now one flex column capped at 880px: stage
   above, board below.

## Preserved

`LB_BOARDS`, `LB.data`, `LB.board`, `paintLeaderboard()`, `renderLeaderboard()`,
`lbPodiumHtml()`, the `leaderboard` RPC, the 2-1-3 podium order, the `me` strip's
off-screen rule, `data-uid` profile links, and every `lb-*` class and id.

## New, presentation only

- `window.__pdLeaderboard` debug hook (`seed` / `read`) — the board is an RPC
  away, so a design pass needs a way to place rows.

## Sizing

360–519: compact placards (42/52px avatars), tabs wrap to two rows, rows tighten
to 30px rank tabs. 900+: stage 620px, board 880px, both centred.
`scrollWidth === clientWidth` at 360 / 390 / 430 / 768 / 1440.

Known rough edge: the pinned "your rank" bar sits immediately above the tab bar,
and in headless captures it has painted a few pixels low. Geometry is correct
(735–771 against a tab bar at 771); it is worth one look on a real device.
