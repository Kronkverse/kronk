# Karporn (`karporn`)

**Manifest:** `config/korners/karporn.yaml` · **Mount:** `/hub/karporn` · `enforced: true`

## Purpose

Karporn is a house for **photos of cars**. Same Albutts / Art shape (single-author + photos-per-post) with vehicle-specific metadata (year, make, model) and an optional map-location tag. The point is a simple, focused surface for the "look at this thing I saw / owned / drove" moment — a status post is the wrong shape (the year/make/model wants to be structured; the location wants to be pinnable).

Deliberately narrow: this korner is for photos of cars, not car reviews, not classified sales, not motorsport livestreams. Those are different shapes.

## What a Kar is

- **Title** — required, up to 240 chars. Free-form so the author can pick the framing ("Pinstripe on a '68 Camaro", "Sunday morning at Goodwood").
- **Description** — optional, up to 4000 chars. Plain text.
- **Year** — required integer. Validated `1885..(Time.current.year + 2)` (Benz Patent-Motorwagen was 1885; +2 gives headroom for MY-tagged concept cars posted before the model year turns over).
- **Make** — required string, up to 120 chars. Free-form.
- **Model** — required string, up to 120 chars. Free-form.
- **Photos** — zero or more, ordered by `position`; first photo becomes the cover unless overridden. Same shape as `ArtPiecePhoto` — captions on the row, no per-photo Status backing.
- **Location** — optional: a Konnection to a Map Place (decisions.md, 2026-10-23, "Location fields become Konnect → Map"). The composer has no location field; Konnect → Map picks a Place or makes a new one. The serializers read the kar's own old fields first, and the Place (`{ lat, lng, label: <its name> }`) when they are empty. The old fields, still written by the Android app:
  - `location_lat` (decimal 9,6) — nullable
  - `location_lng` (decimal 9,6) — nullable
  - `location_label` (string 240) — nullable, human-readable ("Nürburgring", "Route 66 outside Kingman")

  Lat/lng have to arrive together; a bare lat or lng without its pair is rejected by the model's `location_coords_are_paired` validator. The label can stand alone (just a place name, no pin).

- **Visibility** — `public / orbit / mates / self_only`, plus any Krews it is for (`krew_ids`, the same as an album's): a member of one sees it whatever its tier, and each is a Konnection to the Krew (`record_krews`, `Kronk::KrewAudience`, decisions.md 2026-10-25). On a gated tier it can also be for, or kept from, people by name (`audience_grant_ids` / `audience_exclude_ids`, `record_people`, `Kronk::PeopleAudience`, decisions.md 2026-11-19), as a post can.

## Location UX

No location block in the composer: where the car was is its Konnected Place, from the Konnect row (Map in the picker opens the map: an existing Place, or a pin with a name and an address). The label is what shows on the feed card; the coordinates power the "Open in Map" link on the viewer.

## Where you see Karporn

- **`/hub/karporn` directory** — a grid of kar cards (cover + title + "year make model" + photo count · optional location label). Rotator faces: **All / Mine / Mates'**.
- **`/hub/karporn/:name` viewer** (by name, `Kronk::NamedLink`: `/hub/karporn/the-ute`, and an old number still opens it) — title + meta row (`year make model` · photo count · visibility) + optional location chip with an "Open in Map" link when coords are set + owner attribution + cover + photo grid + description. The owner gets **Edit car** in the Ж menu, which opens the create composer in edit mode (title, description, year/make/model; no photo picker; reach is shown but locked while editing). **Delete post** sits at the foot of that form, not on the page.
- **Home feed** — one card per kar lifetime. `StatusKarpornCard` renders cover + title + `year make model` + photo count + optional location label.

## Composer

`KarComposer`, opened via the Ж bubble → **Post a car**, or by navigating to `/hub/karporn/composer`. Field order (top to bottom):

1. **Title** (input).
2. **Description** (textarea).
3. **Year / Make / Model** — a three-column meta row: year (`<input type="number">` with min/max/step), make, model. Year defaults to `new Date().getFullYear()`.
4. **Add photos** — file picker (multiple, `image/*`), thumbnails with per-tile remove.
5. **Reach** — `<ReachDropdown>` in the compose-shell header slot.

On submit: `POST /api/v1/karporn/kars`, then serial `POST /api/v1/media` → `POST /api/v1/karporn/kars/:id/photos` per photo. Same first-photo-is-cover ordering as Art.

## Feed projection

- `Karporn::PublishKar` mints one Status per kar on create, stamped `source_korner='karporn'`.
- Registered via `korner_cards.tsx` as `{ slug: 'karporn', assocField: 'kar' }`.
- `StatusSerializer` has_one `:kar` with a `kar_visible_to_viewer?` gate.
- The summary serializer only carries `location_label` (not coords) — the feed card doesn't need to plot a pin. The full `{ lat, lng, label }` shape is on the detail response.

## Data

Migration `db/migrate/20260911140000_create_karporn.rb`.

- `kars` — `title / description / year (int) / make / model / location_lat (decimal) / location_lng (decimal) / location_label / owner_id / cover_media_attachment_id / visibility / status_id / timestamps`. Indexed on `(make, model)` for future filtering ("show me every Alfa Romeo").
- `kar_photos` — `kar_id / media_attachment_id / caption / position / timestamps`.
- `Status.has_one :kar`; `Account.has_many :owned_kars`.

## Nodes

- `karporn.index` — `/hub/karporn`, `lifecycle: live`, SPA.

## Cross-korner connections

- `accepts: [{ from: '*', kind: link }]`. No inbound spawns.
- The location chip on the viewer links to `/hub/map?lat=<lat>&lng=<lng>`. Map does not read those parameters yet (it only reads `?event=`), so the link opens the default Map view (see Open).

## Open

- **Map doesn't honour the link.** `/hub/map?lat=&lng=` should drop a pin at those coordinates; today it ignores them.
- **Make / model autocomplete** — free-text today, so "Porsche" and "porsche" and "porsche " are three different filters if we ever add filtering. If make/model filtering becomes real, either normalise on write or seed a curated list.
- **Cross-post to Albutts** — a Karporn post is also a photo album at its core. Should there be a "post this to Albutts too" affordance? Probably not — Albutts is multi-contributor; Karporn is single-author. Cross-linking via `korner_attachments` is the cheap answer.
- **Changing reach after posting** — the API accepts it but doesn't re-scope the item's feed post, so the edit form locks it.

## Related

- [`../korners/korner_standard.md`](../korners/korner_standard.md).
- [`../korners/adding_a_korner.md`](../korners/adding_a_korner.md).
- [`art.md`](art.md) — the shape Karporn cribs from.
- [`map.md`](map.md) — Places, which a kar's location is a Konnection to.

## History

Rewritten 2026-10-05 to describe what is built. Earlier version:
`git show 231cca937:docs/spaces/karporn.md`.
