# Map (`map`)

**Manifest:** `config/korners/map.yaml` · **Mount:** `/hub/map` · `enforced: true`

Renamed from **Kompass** to **Map**, its original Kommons-proposal name
(#116969555027300161). `/hub/kompass` redirects to `/hub/map`.

## Purpose

Map lets people **signal presence on their own terms**: where they are,
only if they choose to say, and only to their Mates. It also holds
**treks**, recorded walks, runs and rides that you can share with Mates,
and **Places**, exact spots with an address that anything on Kronk can
Konnect to. Location never federates (`federates: false`).

## Views

The header rotator cycles three faces (manifest `views:`). Frontend is
`app/javascript/mastodon/features/map_v2/`.

- **Map** (`mates`, default, `/hub/map`) — a MapLibre map with your Mates'
  pins, a people strip (a face per pin, your own slot last; tap to
  centre), your upcoming Kalendar events (hosting, going or interested) as
  markers, and Places.
  **Your location** (top left, a round pin button, `location_menu.tsx`)
  holds what Anthemos does on the Map; see Live location. Near me, which
  listed what was closest, was taken off to keep the map to location (Tal,
  2026-11-21).
- **Mates' treks** (`/hub/map/mates-treks`) — treks your Mates published.
- **My treks** (`/hub/map/my-treks`) — your treks, drafts included. Last,
  after your Mates' (Kommons "Treks list of Mates before Mine",
  2026-10-21).

Also: `/hub/map/treks/:id` (a trek's detail page; feed cards link here),
`/hub/map/composer` (what the Map's + opens, in the shared compose-shell
overlay: first **Trek** or **Place**, `map_composer.tsx`, decisions.md
2026-12-22; Trek is the trek composer, Place the Konnect picker's map;
`/hub/map/logger` is a legacy alias for it), and for Places
`/hub/map/places/:id` (a Place's page). The legacy bare
`/hub/map/treks` opens **My treks**.

The basemap is self-hosted OpenStreetMap: a Protomaps `.pmtiles` file in
DO Spaces, drawn in Kronk colours (`basemap.ts`). No third-party map
provider.

### Without WebGL

MapLibre draws with WebGL, and some browsers have it turned off (a hardened
privacy mode, a blocked GPU driver, a remote desktop). Its constructor then
throws "Failed to initialize WebGL". Every map checks `supportsWebGL()`
(`basemap.ts`) first and wraps map creation in try/catch, then falls back:

- **Pin previews** (`<MapPinPreview>`, in feed event cards, event and Place
  pages, profile locations) become a plain box with the place's name, when
  the caller passes `label`, and a "no map" note.
- **The Mates map and a trek's route** show `<MapNeedsWebGL>`, an
  `<EmptyState>` saying the map needs WebGL.
- **The pin picker** shows the same note in the map's place; search and
  "Centre on me" still work, and choosing a result or locating pins that
  spot at once.

Feed korner cards also sit in a `<SilentErrorBoundary>`
(`components/korner_cards.tsx`), so any card that throws drops out of its
post rather than reaching the app-level error page. From Kommons "error
report on login" (https://kronk.info/hub/kommons/p/117504037032494231).

### First Nations Country

The map always shows the **First Nations Country** of Aboriginal and Torres
Strait Islander peoples over Australia, under the pins (Kommons, @mangobee,
2026-10-23; always on, with no switch, @mangobee, 2026-10-30; it was a button
under the zoom buttons that turned it on). It carries no on-map credit
(@mangobee, 2026-10-26: take the credit line away). The search box and the
note that sat under it were taken off the map to calm it (Tal, 2026-11-21);
a Country's card still says the boundaries are approximate.

The Countries are shapes you can tap (Kommons "Interactive Map Build",
@mangobee, 2026-10-26, Option 2): `app/javascript/images/first-nations-countries.geojson`,
fetched when the map opens, drawn as a MapLibre `geojson` source
with a fill in each Country's own colour, thin borders, and the tapped Country
outlined. They are crisp at every zoom and stay on down to street level (the
fill calms as you zoom in).

- **Tap a Country** for its card: "<name> Country", and, when the name is on
  the Country list (`first_nations_countries.ts`), its region, group and other
  spellings; other names written on the same shape; the boundaries note.
- **Pin-drop**: when you place your pin and it lands on a named Country that
  isn't already where your profile says you live, a card at the top asks
  "You're on <name> Country. Add it as where you live?" **Add** saves it as
  your profile's "Living on <name> Country"; **Not now** leaves it
  (`country_prompt.tsx`). It uses the Country of your pin's coarsened point,
  so near a border it can be the neighbour: you're asked, not told.
- **You're on <name> Country**: once zoomed in a little (zoom 5), a line at
  the bottom of the map names the Country under its middle, changing as you
  move; a tap opens its card. A shape with no name takes the first name
  someone added to it.
- **From a profile**: "Born on" and "Living on <name> Country" each link to
  `/hub/map?country=<name>`, which opens that Country.
- **People on a Country**: the card shows faces under "Born here" and
  "Living here", the people whose profile says so by any name the Country
  answers to (`GET /api/v1/map/country_people?names[]=…`, matched as the map
  matches names). Each face opens the profile; it shows no more than the
  profiles do.
- **On everything with a place**: a Mate's pin, a Place (card and page), an
  Event pin and a Trek say the Country they're on ("On Kaurna Country";
  "Through Kaurna and Peramangk Country" for a Trek), each opening it here.
  The server works it out from the point (`Kronk::FirstNationsCountries`,
  from the same shapes): `country: { id, name }` on presence, places and
  events, `countries: [...]` on treks (only with the route). A pin's Country
  comes from its coarsened point, so it says no more than the pin. The shapes
  are approximate, so near a border it can name the neighbour; a coastal town
  just off the traced coast takes the nearest Country within about 15 km; out
  at sea there is none, and a shape with no name yet says nothing.
- **Names** are drawn in Kronk's own type as small markers, each shown only
  when it fits inside its Country at that zoom, and none until zoom 4 (at
  Australia-wide only Mardu fits, and a lone name read as if it were picked;
  @mangobee, 2026-10-26). The basemap has no glyphs.

The shapes were traced from @mangobee's own map (shown with their permission
for education; the original is on the proposal): each colour area taken off
the picture, re-projected from its Lambert conformal conic (standard parallels
−18° and −36°, fitted to 21 towns marked on it, about 4 px off on average)
and simplified as one coverage so neighbours share borders; names read off the
map and matched to the Country list where they can be. Each shape carries
`id`, `name`, `colour`, `also` (other names on the same shape), `label`,
`bbox` and `area`. It is a first pass for @mangobee to check: a few small
coastal Countries (Tiwi, Cobourg, the tip of Cape York) and most of Tasmania
are coarse or unnamed, and some names placed from the sea may be on the wrong
shape. A shape with no name shows "Not named yet". The words printed on the
source map (Simpson Desert, Nullarbor Plain) and a dotted line had been traced
as blocky letter-shaped bits of the Countries beside them; they were taken
off, leaving each Country one shape with no holes, and a name read as only
"Mayi-" was cleared (@mangobee, 2026-10-30).

**The open list of names.** Country names are still being found, so the list
stays open (@mangobee, 2026-10-30): `map_country_names` (`MapCountryName`,
`/api/v1/map/country_names`).

- Every name typed on a profile, born on or living on, joins it as soon as it
  is saved.
- On a Country's card anyone can **Add another name**, which ties that name to
  the shape. The card shows the added names as chips, each saying who added
  it; `?country=<name>` finds a Country by them, and the profile
  fields suggest them.
- Only a steward (admin or moderator; @mangobee and Tal) takes a name off,
  with the × on its chip. A name taken off stays off: typing it again doesn't
  bring it back.

Names match whatever their case, accents, ŋ, spacing or punctuation, so
"Yolngu" and "Yolŋu" are one name. Adding a name already on the list (typed on
a profile, say) gives it the Country; one already given a Country keeps it.

## Presence

You place a pin by searching for a place (`GET /api/v1/map/geocode`, a
server-side Nominatim proxy so your IP doesn't reach a third party; results
cached 24h). You can add a short note (60 characters, "Travelling China").

**Where it opens.** On your own pin, at about a region's zoom, so nearby
Mates show around you (Tal, 2026-11-20). With no pin of your own it fits
your Mates' pins, and with none of those either, Australia. A link that
opens the map somewhere (`?lat=&lng=`, `?live=`, `?map_place=`, `?event=`)
wins.

You are the last face in the Mates list (Tal, 2026-10-17; it was the first,
and the Ж menu had an **Edit location** moon too, now gone). Before you have
a pin it is the pin icon, **Put me on the map**. Once you have one it is your
avatar, which centres the map on you, with two small badges: the pencil,
**Move my pin**, which opens the same search starting from the note you
already have, and ×, **Remove me from the map**. That slot is the one way to
place or move your pin: your pin's card had a **Change location** button for
a day, removed as a duplicate (Tal, 2026-10-12).

**Asking someone to update.** A Mate's pin card has **Out of date? Ask for an
update** (Tal, 2026-10-12). It sends them a Nudges notification with your
name, "Ana thinks your pin on the Map is out of date", which opens the Map
with the place search up (`/hub/map?place=1`). Once a week per person, held
as a Redis key with a seven-day life (`POST
/api/v1/map/presence/:account_id/challenge`, event `map.pin.challenged`). It
only works on a pin you can already see.

**On the Map's tile.** The Map's number (its Hub tile and the side nav)
counts a Mate putting their pin on the map or moving it since you last
opened the Map, alongside new trek posts (Kommons "Notifications on location
updates", 2026-10-27). Only pins you could see count, the same rule as the
map itself (Mates, shared with Mates); a note edit doesn't, since it leaves
`placed_at` alone. Opening the Map clears it. `MapStream` in
`lib/kronk/korner_content_streams.rb`; the badge is the shared one
(`hub.md`, Updates). No nudge and no push.

The privacy rules:

- **The raw point is never stored.** `PresenceState.place!` coarsens it
  first with `Kronk::GeoCoarsen` (`app/lib/kronk/geo_coarsen.rb`): round
  to a grid, then add jitter seeded by the account, so the pin is stable
  but not the exact spot. Tiers are `hood` (~600 m fuzz) and `city`
  (~6 km). The UI always sends `city`. An `exact` tier is deliberately
  absent until there's a home anchor to keep "exact" away from home.
- **Mates only.** `GET /api/v1/map/presence` returns pins with
  `share_scope: friends` from your Mates (mutual follows), nobody else.
  The controller builds each row by hand so it can't leak more than the
  coarsened point.
- **One pin per account, until you remove it.** Placing again replaces it.
  Pins don't auto-expire; `expires_at` is set a century out as a backstop.
  `placed_at` only moves when the coordinate changes, so "Here since June"
  survives a note edit.
- **Remove is a hard delete** (`DELETE /api/v1/map/presence`). No history
  table.

Model: `PresenceState` (`presence_states`, one row per account, cascades
with the account).

## Live location

Exact, live location from Anthemos, the phone app (decisions.md,
2026-11-18). A pin is blurred and lasts until you remove it. A live share is
exact, goes only to the Mates you name, and ends by itself, a day at most.
Only a linked Anthemos phone can start one ("share my location with Ana for
an hour"), so the Kronk website shows them and hands the start over.

- **Linking a phone.** Anthemos signs in with Kronk (OAuth), makes a P-256
  key in the phone's keystore, and sends the public half with a signature
  over `anthemos-link-v1`, the account id and the key, proving it holds it
  (`POST /api/v1/anthemos/links`, `AnthemosLink`). Up to ten phones per
  account.
- **Your location button.** Everything Anthemos does on the Map is under one
  round pin button, top left (`location_menu.tsx`), shown only once a phone
  is linked (`GET /api/v1/anthemos/links`); nowhere else on Kronk offers it.
  It opens **Share** (live location with a Mate), **Update** (your pin, to
  where the phone is) and the shares running now, each with **Stop**. While
  one runs the button carries the live faces' breathing dot. Kronk itself
  never reads the phone's position: on Android, Share (after picking a Mate)
  and Update are asks to Anthemos (below), and the menu stays open saying
  "Waiting for Anthemos on your phone" until the phone answers, then what it
  did. With no Anthemos there the link falls back to
  `/hub/map?anthemos=missing`, which says the app is needed and links its
  download. On a computer, Share and Update say it comes from Anthemos on
  your phone.
- **Asks from Kronk.** How the website gets Anthemos to do something, for
  location now and other things later (Tal, 2026-11-22). Kronk makes the
  ask (`POST /api/v1/anthemos/asks`, `AnthemosAsk`: a kind, what it carries,
  a random token, five minutes to live) and opens Anthemos with only the
  token (`anthemos://kronk/ask?id=<token>&server=<host>&for=<acct>`, package
  `com.anthemos.app.two`, via `useAnthemosAsk`). Anthemos reads the ask with
  its own sign-in (`GET /api/v1/anthemos/asks/:token`). An ask belongs to the
  account that made it, so a phone signed in to another account gets
  nothing, and Anthemos says which account the ask was for and which one it
  is connected as. It shows the ask as a card, "From Kronk, @you", with
  Allow and Not now: a tap, not a spoken yes. On Allow it does the thing,
  then answers, signed over `anthemos-answer-v1`, the token, its link id,
  the outcome (`done`, `declined` or `failed`) and a short result, each as
  sent (`POST /api/v1/anthemos/asks/:token/answer`). An ask is answered once;
  the website watches it for the answer. Kinds: `location.update` and
  `location.share` (carries `to`, a Mate). A new kind is an entry in
  `AnthemosAsk::PAYLOAD` and a handler in Anthemos. Things asked of
  Anthemos by voice are still confirmed by voice.
- **Updating from Anthemos.** Update, or "update my location on Kronk" said
  to Anthemos, places your pin like Place me (`POST /api/v1/map/presence`,
  city precision, keeping who sees it and its note) from where the phone is.
  The phone sends no name, so Kronk names the pin for its town and country
  (`Kronk::Geocoder.reverse`, Nominatim, cached by the point to about a
  kilometre).
- **Starting.** The phone signs the permission: `anthemos-share-v1`, its link
  id, the Mates' account ids (sorted, comma-joined) and the end time
  (`POST /api/v1/map/live`, `LiveShare`). Kronk checks the signature, that
  everyone named is a Mate (twenty at most) and that the end is within a
  day. Each Mate named gets a nudge, "Tal is sharing their live location
  with you", which opens the Map on them (`map.live.started`, `?live=`).
- **Points.** The phone sends one about every minute, signed over
  `anthemos-live-v1`, the share id, latitude, longitude, accuracy and time,
  each exactly as sent (`PUT /api/v1/map/live/:id/point`). Kronk refuses a
  point that isn't signed by that phone, is dated more than ten minutes from
  now, or is older than the last one. It keeps only the latest, in Redis
  (`map:live:<id>`), expiring with the share. No trail is kept.
- **Seeing it.** `GET /api/v1/map/live` returns the live Mates sharing with
  you and their latest point, still Mates-gated in case one has unmated
  since. The Map draws each as a face in a ring (`live_layer.tsx`), at any
  zoom: the close-zoom hiding is for blurred pins, and this was shared on
  purpose. Its card: the name, Live, when it was updated and how accurate it
  is, when it ends, and "From Anthemos, signed by their phone", linking to
  anthemos.org.
- **Stopping.** From the phone, or Stop under the location button
  (`DELETE /api/v1/map/live/:id`). Unlinking the phone in Connected apps
  (`/hub/kollection/settings`, linked from Account & Security) stops all of
  its shares. Both delete the point at once.

For now the server reads the point as it passes. The next step is to
encrypt it to viewers who use Anthemos too, so Kronk only carries it.

## Treks

A trek is a recorded activity: run, walk, hike, swim, ride, paddle or
motorbike (which shows speed, not pace). You
log one by hand or import a GPX/TCX file. The file is parsed in the
browser (`gpx.ts`); only `[lng, lat]` points and distance, time and climb
are sent. Heart rate, cadence, power and device fields are never read.

- **When it happened.** `recorded_at` is the day of the trek, not the day
  it was logged. The composer has a date field, filled from the GPS file's
  first timestamp when it has one, and the feed card and trek page show it.
  A future date is stored as now. It does not move the post on the timeline.
- **Route trimming.** `Kronk::RoutePrivacy.trim` drops the points within
  250 m of the start and end (usually home) and downsamples to at most 500
  points before storage. The full distance is kept as a stat.
- **Draft, then publish.** A trek starts as a private draft.
  `POST /api/v1/map/treks/:id/publish` posts a timeline Status at the
  reach you pick (`public`, `orbit`, `mates` or `self_only`; default
  `mates`) and links it via `status_id`. `unpublish` deletes that Status
  and returns the trek to draft.
- **Froth and comments** are a Favourite and replies on that Status, shown
  on the trek page with the shared reactions bar and reply thread
  (`StatusEngagement`), as on every other space.
- **Feed card.** `StatusTrekCard` (`source_korner == 'map'`), linking to
  `/hub/map/treks/<id>`.
- **Who sees what.** `Trek.feed_for(viewer)` is your own treks plus
  published treks by your Mates.

Model: `Trek` (`treks`).

## Places

A Place is an exact spot with a name and an address: a venue, a park, a
workshop. It is **Map's linkable record**: a location is a Konnection to a
Place, not a field on each space's record (decisions.md, 2026-10-23).
Model: `MapPlace` (`map_places`: `name` up to 120, `address`, `latitude`
and `longitude` as exact decimals, `account_id` of its maker).

- **A Place is seen by its Kustodians, and by whoever can see something a
  Kustodian Konnected it to** (`MapPlace#visible_to?`, Tal 2026-10-23;
  decisions.md 2026-10-27 and 2026-12-22). It has no audience of its own:
  a Place linked from a Mates-only party is seen by that party's Mates,
  one linked from a public event by every member, and one with no such
  link by its Kustodians alone. A link someone who isn't a Kustodian makes
  to it never widens it. A Place whose Kustodians are all suspended or gone
  is seen by nobody else; while one is still here it stays as it was.
  "Can see" is the linked record's own rule
  (`Kronk::KornerRecords.visible?`). One you can't see answers
  404 everywhere (its page, `GET /places/:id`, the map, the Konnect
  picker), so a guessed id says nothing. It says where something is, never
  who is there: presence (people's pins) is separate, Mates-only and
  coarsened, and never takes part in Konnecting.
- **Kustodians look after it** (Kommons "Sites", decisions.md 2026-12-22;
  `map_place_kustodians`, `MapPlaceKustodian`): they edit and delete it and
  decide what it links out to (`KornerRecords::LOOKED_AFTER_BY`). Its maker
  is the first (every Place made before 2026-12-22 got its maker in the
  migration). A Kustodian **invites** a Mate, or someone who can already
  see the Place; the invite is a Nudge (`map.place.kustodian_invited`,
  directed, "See the place", opening its card on the Map), the invitee sees
  the Place to say yes on its page, and
  looks after it once they **accept**. Anyone **steps down** or turns an
  invite down themselves, except the last Kustodian, who invites someone
  to hand over to first; a Kustodian takes back an invite not yet taken up.
  Nobody takes another Kustodian off. Open invites show only to Kustodians
  and the invitee. Anyone who can see a Place can Konnect their own record
  to it; that doesn't widen who sees the Place, and doesn't make it the
  record's location (below). Deleting the maker's account deletes their
  Places and their Konnections (`DeleteAccountService`), except a Place
  another Kustodian still looks after, which stays theirs.
- **How lists check it.** Who sees a linked event or album has no SQL
  form, so a list reads Places the viewer looks after or that have a
  Konnection one of its Kustodians made (`made_or_konnected`, at most 1000 rows, after the box
  or search narrows them), loads those Konnections in one query and their
  other ends in one per korner (`MapPlace.preload_konnections`), and
  checks each in Ruby (`MapPlace.visible_among`). The Konnect picker does the
  same through `KornerRecords::FOUND_BY`.
- **Konnecting.** `map.yaml`'s primary resource is `map_places` (`path:
/hub/map/places/:id`), with `attaches:`/`accepts:` links to and from
  anything, so `KornerRegistry.model_for('map')` is `MapPlace` and every
  `map/<id>` attachment end is a Place. Presence and treks are listed
  resources but never primary, so they never resolve as one. The Konnect
  picker finds Places by name or address and shows the address under the
  name.
- **On the Map.** A Places layer (`place_layer.tsx`) draws the Places in
  view as pin glyphs, reloading as the map moves. Tapping one opens a card
  with its address and what's Konnected to it (both ways), and an **Open
  place** pill to its page. `/hub/map?map_place=<id>` flies to a Place and opens its card
  (not `?place=`, which opens your own pin's search: `?place=1`).
- **Its page** (`place_page.tsx`) is a `<KornerDetail>`: the pin as hero
  (`<MapPinPreview>`), the address, who added it, See on the map, Delete
  for its maker, and the Konnected block.
- **Making one**: from the Map's +, **Place** (Tal, 2026-12-22, reversing
  2026-11-23's "no New place", since a Place is now where a Site and an
  event's pin stand), which opens the Konnect picker's map in its making
  mode (`<KonnectMap making>`): the search only takes the map to an area
  (searching "Queenstown" goes to Queenstown, nothing is pinned or filled
  in), no existing Places are offered, and the crosshair appears only once
  you tap the spot (or Centre on me); after that, dragging moves it. Then
  a name (and an address, if you like) and **Add place** make it and open
  its page. Or a Place is made where a record's location is chosen, in
  the Konnect picker, whose search lists the Places you can see first; so
  does a Wachuneed booking's from and to.
- **A Place, from a composer.** Composers have no location fields
  (decisions.md, 2026-10-23, "Location fields become Konnect → Map"). In
  a composer's Konnect picker, picking Map opens the map at once
  (`components/konnect_map.tsx` on `<MapPinPicker>`), search box focused.
  Existing Places are listed above the search results (before typing too)
  and picked as they are. Otherwise a search result, a tap or "Centre on
  me" drops the pin, and the Name and Address under the map (filled from a
  search result, typed by hand where OpenStreetMap doesn't know the
  street) make the Place at once with **Add place** and pick it; the
  record links to it when it posts. It needs an address or a pin. Escape
  or Cancel closes the map back to the spaces.
- **Where a record is.** Whatever reads a location falls back to the
  record's Konnected Place when its own old fields are empty
  (`Kronk::RecordPlace`; own fields still win, for older records and the
  Android app): an event's `location_name` (the Place's name) and
  `location_url` (an OpenStreetMap link to its point), a kar's `location`
  (`{ lat, lng, label }`), a listing's `location`, and the event pins
  below. Only the record's owner's own Place counts, and only through a
  link they made, either way round; the oldest wins. Someone else's Place
  Konnected to the record shows in its Konnected section but isn't its
  location: the Place is read live, so its maker could otherwise move the
  record by editing theirs (decisions.md, 2026-10-27). Lists read the Places in two queries
  (`Kronk::RecordPlace.preload`); an event inside a status reads its own
  when it has no location.
- **Pins moved over.** Migration `20261023140100` gave every pinned event
  (`location_url` an OpenStreetMap pin) and every kar with coordinates a
  Place and a link to it, whatever its reach: the Place is seen by whoever
  sees the record. One owner's records with the same name at the same spot
  share a Place; different owners' never do. The old columns stay.

API, all under `/api/v1/map/places`: `GET` (with `bbox=<west>,<south>,
<east>,<north>`, or `near=<lat>,<lng>` and `radius_km`, and `q` for name or
address), `GET /:id`, `POST` (`name`, `address`, `latitude`, `longitude`;
or `name` and `address` alone), `PATCH` and `DELETE` (its Kustodians).
Kustodians: `GET /:id/kustodians`, `POST /:id/kustodians` (`account_id`,
invite), `POST /:id/kustodians/accept`, `DELETE /:id/kustodians/:account_id`
(step down, turn down, or take back an invite).

## Events

The Map shows only your events: the ones you host, and the ones you're
going to or interested in (decisions.md, 2026-10-27). Other events you could
see stay in Kalendar. `GET /api/v1/map/events` returns those of them that are
upcoming, that you're still allowed to see, and that its host has Konnected to
a Place of theirs (pinned at the Place, with its name). **An event is on the
Map only through a Place** (Tal, 2026-12-22: it "can't be on the map without
being tied to a Place"): its own old `location_url` no longer makes or moves a
pin, the API no longer takes a new one (it can still be cleared), and
migration `20261222140000` gave every event still pinned that way a Place of
its host's, with its host as Kustodian. The event page's location link goes to
`/hub/map?event=<slug>`, which focuses that event; the Map asks for
`?event=<slug>` too, so that one event gets its pin even when you haven't
answered it, if you may see it.

**One marker per spot** (Tal, 2026-11-23: "Why is there two indicators?").
An event pinned at its Place used to draw twice: the Places layer drew the
Place's pin glyph and the events layer an event tile underneath, at the
same point. Now an event pin says which Place it stands on (`place`: `id`,
`name`, `address`, `url`, only when the pin comes from the Place), the
events at one Place, or at one point, are a single marker, and that Place
draws no pin of its own (`EventLayer` hands the ids to `PlaceLayer`). The
marker is the Kalendar spiral (the korner's own icon, from its manifest),
white on an accent disc with a ring and a point at the spot, and a "+N"
chip when more events share it (Tal, 2026-11-23, in place of a date
badge); the ring keeps it clear on any Country's colour in either theme.
A Mate is a face and a plain Place is a pin glyph. Tapping it opens one card: each
event (date, what, when, and an **Open in Kalendar** pill), then where
they are: the Place's name, which is the link to its page, its address and
Country, or the event's own place name (Tal, 2026-11-23: no separate "Open
place", and actions are the kit's pill, not a text link with an arrow).

**What's on.** An event stays on the map while it is happening (started and
not yet ended; one with no end time counts as on for three hours), and its pin
shows when (on the spot's marker, the busiest of its events): happening now, it glows and slowly breathes; starting within the
next week, it glows softly; later ones are plain (`whatsOn` in
`event_layer.tsx`; still, without the breathing, with reduced motion).

## What the map shows

A cog in the Map's top-left corner, beside your location button, opens
**Show on the map**: a box each for **Mates**, **Live locations**,
**Events** and **Places**, all on to begin with (Tal, 2026-11-23: "choose
what you see on the map … checkboxes … hidden under a button next to the
pin button … a settings cog"; `map_show.tsx`). Each viewer's choice stays
in their browser (`localStorage`, `kronk.map.show`); where storage is
blocked it lasts the visit.

- **Mates** off hides the Mates' pins, their circles and the off-map
  compass. The Mates list down the side stays: it is
  where your own pin is set, and picking someone from it shows Mates again
  so the tap lands on them.
- **Events** off hides the event markers, and a Place an event stood on
  draws its own pin again (when Places are on).
- A link that opens something on the Map (`?event=`, `?map_place=`,
  `?live=`) switches its layer back on, so it never lands on nothing.
- **First Nations Country** has no box: it is always on, with no switch
  (@mangobee, 2026-10-30, above). Treks are their own view, not a layer.

All under `/api/v1/map` (`config/routes/api.rb`): `presence` (index,
create, destroy), `presence/self`, `geocode`, `treks` (index, show,
create, destroy, publish, unpublish), `events`, `places` (index, show,
create, update, destroy), `country_names` (index, create, destroy), `live`
(index, create, destroy), `live/mine`, `live/:id/point`. Linked Anthemos
phones are under `/api/v1/anthemos/links` (index, create, destroy).

## Open

- **The old location columns stay.** `events.location_name` /
  `location_url`, `kars.location_*` and `listings.location` are read first
  and still written by the Android app; they go once it stops. An event
  with both a pin of its own and a Place shows the pin.
- **No editing a Place in the app yet.** `PATCH` exists; the page only
  offers Delete.

- **Manifest settings are unused.** `default_share_scope` and
  `auto_expire_minutes` are declared but nothing reads them. Pins default
  to Mates and never expire.
- **Unused share scopes.** `PresenceState` still has `groups` (meant for
  Krew) and `kommunity` (whole instance) in its enum. Neither is offered
  or shown; presence is Mates-only by decision.
- **The `hood` tier** exists server-side but the UI never offers it.
- **`/hub/map?lat=&lng=`** — Karporn links here with coordinates, but Map
  only reads `?event=`.
- **Leftover prototype.** `public/map-preview.html` is no longer loaded by
  the app.

## History

Rewritten 2026-10-05 to describe what is built. The earlier doc described
an iframe prototype with no backend. Earlier designs and notes:
`git show 231cca937:docs/spaces/map.md`.
