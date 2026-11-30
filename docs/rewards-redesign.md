# Rewards — "The Prize Counter" (redesign v1)

Branch: `feature/rewards-redesign`. Visual/UX pass only. No reward values, thresholds,
claim rules, daily reset, quest definitions or progression maths were touched.

## What changed

The screen used to be one long dark dashboard: level rows, seven identical day cards, two
mission panels, and a badge list under a second "Rewards" title. It now reads as the back
counter of the shop, in the order a player actually cares:

1. **READY TO CLAIM** — level rewards as perforated tickets (stub with the level, the reward
   printed on the body, a black CLAIM seal), with one red CLAIM ALL 2 REWARDS slab above them.
2. **DAILY LOGIN as a stamp card** — cream stock with a red header band. Seven stamps: claimed
   days are pressed in red with a ✓, today is ringed in gold with a small CLAIM, the rest are
   dashed and numbered. The footer prints today's shards and the running total.
3. **NEXT UP** — the next two levels as dashed tickets, not another stat box.
4. **MISSIONS** — two cream sheets with an ink header, a countdown chip, a progress bar per
   objective, and the all-three bonus strip.
5. **TROPHY WALL** — a cartouche medal per badge, the tier, the live progress bar, the next
   threshold ("NEXT: GOLD 100"), what the badge pays, and a COLLECT stamp when it is ready.
   Locked badges print as dark dashed cards; claimed ones carry a small teal tick.

## Data / logic

Nothing was re-derived. The renderers changed shape only:

- `renderLevelRewards()` — same `unclaimedLevels()`, same `data-claim` buttons, same claim-all.
- `renderDailyLogin()` — same `dailyLoginState()`, same `.dl-claim-btn` wiring, same
  `rewardForDay()`. Added: the whole today stamp is a tap target (it clicks its own button),
  because a 22px button inside a 44px stamp is under thumb size.
- `achRowHtml()` — same ids/attributes (`.ach-row[data-ach-id]`, `.ach-collect[data-ach-claim]`,
  `.ach-sub`, `.ach-next-tip`), plus a `.ach-pay` preview of the payout.
- `renderAchievementsScreen()` — dropped the duplicate "Rewards" hero for a TROPHY WALL section
  header; group headers are hidden in CSS because each family shows exactly one live badge and
  the header repeated the card's title.

## Verified

- level claim: shards 1450 → 1458, ticket removed
- badge claim: +25 shards, chip removed
- Collect all: +425 shards, every chip gone, button disappears
- daily claim: +25 shards, today's stamp turns into a red seal, note becomes "claimed — come
  back tomorrow", total updates
- `node tests/jscheck.js` green; no horizontal overflow at 360 / 390 / 430 / 640 / 900 / 1440

## Measurements

| width | claim tickets | stamps | badge row |
| --- | --- | --- | --- |
| 390 | 1 col, full width | 7 across, 30px seals | full width |
| 640 | 2 cols | 7 across, 42px | full width |
| 1440 | 2 cols inside an 880px measure | 7 across inside a 720px card | 880px measure |

## Known gaps

- The stamp card has no calendar view; it is the 7-day cycle the game actually uses.
- Unlock celebrations still use the existing flash/pop layer (`#achievements-fx-layer`); it was
  restyled only in colour, not rebuilt.
