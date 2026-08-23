# UI Redesign Correction Pack

**Status:** active brief. Supersedes the visual guidance in `UI_UX_SPEC.md`.
**Scope:** consumer-facing presentation only. The backend, data model and app
logic stay as they are.

## 1. Why this exists

The recovery release reached a working state and then was reviewed by the
owner against the actual product goal. The verdict was that it is a technically
working MVP that looks like a default Material 3 finance dashboard: swap the
word "Crypto" for "Stocks" or "Forex" and nothing about the interface would
have to change.

Owner scoring of the shipped UI:

| Dimension | Score |
| --- | --- |
| Functional structure | 7/10 |
| Reliability states | 8/10 |
| UI/UX | 3.5/10 |
| Impax24 branding | 1/10 |
| Crypto identity | 2/10 |
| Traffic / retention potential | 3/10 |
| **Overall product feel** | **4/10** |

The cause was not the implementing agent disobeying the brief. The brief said
"dark charcoal background, restrained interface, five bottom tabs, readable
cards, serious market-intelligence feel" and never locked the brand identity,
the screen layouts, the chart experience, the card system or any reference
visuals. "Modern market-intelligence interface" is generic, and generic
instructions get filled with the safest possible Material defaults.

This pack exists to remove that ambiguity. Where it is specific, follow it
exactly. Where it is not, ask rather than invent.

## 2. Keep vs replace

**Keep — do not modify:**

- the Laravel backend, domain model, admin panel and publish workflow
- append-only immutability guards and `ImmutablePublishedSignalTest`
- the deterministic performance engine and its methodology
- offline/cache behaviour, error handling and the fixture data source switch
- notification architecture, installation registration and deletion
- all privacy, legal and Play compliance work, including the API-served
  performance exclusions disclosure and the legal release-readiness guard

**Replace:**

- the mobile visual shell end to end
- Home layout, signal cards, signal detail, performance, watchlist
- onboarding visuals and copy framing
- the public web presentation (signal, performance, support pages)

Engine stays, body is rebuilt.

## 3. Brand identity — this is fixed

The real Impax24 artwork is in `brand/`. It is not a placeholder and must not
be redesigned.

| Asset | File |
| --- | --- |
| Vector sources, authoritative | `brand/source_logo.ai`, `brand/source_logo.eps` |
| Full lockup with wordmark | `brand/source_logo_full.jpg` |
| Mark on white, high res | `brand/source_mark.jpg` |
| Original folder, all variants | `logo/` |

Produce the app assets yourself from these sources: a transparent mark, the
launcher icon at every density, the splash, and any dark-surface variant you
need. A first attempt at knocking the white background out of the JPG gave
ragged edges and was discarded, so work from the vector where you can and make
sure the result is clean at small sizes.

The mark is an interlocking folded-ribbon square in teal and magenta. Keep this
mark. You may produce variants of it for dark surfaces, small sizes, monochrome
use, the launcher icon and the splash — variants of this mark, not a new one.

Wordmark typeface is **Bebas Neue** (`brand/source_fonts.txt`), a condensed
uppercase display face. It is licensed under the SIL OFL and may ship with the
app. Use it for the wordmark and display headings only, never for body copy or
numerals.

Sampled brand colours from the artwork:

| Role | Sampled range |
| --- | --- |
| Teal | `#229999` → `#33CCCC` |
| Magenta | `#AA3388` → `#EE88CC` |

The app palette should be pulled toward these brand colours rather than the
current generic blue. Derive a full dark-first system from them: surfaces,
elevation, borders, primary action, focus states, chart accents.

**One hard constraint on colour.** Gain and loss must never be ambiguous. This
app already shipped a bug where a gain rendered red, and a finance product
cannot afford a second one. Magenta sits close enough to red that it must never
carry loss meaning, and teal must never be the only thing distinguishing a win.
Keep semantic win/loss colours unambiguous and distinct from brand accents, and
never rely on colour alone — pair it with sign, arrow or label. The same applies
to long/short and to target/stop lines on charts.

Everything must satisfy WCAG AA contrast on the dark surface.

## 4. Product identity

The app is:

> **Impax24** — Crypto Signals & Market Intelligence

Impax24 must be visible and recognisable. Today the Home screen says only
"Crypto Signals" in a plain text style and the brand is absent.

The interface must read as *crypto*, not as a generic instrument feed: coin
identity, exchange and market type, pair conventions, and market structure
should be visually present rather than implied by a text label.

## 5. Screen briefs

Five screens must be designed and built first. They are the approval gate: the
owner reviews them before the redesign is rolled across the rest of the app.

### 5.1 Home

Currently an admin dashboard: a market-state text card, two plain price boxes,
then a list. Nothing communicates momentum, and nothing gives a reason to open
the app tomorrow.

Required composition, top to bottom:

```
Impax24 logo + profile / notifications entry

Market Pulse
  BTC · ETH · SOL — price, 24h move, sparkline, market mood

Featured Live Setup
  pair + direction
  visual chart with entry zone, current price, TP and SL
  risk-to-reward
  setup progress

Active Signals
  visually compact cards

Today's Performance
  e.g. 4 wins · 1 loss · 2 active

Daily Brief
Trending / Watchlist movers
```

### 5.2 Signals feed

Compact, scannable, visually differentiated cards. Direction, status, risk and
progress must be readable at a glance without reading every label. Filters
should feel like part of the product, not a form.

### 5.3 Signal detail — this is the hero screen

This is where the product's value lives and it is currently the weakest screen:
a stack of text fields that reads like a database record rendered on a phone.

It must include:

- a candlestick / price chart
- the entry zone drawn on the chart
- TP1, TP2, TP3 lines
- the stop-loss line
- a current-price marker
- risk-to-reward
- setup progress
- potential gain and loss
- a visual lifecycle timeline

This screen should be good enough that a screenshot of it is worth sharing.

### 5.4 Performance

The transparency concept is implemented correctly but presented as a dead
report of metric boxes. Keep every number and every disclosure — they are
compliance-relevant — and give them a real presentation:

- performance curve
- win/loss chart
- monthly breakdown
- long vs short comparison
- spot vs futures comparison
- best and worst setup
- recent closed signals with visual results

Sample size, date range, methodology version and the API-served exclusions note
must remain visible. Ambiguous outcomes must stay separately reported.

### 5.5 Watchlist

Currently a settings form: every coin carries an alert toggle and a text field.
It should be a market view first:

```
coin icon · current price · 24h movement · mini sparkline · volume · alert status
```

Configuring an alert is a secondary action, not the primary screen.

## 6. Onboarding

Factual and compliant, but emotionally dead, and roughly one third of it is a
warning screen. Risk disclosure is mandatory and stays — but it must not
consume a third of the first-run experience. Give the user a real reason to
install and return, without profit hype, guarantees, or implied returns. The
compliance line is unchanged: no aggressive profit imagery, no performance
promises.

## 7. Public web pages

The privacy and risk pages may stay plain. The public signal page, performance
page and support page currently look like internal developer pages.

The public signal page is the sharing and traffic surface. It should be worth
posting to X or Telegram: proper share cards, Open Graph metadata, the setup
rendered visually, and Impax24 branding. Nobody shares the current version.

## 8. Balance of effort

Loading, stale, offline, error, fixture and deletion flows are well built and
must keep working — but reliability was prioritised over desirability. Nobody
installs an app because its offline banner is good. Effort now belongs on the
core experience.

## 9. Charting dependency

A chart library is needed. Constraints:

- permissive licence (MIT/BSD/Apache), no commercial or community-tier SDK
- no analytics, ads or telemetry of any kind — the Play Data Safety
  declaration and privacy policy both state none is present
- works fully offline
- must be added to the dependency audit in `docs/PROGRESS.md`

If nothing suitable fits, draw the chart with `CustomPainter` rather than
pulling in a heavy SDK.

## 10. Accessibility text scaling limit

The application clamps text scaling at the root to a maximum of **1.6x**. This
is an application-level 1.6x limit and must not be reported as 2x text-scaling
support. The widget tests intentionally continue to request 2x from Android and
assert that no layout overflows occur; under that test input, the application
still renders text at its documented 1.6x maximum.

- Do not describe the current implementation as 2x support.
- Keep the 2x OS-request/no-overflow regression tests.
- Any future increase above 1.6x requires layout validation before this limit
  and the root clamp are changed together.

## 11. Definition of done for the first pass

- the five screens above are implemented and run against the live API
- `flutter analyze` is clean and the Flutter test suite passes
- the backend suite still passes and no guard or compliance test is weakened
- gain/loss, long/short and target/stop are unambiguous in every state
- the app still works in fixture mode, offline, error and empty states
- no account, ads, billing, wallet, exchange-key or auto-trading surface appears
