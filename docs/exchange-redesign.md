# Exchange — "The trading counter"

Phase 5 of the visual redesign. The screen keeps every behaviour it had: the same
listing query, the same filters, the same buy `RPC`, the same cancel, the same
sell sheet reached from a card. What changed is the room it happens in.

## The idea

The shop has a counter out front where collectors bring cards they no longer
need. That is the whole metaphor: cream sleeves, torn price tags, the seller's
name written under the card, one red BUY bar. Nothing on the screen pretends to
be an e-commerce catalogue — there is no sorting sidebar, no breadcrumb, no
"recommended for you".

## Structure

| band | what it is |
| --- | --- |
| sign | `MARKET` kicker, `THE EXCHANGE`, the set in scope as a red tag, the wallet on a cream ticket |
| tabs | Market / Your listings / Your activity, with a count on Market |
| controls | search + sort on one line, then one scrolling strip: scope pill, not-owned, rarity chips |
| notice | the trading gate (server-driven) and, under it, the sell prompt |
| board | 2 / 3 / 4 / 5 columns of listings |
| sheet | the real card sheet, plus a fixed buy footer for the listing it was opened from |
| receipt | the shared confirm dialog, restyled as a purchase receipt |

## The listing

```
┌──────────────┐
│ SET ▸        │  set tape, top-left
│              │
│    artwork   │  5:7 box, the image fills it
│              │
│          ⟨ 12◆ ⟩  price tag, rotated, hanging off the corner
├──────────────┤
│ Exeggcute    │  name, truncated
│ EN · FOIL    │  print tags
│ Kenji        │  seller — a link to their profile
│ TOO PRICEY   │  market note, or the BUY bar
└──────────────┘
```

The card keeps `data-exbuy` so the existing handler is untouched. The price tag
moved from the card body into the artwork container (markup), because a price
that floats over the card is the whole visual idea.

**Unavailable** listings keep the muted dashed bar and the reason. **Your own**
listings show the dashed bar too — the buy path refuses your own listing, so the
bar reads as a stamp rather than a dead button.

## The detail sheet

Clicking the art or the name opens the real card sheet (big art, versions, sell
row). A fixed footer is appended for that listing:

- seller name (tap → their profile)
- print line: language · finish · quantity
- `BUY · 12 ◆`, or `TOO PRICEY` when the wallet cannot cover it

The footer is keyed on the card id, because the sheet re-renders itself when the
language list arrives — an unconditional remove would wipe the bar on first open.

## The purchase receipt

`showConfirm()` is shared with destructive actions, so the restyle is scoped to
`body.ex-confirm`, a class only `buyListing()` sets while its dialog is up:

- cream ticket, hard ink border, hard shadow
- `BUY THIS CARD?` in the display face
- card name, price, "lands in your binder immediately"
- one red `BUY · 4 ◆`, and Cancel as a quiet mono line

The dialog's message/values are unchanged — this is chrome only.

## Preserved

- `EX.rows`, `EX.mine`, `EX.activity`, `EX.set`, `EX.rar`, `EX.sort`, `EX.q`, `EX.page`
- `loadExchange()`, `renderExchange()`, the paging slice, `exCardFor`, `exCardArt`
- `buy_listing` / `cancel_listing` RPCs and their error toasts
- the scope sheet, the public profile route, the sell sheet from a card
- every id and class the code binds to

## New, presentation only

- `window.__pdExchange` debug hook (rows/seed), same shape as `__pdPoolIds`
- empty states for *Your listings* and *Your activity* — both used to render a
  blank screen
- `#ex-detail-buy` footer
- `body.ex-confirm`

## Sizing

| width | columns | notes |
| --- | --- | --- |
| 360–559 | 2 | art ~155px, controls two rows, sell prompt collapses to its button |
| 560–899 | 3 | |
| 900–1279 | 4 | toolbar becomes one line |
| 1280+ | 5 | |

Verified `scrollWidth === clientWidth` at 360 / 390 / 430 / 768 / 900 / 1440.
