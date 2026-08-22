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

## 2. App shell

Bottom navigation:

- Home
- Signals
- Performance
- Watchlist
- Settings

Persist tab state when practical. Deep links should open the exact signal and preserve a sensible back path.

## 3. Home screen

Order:

1. top app bar and service-status indicator
2. market-state card with timestamp
3. BTC/ETH compact ticker row
4. active signals carousel/list
5. daily brief
6. recent outcomes
7. watchlist movers

The screen must remain useful when there are no active signals. In that state, show market pulse, daily brief, and recent performance rather than an empty page.

## 4. Signal card

Card hierarchy:

- pair + exchange
- spot/futures badge
- long/short badge
- status
- entry zone
- nearest pending target
- stop loss
- risk label
- publication age

Use labels, icons, and text—not color alone.

Avoid showing a huge hypothetical percentage on the card. Trust and clarity matter more than clickbait.

## 5. Signal detail

Recommended sections:

1. pair, direction, market type, and current status
2. current price with last-updated timestamp
3. setup levels: entry, targets, stop, expiry
4. progress visualization
5. rationale
6. event timeline
7. performance-methodology note
8. share and risk-disclosure actions

Original published values and later revisions must be visually distinct.

## 6. Performance screen

Top controls:

- date range
- spot/futures filter
- all/long/short filter

Primary cards:

- triggered signals
- wins/losses
- TP1 hit rate
- average normalized return
- maximum losing streak
- ambiguous outcomes

Below:

- outcome distribution
- target hit rates
- recent closed signals
- methodology and exclusions

Every percentage shows the underlying count. Example: `62% (31 of 50 triggered)`.

## 7. Watchlist

- searchable add-pair sheet
- price, 24h change, and updated time
- optional local price-alert configuration
- clear local-only explanation in Settings, not on every screen

## 8. Settings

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

## 9. Onboarding copy direction

Keep it factual:

- “Timestamped setups. Complete outcome history.”
- “Entry, targets, stop, expiry, and risk shown before the result.”
- “Crypto markets are high risk. Signals are informational and never guaranteed.”

Do not use:

- “Make money fast”
- “Guaranteed profit”
- “90% accurate”
- “Never miss the next 100x”

## 10. Responsive and accessibility behavior

- support text scaling without clipped critical values
- minimum comfortable tap targets
- semantic labels for prices, direction, and status
- status does not rely only on red/green
- screen-reader order follows visual hierarchy
- charts have text summaries
- tablets use centered max-width layouts rather than stretched phone cards

## 11. Loading behavior

- show cached data immediately when available
- use skeletons only on the first uncached load
- preserve content while refreshing
- display an explicit stale/delayed banner when market data exceeds configured freshness thresholds
- never replace a usable screen with a full-screen spinner during background refresh
