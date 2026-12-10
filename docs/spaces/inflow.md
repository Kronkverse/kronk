# Inflow (`inflow`)

**Manifest:** `config/korners/inflow.yaml` · **Mount:** `/hub/inflow`

Inflow is the space for being in flow with the sky and the seasons: attuning
to the rhythms around and within us (sun, moon, stars, seasons, birds, plants)
and responding to them. It invites rather than prescribes. It never says "you should do X
today"; it shows what is happening and leaves room to respond. This doc
describes what is built as of 2026-10-05.

## The veil

Inflow's surface is the **veil**: the home feed parts to show a night sky that
was always there, then closes again over your posts.

- **In the feed.** `VeilScene` (`features/inflow/veil_scene.tsx`) is inserted
  into the home feed as a gap, in every width (Kronkverse, Orbit, Mates, Me).
  The sky is a fixed backdrop rendered through a portal, so
  as you scroll the post above uncovers the moon and the post below
  covers it again. It also brightens the `KronkKosmos` backdrop for the moment.
- **On its own.** `/hub/inflow` renders the same scene in a `Stage`
  (`features/inflow/veil.tsx`).
- **Tune out** of Inflow and the veil is left out of your feed. The page stays
  reachable.
- **Once a day.** If you collapse the veil it stays collapsed for the rest of
  the day, and reopens for everyone the next day (stored in the browser under
  `kronk.inflow_veil.collapsed_on`).

**What it shows.** Tonight's moon (phase, illumination, waxing or waning,
rise and set), daylight, and a short reflection from
`buildDailyIntegrationText` (`components/daily_integration.tsx`), which weaves
in the season, cross-quarter days, orbital events, supermoons and meteor
showers. All of it is computed in the browser by `celestial_calendar.ts` (in
`features/events/components/`) and `earth_calendar.ts`. **Where the sky is
read from** (`features/inflow/sky_place.ts`, Tal 2026-10-17): your own Map
pin if you have one, which the server has already coarsened; otherwise
Melbourne. With a pin, the day boundary and the times follow your device's
time zone, since a pin carries none; without one they are Melbourne's.

Inflow has no feed card by design (`card: null`). The veil is the view.

## Server side

Two scheduled pieces exist. Neither feeds the veil today.

- **`KosmicUpdate`** (`kosmic_updates`): one row per day, made by
  `Scheduler::KosmicDailyScheduler` at 00:05 UTC with placeholder text
  ("Today's kosmic weather is unwritten.") unless someone wrote that day's row
  first. It can link to a `Status`, but nothing publishes one, and nothing
  reads the rows.
- **Nature observation** (`NatureObservationGenerator`): gets Melbourne weather
  from Open-Meteo and recent sightings in Victoria from iNaturalist, asks
  Claude (Haiku) for a short observation, and caches the text in Redis for 48
  hours. `Scheduler::NatureObservationScheduler` makes it once a day (19:00
  UTC, early morning in Melbourne) unless it already exists.
  `GET /api/v1/inflow/observation` serves it without sign-in. No client calls
  that endpoint.

`/in-flow` and `/hub/in-flow` 301 to `/hub/inflow`.

## Open

- **Wire the server data into the veil, or retire it.** `KosmicUpdate` and the
  generated observation are both produced and never shown. The observation
  job calls an external model once a day (when `ANTHROPIC_API_KEY` is set) for
  text nobody reads.
- **Unused manifest entries.** The `daily_delivery_time` and
  `strands_of_interest` settings, the `inflow.kosmic_update.published` event
  (never published) and the `observations` resource (there's no model, only
  the cached text).
- **Location.** The moon and daylight follow your Map pin, but the season
  and the Earth calendar (`earth_calendar.ts`, Melbourne basin phenology)
  are still Melbourne's, so someone pinned in the northern hemisphere reads
  a southern season.
- **Observations by people.** The design (from Tomas, July 2026) has the daily
  moment invite a response: a photo, a reflection, something planted or
  harvested. Not built. Open: who sees them, whether they gather into a shared
  record, and whether there's any game in it.
- **Soil.** Community feedback said Soil draws people most. Designed depth
  (chop-and-drop timing by moon, more plants, local edible and medicinal
  plants) is not built, and needs some notion of where the user is.
- **Inflow as a kind of profile.** Tomas floated an Inflow "profile" holding
  past daily moments and your responses. Undecided against Inflow staying a
  space.
- **Kalendar.** Kalendar's spiral computes its own moons and solstices.
  Undecided whether Inflow should be the shared source, and whether local
  events (planting days, full-moon gatherings) should show in Inflow.

## Your sacred moon

The cycle tracker, at `/hub/inflow/moon`. It was the **Klot** korner
(`/hub/klot`) until 2026-12-09, when it folded into Inflow (decisions.md,
after Shan's Kommons proposal against the name). The old addresses 301 here;
the slug `klot` is reserved, and the API (`/api/v1/klot`), tables, `klot.*`
message ids and code names kept it. Klot's own doc is in the history:
`git show 1dcdd2b3d4^:docs/spaces/klot.md`.

### Purpose

Your sacred moon is a **private menstrual-cycle tracker** with **phase-only
sharing**: kronkers share the _phase_ of their cycle, not the data. The
sovereignty contract is the whole point. Raw dates never leave the
owner's account; at most a phase name reaches a viewer the owner chose.

### How it works

- **Log a period, start and end.** "My period started" and "My period
  ended" are separate, each for today or for any earlier day picked on the
  calendar, so a bleed can be logged as it happens or in retrospect. A
  period left open is closed when the next one starts. Two periods cannot
  cover the same day.
- **Log a day.** Any day, inside a period or not, can carry how heavy the
  bleed was (spotting, light, medium, heavy), symptoms from a fixed list
  (body, mood and energy, others) and a short note. Each tap saves.
- **Nobody is asked their cycle length.** `Kronk::CycleStats`
  (`lib/kronk/cycle_stats.rb`) works it out: the cycle is the average gap
  between the starts of the last six logged periods, so it exists from the
  second period on, and the period length is the average of the bleeds
  that have an end. Until then a typical 28 and 5 days stand in and the
  page says so. A gap outside 15 to 60 days is taken as a period nobody
  logged, and is left out. (Tal, 2026-10-13: asking for the cycle length
  up front was backwards; you cannot know it until it has been recorded.)
- **The next period** is the last start plus the cycle length, with the
  window recent cycles have varied by. Once that day passes it reads as
  late; it is not moved along.
- **Phase is derived, never stored.** `Kronk::CyclePhase.derive`
  (`lib/kronk/cycle_phase.rb`) computes day-of-cycle and one of four
  phases (menstrual, follicular, ovulatory, luteal) at read time from the
  newest period and the lengths above. The bleed of the current cycle
  counts for as long as it was logged, not the average. There is no
  `phase` column.
- **The real moon** (mangobee's Kommons proposal, "Syncing inflow & klot
  together"; `features/klot/moon.ts`, using Inflow's
  `celestial_calendar.ts`, all in the browser). Tonight's moon sits just
  outside the ring, as far round as the moon is round its month with the
  new moon at the top, so it sits by your day when your cycle and the moon
  are in step, and the line under the ring says so. From the third period,
  **Your cycle so far** says which quarter of the moon most of your last
  six periods started in (new, waxing, full, waning), or that they are
  spread round it. On the veil, wherever it shows, a signed-in member with
  a period logged sees their own phase and day (`inflow/own_phase.ts`,
  the same owner-only `GET self`). Nobody else's.
- **Share with chosen people.** The owner adds viewers to an allowlist.
  A viewer must be someone the owner follows (`ViewersController#viewable?`).
  Grants are one-way: sharing with someone does not let you see theirs.
  Revoking deletes the row; nothing is kept about a revoked viewer.

### Surfaces

Two views, switched on the page itself (Inflow's manifest has no `views:`,
so the Frame draws no tab row), plus settings:

- **My cycle** (default, `/hub/inflow/moon`) — see below.
- **Circle** (`/hub/inflow/moon/circle`) — the people sharing their phase with
  you, drawn as a ring with each phase's moon name.
- **My cycle** (`mine_view.tsx`), top to bottom: the cycle ring and
  phase; the **day card** (`components/day_card.tsx`: period started or
  ended, bleeding, symptoms, note) for the day picked, today by default;
  the **calendar** (`components/cycle_calendar.tsx`: bleed days filled,
  the expected window outlined, a dot on days with something written)
  which picks that day; **Your cycle so far**
  (`components/cycle_summary.tsx`: cycle, period, next period, and the
  periods logged); and **Shared with**, where a Mate is added with the
  Mate picker.
- **Settings**, below Inflow's own on `/hub/inflow/settings`
  (`features/inflow/settings.tsx` → `SacredMoonSettings`) — what the log says your cycle and
  period lengths are (read only), your viewer allowlist, and a "clear
  everything" action that removes every period and every day. It writes
  to its own tables, not the framework `UserKornerSetting` store.

Frontend: `app/javascript/mastodon/features/klot/` (the page is
`SacredMoon` in `index.tsx`). The **Your sacred moon** button on
`/hub/inflow` (`features/inflow/veil.tsx`) opens it; it is not on the veil in
the feed.

### API

All under `/api/v1/klot` (`config/routes/api.rb`):

- `GET self` — your own state: day of cycle, phase, the lengths and
  whether they are known yet, the next period, and the periods.
- `POST self/logs` — a period started (`started_on`, today if absent).
- `PATCH self/logs/:id` — it ended (`ended_on`; blank reopens it), or a
  date was wrong.
- `DELETE self/logs/:id` — remove a period.
- `GET self/days?from=&to=` and `PUT self/days/:day` — how a day was
  (`flow`, `symptoms`, `note`). A day emptied of all three is deleted.
- `DELETE self/data` — every period and every day.
- `PATCH self/settings` — `cycle_length`, `period_length`. No page sends
  this any more; the values only stand in until the log has its own.
- `GET|POST viewers`, `DELETE viewers/:account_id` — your outbound allowlist.
- `GET circle` — the inbound projection: `{ account_id, name, handle, phase }`
  per sharer, and nothing else.

`Api::V1::Klot::CircleController` **is** the privacy contract. It builds
each row by hand so it cannot return anything below the phase.

### Data

Migration `db/migrate/20260724170000_create_klot_tables.rb`:

- `cycle_profiles` — one per account: `cycle_length` (default 28),
  `period_length` (default 5). A stand-in only, see above.
- `cycle_logs` — one row per period: `account_id`, `started_on`,
  `ended_on` (null while it is going, and on logs from before 2026-10-14).
- `cycle_days` — one row per account per day: `day`, `flow`, `symptoms`
  (array), `note`. Added in
  `20261014090000_add_period_ends_and_days_to_klot.rb`.
- `phase_shares` — `sharer_id`, `viewer_id`, unique per pair.

Every foreign key cascades, so deleting an account removes its periods,
its days and both directions of its shares. Models: `CycleProfile`,
`CycleLog`, `CycleDay`, `PhaseShare`.

Days, symptoms and notes are owner-only, exactly as dates are. The Circle
still receives a phase name and nothing else.

### Rules (Inflow's manifest)

- `federates: false` — local only.
- **No feed projection.** Your sacred moon is body data and refuses to project. That
  refusal is its framework conformance.
- **No subscription.** The per-viewer, revocable `phase_shares` allowlist
  is the right primitive instead.
- No media, no events (`emits: []`, `listens: []`).

### Open

- A day's note is stored as plain text on the server, like the dates.
  The trackers this borrows from (drip) keep everything on the device.
- Day of cycle wraps round once a period is late, as if a new cycle had
  begun unlogged; the summary says "late" but the ring moves on.
- Symptoms are logged but not yet charted or counted across cycles.
- The phase-only check is bespoke to Your sacred moon. It should move onto the shared
  authorization layer if one lands.

## History

Rewritten 2026-10-05 to describe what is built. Earlier designs and notes
(Tomas's Round 1 feedback, the four-strand tabs, the Kosmic Update plan):
`git show 231cca937:docs/spaces/inflow.md`.
