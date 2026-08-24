# UI/UX Specification

## 1. Visual direction

Create a serious, modern market-intelligence interface. It should feel trustworthy and fast, not like a casino, meme-coin app, or enterprise dashboard.

Direction:

- dark charcoal/slate foundation
- restrained light surfaces where needed
- one primary brand accent derived from the existing Impax24 identity
- green and red reserved for market direction/outcomes
- neutral amber for caution and delayed data
- strong numeric typography
- generous spacing and readable cards
- subtle motion only for state changes and navigation
- no flashing prices, fake countdowns, confetti, or aggressive profit imagery

Do not specify exact hex colors until the design tokens are implemented and checked for accessibility.

### Permanent information-hierarchy principle

**Simple by default. Advanced on demand.** This is the default product experience, not a user-selectable mode.

- Put the single most useful decision or status in the first viewport.
- Keep primary cards limited to information needed for the immediate decision.
- Put analysis, methodology, revisions, secondary market context, and configuration behind one clearly labelled tap.
- Do not reintroduce permanently expanded search, parallel filter rows, repeated full legal cards, oversized ticker cards, or long undivided detail dashboards.
- Progressive disclosure must never delete, conceal, or weaken immutable history, real OHLC provenance, performance sample sizes, or risk disclosures.

## 2. App shell

Bottom navigation:

- Home
- Signals
- Performance
- Watchlist

Settings is a top-right app-bar action on each primary destination. It is not a fifth bottom-navigation item.

Persist tab state when practical. Deep links should open the exact signal and preserve a sensible back path.

## 3. Home screen

Order:

1. brand and data-freshness header
2. newest active signal
3. remaining active signals
4. compact horizontal market-pulse strip with timestamp
5. compact financial notice
6. collapsed `More market insights` section

The newest signal must be visible without scrolling at 360×800. Its compact card shows pair, direction, lifecycle status, entry zone, TP1, stop loss, and publication age. It does not contain the setup chart. Daily Brief, watchlist movers, recent outcomes, today's record, and secondary market information live inside `More market insights`.

The screen must remain useful when there are no active signals. In that state, show market pulse, daily brief, and recent performance rather than an empty page.

## 4. Signal card

Card hierarchy:

- pair + exchange
- long/short badge
- lifecycle status
- entry zone
- nearest pending target
- stop loss
- publication age

Use labels, icons, and text—not color alone.

Avoid showing a huge hypothetical percentage on the card. Trust and clarity matter more than clickbait.

The Signals destination keeps Active / Closed / All visible. Search is an app-bar action that expands only when requested. Market, direction, and risk filters are collected behind one `Filters` button and edited in a bottom sheet. The first card must be visible without scrolling at 360×800. The entire card is tappable, so it has no redundant `View setup` action.

## 5. Signal detail

Use three one-tap sections:

1. **Overview (default):** pair, market type, long/short, lifecycle status, current or last price with timestamp, entry zone, TP1, stop loss, potential gain/loss, risk/reward, published snapshot, expiry, timeframe, risk, and all targets.
2. **Chart:** the real OHLC candlestick range, provider/freshness/completeness state, setup overlays, timestamp markers, and lifecycle progress. Never fill OHLC gaps or substitute unverified candles.
3. **History & transparency:** rationale, lifecycle timeline, published revisions, immutable public ID, methodology version, and disclosure links.

Entry, TP1, stop loss, status, and price must all be visible without scrolling at 360×800 in the default Overview.

Original published values and later revisions must be visually distinct.

## 6. Performance screen

The default view contains only:

- selected date range
- completed sample size
- wins and losses, with explicit arrows/text as well as semantic color
- TP1 hit rate and underlying count
- average normalized return
- one normalized-return chart

`Detailed analytics` is collapsed by default and contains the full outcome and target distributions, triggered/published counts, maximum losing streak, ambiguous outcomes, monthly breakdown, long/short comparison, spot/futures comparison, best/worst setup, recent closed signals, and methodology/exclusions.

When the selected range has no completed outcomes, render one designed empty state after the range selector. Do not render a sequence of zero-valued dashboard cards.

Every percentage shows the underlying count. Example: `62% (31 of 50 triggered)`.

## 7. Watchlist

- searchable add-pair sheet
- compact rows, with at least four assets scannable at 360×800
- real coin icon, pair, price, signed 24h change, compact sparkline, and alert state in each row
- local price-alert configuration in a row-triggered bottom sheet
- clear local-only explanation in Settings, not on every screen

## 8. Financial disclaimer placement

The complete financial disclaimer remains in onboarding, Settings, and public legal pages. Primary app screens use a compact, tappable notice reading `Informational only · Not financial advice`; tapping it opens the complete API-provided copy. Its final placement remains subject to legal review, and it must never push the newest Home signal or Signal Detail setup levels out of the first viewport.

## 9. Settings

Sections:

- Notifications
- Quiet hours
- Data and privacy
- Delete device data
- Risk disclosure
- Privacy policy
- Methodology
- App version
- Contact support

No account section in the recovery release.

## 10. Onboarding copy direction

Keep it factual:

- “Timestamped setups. Complete outcome history.”
- “Entry, targets, stop, expiry, and risk shown before the result.”
- “Crypto markets are high risk. Signals are informational and never guaranteed.”

Do not use:

- “Make money fast”
- “Guaranteed profit”
- “90% accurate”
- “Never miss the next 100x”

## 11. Responsive and accessibility behavior

- support text scaling without clipped critical values
- minimum comfortable tap targets
- semantic labels for prices, direction, and status
- status does not rely only on red/green
- screen-reader order follows visual hierarchy
- charts have text summaries
- tablets use centered max-width layouts rather than stretched phone cards
- clamp application text scaling at 1.6× while preserving complete critical numeric values
- verify 360×800 first-viewport placement for Home, Signals, and Signal Detail
- keep every advanced section reachable by a labelled, semantic tap target

## 12. Loading behavior

- show cached data immediately when available
- use skeletons only on the first uncached load
- preserve content while refreshing
- display an explicit stale/delayed banner when market data exceeds configured freshness thresholds
- never replace a usable screen with a full-screen spinner during background refresh
