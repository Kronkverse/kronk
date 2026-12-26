# Krew

**Manifest:** `config/korners/krew.yaml` (slug `krew`) · **Mount:** `/hub/krew`
· **Model:** `Krew`

A Krew is a named group of people you can post to. It scopes an audience: you
post to the Mayhem Krew and Mayhem's members see it, in their own Home feed.
This doc describes how Krews work today. Why they are shaped this way is in
[`groups.md`](groups.md). Earlier designs are in git history (see
[History](#history)).

## Posting to a Krew

Krew is a **separate axis from reach**, not a rung on the reach ladder
(decisions.md, "Krew is an orthogonal axis"). A post has one reach tier and,
separately, any number of Krews. Its audience is the tier's audience plus the
members of those Krews. See [`feed.md`](feed.md) for the full audience rules.

- **Storage:** `statuses_krews` for posts. Some korners keep their own link:
  `album_krews` (Albutts) and `moments.krew_id` (Moments, one Krew). Kalendar
  events pass `krew_ids` to the event's backing post.
- **Composers** offer Krews through the shared reach dropdown
  (`components/reach_dropdown.tsx`, `krew_multi_select.tsx`,
  `hooks/useAvailableKrews.ts`).
- **Fan-out:** `FanOutOnWriteService#deliver_to_krew_members!` pushes the post
  to members alongside whatever the tier reaches.
- **Reading:** `REST::StatusSerializer#krews` returns `{id, slug, name}` for
  each target. `components/status_krew_badge.tsx` shows one tappable chip per
  Krew in the post header, linking to the Krew page.
- `POST /api/v1/krews/:id/statuses` posts straight into one Krew (members only).

### Linking

An album or event made earlier, or outside the Krew, can be linked to it
afterwards (Kommons "Link Existing Albums (and more)", 2026-10-17). On the
Krew page that is **Konnect** (the Kalendar picker offers past events a tap
away), and **Diskonnect** on its card takes it back out. The Albums and
Events lists the tiles open are lists only; their own "Link one of your …"
pickers and Unlink buttons went on 2026-10-27 (decisions.md, "Konnect
only: leftovers removed"). `GET /api/v1/events?filter=mine&when=upcoming`
or `when=past` still serves the picker; plain `filter=mine` is every event
you made.

- Albums: `POST/DELETE /api/v1/albutts/albums/:album_id/krews` adds the
  Krew to `album_krews`. Owner only, and only a Krew they're in.
- Events: `POST /api/v1/events/:event_id/krews` adds it to the event's
  post: the event's maker only, and only a Krew they're in. Invite-only
  events can't be linked; they stay for their invitees. Either end can
  unlink (decisions.md, 2026-10-21), so the `DELETE` takes the maker or
  **anyone in the Krew**, and Diskonnect shows to them all.
- **Posts follow.** A Krew on a post is set when the post is made, so
  `Kronk::StatusKrews` adds the Krew to the posts the album already has
  (the album post and each photo's), or the event's, and takes it off on
  unlink. Changing an album's Krews in its edit form does the same.
- The Krew page lists its albums (`GET /api/v1/albutts/albums?krew_id=`)
  when Albutts is one of its spaces, and its events, coming up and
  **Earlier** (`GET /api/v1/events?krew_id=&filter=past`), when Kalendar is.
- **Its works are spaces too** (the Konnect grid, decisions.md
  2026-11-08): a Krew turns on a **Gallery** (Art), **Films** (Cinema),
  **Music** (Booth) or **Kronikles**, from Konnect (picking the
  korner turns it on, `TURN_ON_SPACES` in `krew_detail.tsx`) or Krew
  settings (`KrewKorner::KORNERS`, `KREW_PAGE_SPACES`). Each is its own
  section (`components/space_shelf.tsx`): what of that korner is Konnected
  to the Krew as a row of cards, then **New** as the last card: the
  korner's composer with `?konnect=krew:<id>`, which also offers **Add
  existing** (the Konnect picker kept to that korner) in a strip under its
  header (`ComposeShell`, `konnect.source`). Albums and Events are the
  same.
- **An emergence's Krew shares its events** (`Kronk::EventLinks`). Linking
  an event to the Krew links it to the Krew's FreeTheDream emergence too,
  and an event attached to the emergence (or one of its gangs) by its maker
  is added to the Krew's audience. Unlinking from either takes it off both.
- **A link is a link, however it's made** (decisions.md, 2026-10-22). Each
  of these keeps a korner attachment between the record and the Krew, so
  both show it in their **Konnected** blocks: the Konnect picker from the
  album, the event or the Krew (either direction
  works the same), the Krews picked in an album's or event's composer, and
  a Krew album (`albums.krew_id`), which stays linked to its own Krew and
  can't be unlinked from it. `Kronk::AttachmentEffects` turns a link into
  the audience (`Kronk::AlbumLinks`, `Kronk::EventLinks`) and an unlink
  back out of it. The audience only widens when the record's owner links
  it and is in the Krew; a link anyone else makes stays a link.
- **One place on the page.** The Krew page has one section of tiles,
  **Spaces**: its Albutts and Kalendar tiles, a tile for its projekts, its
  chat and its Kuddle (each scrolls to its section), then whatever else it's
  Konnected to (an art piece, a proposal…), then **Konnect**, which opens
  the Konnect picker straight away. There is no separate Add a space:
  Konnecting or making an album or event turns that space on, and Krew
  settings still turns spaces on and off (decisions.md, 2026-10-25). Pick
  a space there whose composer Konnects what it makes (its manifest says
  `konnect: { make: true }`: Albutts, Kalendar, Huddle, Art…) and the
  picker also offers **New …**, which opens that composer
  with `?konnect=krew:<id>`, so what it makes is Konnected to the Krew; a
  new album or event is the Krew's own (decisions.md, 2026-10-23). Albums
  and events stay in their tiles and aren't repeated as Konnected tiles
  (`excludeSlugs`). The Krew's projekts (FreeTheDream) aren't Konnected
  tiles here either: they have their own **Projekts** section (see The
  surfaces), which the Projekts tile scrolls to. A
  projekt lives in one Krew, a Krew can hold several, and everyone in the
  Krew is in each (docs/spaces/freethedream.md, The Krew).

## Joining

`Krew#access` has four values (`Krew::ACCESS_LEVELS`):

| Access              | Listed in Discover | Who can join                                             |
| ------------------- | ------------------ | -------------------------------------------------------- |
| `open`              | yes                | anyone, one tap                                          |
| `approval`          | yes                | anyone who asks, once a member lets them in              |
| `requirement_gated` | yes                | anyone who meets every `KrewRequirement` (they're ANDed) |
| `invite_only`       | no                 | someone invited, or holding the invite link              |

- **Asking to join** (`approval`, shown as "Ask to join"). `POST :id/join`
  leaves a `KrewJoinRequest` instead of a membership and nudges every member
  (`krews.join.requested`). **Any member** can accept or decline, not only
  the seeder (decisions.md, 2026-10-13). Accepting makes the person a member
  and nudges them (`krews.join.accepted`); declining is silent. Either way
  the request row is deleted, and the asker can take it back themselves.
  Getting in another way (an invite, the link) clears a waiting request.
- **Inviting into an existing Krew.** Any member can invite from the Krew
  page ("Invite people"), and can pick anyone on Kronk.
  `POST :id/invites` sends each person the same pending request in the
  Krew's Nudges chat that Gather a Krew sends. It skips people already in
  and anyone who has blocked the inviter, and takes at most 40 at a time.
- **The invite link** (`/hub/krew/<slug>?k=<invite_token>`) joins directly,
  whatever the access. The Krew page passes `k` along with Join.

- **Requirements** (`KrewRequirement::KINDS`): `attending_event` (an RSVP of
  "going" to a Kalendar event), `located_in` (a declared region), and
  `vouched_by_member` (provisional; always unmet until Anthemos vouching
  exists). Checked in `Api::V1::KrewsController#requirements_satisfied?`.
  The event is picked by searching Kalendar (`<EventSearch>`, the Konnect
  picker's search: upcoming first, past a tap away) in Gather a Krew and in
  Settings, never typed as an id. The requirement JSON carries the event's
  title and start only for a viewer who can see the event; anyone else
  reads "An event".
- **Invite token:** created with any non-open Krew (and when an open Krew
  stops being open), rotated by `POST /api/v1/krews/:id/regenerate_invite`,
  which kills old links.
- **Inviting people at creation:** each chosen person gets a pending request in
  the Krew's Nudges chat (`Nudges::Conversation.invite_to_krew!`). Nobody is
  added without accepting.
- **Leaving** is free and immediate. When the last member leaves, the Krew
  archives itself (`Krew#leave!`, from the Krew or its chat). Deleting an
  account leaves its Krews the same way, and drops its join requests
  (`DeleteAccountService#leave_krews!`).
- `KrewMembership#source` records how someone joined: `direct`, `invite`, or
  `rsvp_auto` (nothing writes `rsvp_auto` yet; see [Open](#open)).

There is no member removal. Nobody can kick anyone. Disruption is handled
with Kronk's account-level block and report.

## Nobody owns a Krew

Any member can edit the name, description, image and access, add or remove
requirements and attached spaces, and see and rotate the invite link
(decisions.md, 2026-10-17). Only someone who is a Krew's **only member** can
archive it (`Krew#sole_member?`; `archived_at`). An archived Krew drops out of
Discover, of its member's own Krews (`scope=mine` and `all`), of the composer
Krew pickers and of Konnect search (`Krew.active`); its page still opens by
link, marked archived. The slug is fixed at creation.

The creator is still recorded as the seeder (`seeded_by_account_id`, plus a
`seeder` membership row), but it no longer gives them anything extra.
`viewer_role` (`REST::KrewSerializer`) is `seeder` or `member` only while
the viewer is in the Krew; a seeder who left gets `null` like anyone
outside, since the client reads any role as membership.

## The surfaces

All in `app/javascript/mastodon/features/krew/`.

- **`/hub/krew`** (`index.tsx`): the directory, with two views on the
  standard rotating title: **Yours** (your Krews, including invite-only ones,
  most recently active first) and **Discover** (listed Krews). Each card
  shows the Krew's photo (its initial when it has none), its people as
  the standard row of faces with a "+N" (the first few come with the list,
  `faces`; Tal, 2026-11-11, in place of a member count and an age), and
  beside the name a small icon for its access
  (`krew_access_mark.tsx`: open, asks to join, has requirements,
  invite-only; decisions.md, 2026-10-26). A Discover row carries the way
  in beside it: **Join** for an open Krew, **Ask to join** for an
  `approval` one, **See what's needed** (to the Krew page) for a
  requirement-gated one, and "Asked to join" or "Member" once that is so.
- **`/hub/krew/composer`** (`krew_composer.tsx`): "Gather a Krew", the shared
  `<ComposeShell>` overlay on the directory. Name, description, people to
  invite, access, and requirements; its Konnect row is how a new Krew gets
  albums, events or a Huddle (Konnecting or making one turns that space on),
  so there is no list of spaces to tick (2026-10-27). Access is four radio
  cards in plain words, the same as Settings: Open, Ask to join,
  Invite-only (hidden; only people a member brings in), Has requirements.
  Requirements can be an event or a region, as in Settings; a row left
  unfinished stops the Krew being made and says what it is missing.
  `/hub/krew/new` is an alias.
- **`/hub/krew/:id`** (`krew_detail.tsx`, accepts slug or id): name (with
  the same access icon) and description, centred, then **the dashboard**
  (Tal, 2026-12-15: "Krew pages need to be more of a dashboard situation";
  the shared `<Dashboard>`, docs/design.md, as Me's): the Konnected squares
  along the top; **What's new** on the left (for members: how much of the
  chat is unread when it has one, then the latest few things done in it,
  `GET /api/v1/krews/:id/activity`); in the middle the Krew's photo with
  the wheel round it (People for everyone; for members Invite, Chat and
  Kuddle when it has them, and Settings); **Happening now** on the right
  (its Kuddles with people in them); **Coming up** below (its next events,
  and its Kuestions you haven't answered). `krew_dashboard.tsx`. Someone
  not in it sees the photo, the wheel's People and the squares. The photo
  is changed in Settings, no longer on the page. On a wide screen the page
  widens for the dashboard; the rest stays a reading column. Then the way in for someone
  not in it (Join, Ask to join, or a note that it needs an invite; a
  requirement-gated Krew lists its requirements above Join). Under the name are **the faces**: a few
  of the people in it, how many, and for members a badge when people are
  asking to join. Tapping them opens **People** below the grid (tapping
  again closes it): for members, the people asking to join with "Let them
  in" and "Decline", and "Invite people"; for everyone, the list of who is
  in it. The rest is for members (decisions.md, 2026-10-18), in this
  order since Tal's second 2026-10-31 pass (decisions.md, 2026-10-31). Each
  section shows only once the Krew has that thing, so a Krew with nothing
  Konnected is its header, the Konnect tile and its posts. Members can
  rearrange the sections in Settings, **Page order** (Tal,
  2026-11-08; `krews.section_order`, the kit's `<ArrangeList>`): each
  space's section, Projekts, Kuestions, Chat and Kuddles move as a whole,
  and its squares follow. Posts stay last. What's left out of the saved
  order keeps its place below it:
  - **Konnected squares**: along the top of the dashboard, as on a
    projekt (Tal, 2026-12-15; `AttachmentSection squares`, docs/design.md),
    a small square for each thing the Krew has, each scrolling
    down to its section. Then what the Krew is Konnected to elsewhere (a
    listing…), **+** (Konnect) and the pencil that shows Diskonnect. Until
    then they were Spaces tiles just above Posts (2026-11-10). A
    Konnected record with something to show (a Place's map) also keeps a
    card above Posts (`AttachmentSection cardsOnly`). A space gets its square and
    section once it is picked in Konnect, once something is made in it, or
    once it is turned on in Settings. Picking **Albutts**, **Kalendar**,
    **Kuestions** or a work in Konnect turns that space on and goes to its
    section (`TURN_ON_SPACES`); it doesn't link one record.
  - **A section for each space it has on** (Tal, 2026-11-08), each a row
    of cards that scrolls sideways (`components/space_shelf.tsx`, the kit's
    `SpaceGrid` row), ending in **New**, whose composer also offers **Add
    existing** (Tal, 2026-11-08): **Albums**
    (`krew_albums.tsx`: albums whose audience includes the Krew, so an
    album shared to it from its composer shows too), **Events**
    (`krew_events.tsx`: what is coming up for the Krew, soonest first; past events stay in
    Kalendar, Tal 2026-11-09),
    and the works (Gallery, Films, Music, Kronikles). A card with no picture
    shows its space's glyph. Add existing on Events
    Konnects one of your events, which shares it into the Krew
    (`Kronk::EventLinks`) and makes it a card here. The + moon is always
    **Post to <Krew>**; each section's New makes the rest.
  - **Projekts**: what the Krew is making, as a
    row of cards (`krew_projekts.tsx`, the kit's `SpaceGrid` row): each
    projekt's cover and title (no sorted count, Tal 2026-11-10; no
    people count: everyone in the Krew is in it), opening the projekt. For
    members a last card, **New projekt**, opens the projekt composer
    (`/hub/freethedream/composer`) with this Krew picked
    (`?konnect=krew:<id>`). A Krew with no projekts has no section; its
    first is seeded from Konnect (FreeTheDream, **New projekt**). A
    projekt's pages are in Projekts (`/hub/freethedream/p/<projekt>`, since
    2026-12-12), and an **In <Krew>** link under its title leads back here (docs/spaces/freethedream.md,
    The Krew).
    `GET /api/v1/freethedream/projects?krew_id=` lists them, only to people
    who could open them (an invite-only Krew's to its members). Anyone else
    sees the section on a listed Krew that has projekts, without New
    projekt.
  - **Kuestions**: once the Krew has turned Kuestions on (Konnect →
    Kuestions, or Settings, Spaces), the Kuestions asked in the Krew, for its
    members only (docs/spaces/kuestions.md, Kuestions in a Krew): a row of
    cards, each the question with whether you've answered it and how many
    have, and for members of an active Krew a last card, **Ask**, opening a
    small composer for this Krew over the page. Tapping a card answers it in
    place, or shows what everyone said. With Kuestions off there is no
    section and no tile.
  - **Chat**: the Krew's chat from Nudges, when the Krew has one (see
    **Chat** below), read and written on the page (`krew_chat.tsx`, the
    messenger's `ConversationView` without its header), with "Open in
    Nudges" beside the heading. It is marked read once it has been on
    screen, not when the page opens. The chat is found through
    `GET /api/v1/krews/:id/activity` (`Kronk::KrewActivity`), which also
    lists recent lines the page no longer shows.
  - **Kuddles** (Tal, 2026-11-10): the Krew's own Kuddle as a call frame,
    made by picking Kuddle in Konnect, then its projekts' and Komponents'
    own Kuddles as cards opening their pages (docs/spaces/huddle.md, A
    space's own Kuddle). Members only, not a tile among the spaces.
  - **Posts**: last on the page, the posts sent to the Krew, newest first,
    as the standard feed card in the standard timeline (`krew_posts.tsx`,
    `StatusListContainer` on the `krew:<id>` timeline,
    `expandKrewTimeline`). The page scrolls on into them and more load as
    the end comes into view (`GET :id/statuses` pages with `max_id` and a
    `Link: rel=next` header). Only posts the member may see are listed
    (each goes through `StatusPolicy`). Back by Tal's "Krew space feed"
    proposal (decisions.md, 2026-10-27).

  The Ж menu's **+** makes something for the Krew in the open space, with
  the normal composer: **Post to <Krew>** (the post composer with the Krew
  chosen) when no space is open, **New Krew album** (see
  `docs/spaces/albutts.md`, Krew albums) or **New event for this Krew**
  (see `docs/spaces/kalendar.md`, Events for a Krew). There is no "New"
  button on the page. The Ж menu's **Edit Krew** (pencil) opens its
  settings, for any member of a Krew that isn't archived.
  Any member sets the Krew's **photo** from the square beside its name (the
  camera on its corner), when gathering the Krew, or in its settings
  (`krew_photo_field.tsx`).

- **`/hub/krew/:id/settings`** (`krew_settings.tsx`): identity, access,
  invite link, spaces, membership (Leave) and Archive. Archive shows only to
  a sole member; while others are in, Membership says a Krew is archived
  when its last member leaves. Requirements to join show only while Access
  is Has requirements. Spaces are the Krew page's icon tiles, each with a ×
  to take it out, plus Add a space (a tray of the spaces it can turn on).

**Chat.** A Krew's chat is a space it Konnects (decisions.md, 2026-10-31):
a `nudges` row in `krew_korners`, turned on and off in Settings, Spaces,
like Albutts and Kalendar. Every Krew made before 2026-10-31 has one; a new
Krew starts without. The chat is one group conversation in Nudges
(`Nudges::Conversation` kind `krew`, members only). Without the row it is
neither on the page nor listed in Nudges (`Nudges::Conversation.listable`),
but it isn't deleted, so turning the chat back on brings its messages back.
The Krew page gets its id from `GET /api/v1/krews/:id/activity`;
`GET /api/v1/krews/:id/chat` returns the same id.

**Attached spaces.** `KrewKorner` rows record which korners a Krew has turned
on. The server allows `booth huddle kalendar kommons map albutts kuestions
nudges` (`KrewKorner::KORNERS`), but only the spaces that can show a Krew's
own things are offered or get a tile: Albutts, Kalendar, Nudges (the
chat) and Kuestions (`KREW_PAGE_SPACES` in `api/krew.ts`). Kuestions is
also turned on from Konnect: its manifest says `konnect.space: true`, so
picking it in a Krew's Konnect turns the space on rather than offering
Kuestions to link. A Krew that turned on another space keeps the row; it
shows only in Settings, where it can be removed, until that space gets a
Krew part.

**FreeTheDream emergences.** Each FreeTheDream emergence has a Krew
(`Krew#freethedream_project`, `freethedream_projects.krew_id`) holding the
same people: joining or leaving the Krew joins or leaves the emergence, and
the other way round (`KrewMembership#join_emergence` / `#leave_emergence`).
See `docs/spaces/freethedream.md`, "The Krew".

**Search.** Krews are indexed (`searchable_as :krews, if: :discoverable?`) and
appear in `/api/v2/search` results.

## API

`/api/v1/krews` (`Api::V1::KrewsController`):

- `GET /krews`, with `scope=mine` (your Krews), `scope=all` (listed plus
  yours), or no scope (listed only).
- `GET`, `POST`, `PATCH`, `DELETE` (archive) on a Krew. Any member can
  `PATCH`; `DELETE` needs a sole member.
- Members: `GET :id/members` (`q` narrows it by name, for picking people
  from the Krew; docs/spaces/kalendar.md, Invitations), `POST :id/join`,
  `POST :id/leave`, `GET :id/chat`.
- Asking to join (`Api::V1::Krews::JoinRequestsController`):
  `GET :id/join_requests`, `POST :id/join_requests/:request_id/accept` and
  `/decline` (members), `DELETE :id/join_request` (the asker).
- Inviting (`Api::V1::Krews::InvitesController`): `POST :id/invites` with
  `account_ids` (members).
- Spaces: `POST :id/attach`, `DELETE :id/attach/:korner`.
- Invite and gate: `POST :id/regenerate_invite`, `POST :id/requirements`,
  `DELETE :id/requirements/:requirement_id`.
- `GET`, `POST :id/statuses`.

`:id` is the numeric id or the slug. Slugs must start with a letter, so the
two can't collide.

## Open

- **People lists 40.** `GET :id/members` returns the first 40, so a bigger
  Krew's People list stops there with no way to see the rest.
- **An invite-only Krew** (2026-12-26) answers its page and its people
  only to its members, whoever holds its invite link (`?k=`), and anyone
  with a pending invite; anyone else gets a 404, as if it weren't there
  (`require_krew_in_reach!` in `krews_controller.rb`).
- **The page for someone outside the Krew** is its name, description,
  faces and the way in. The chat and the spaces are for members,
  even when a Krew album or post is shown to everyone.
- **New Krew posts don't arrive live.** The Posts list picks up new posts
  when the page is opened again (`since_id`), not while it is open; there
  is no Krew stream.
- **Should invite-only Krews be listed?** They are hidden from Discover, so
  nobody can ask to join one. Listing them would show Krews whose makers
  chose hidden; "Ask to join" is the listed kind of closed Krew for now.
- **A big Krew and its requests.** Every member is nudged about every
  request. Fine at today's sizes; a large Krew may want that narrowed.
- **Search misses new Krews.** Indexing keys off the old `discoverable`
  column, but create and update now translate `discoverable` into `access` and
  never write the column. Krews created this way are probably never indexed
  (unverified against data). Index on `listed?` instead.
- **RSVP auto-join.** The decided design: RSVPing an event that belongs to a
  Krew adds you to the Krew, and you can leave the Krew without dropping the
  RSVP. The schema is there (`source: rsvp_auto`, `rsvp_event_id`); nothing
  creates those rows.
- **Krew-scoped korners.** Only Albutts and Kalendar know which Krew their
  things belong to. A Krew's own Kuddle is a `HuddleSession`
  with its `krew_id` (docs/spaces/huddle.md); Map, Booth, Kommons and Kuestions have
  nothing yet. Each joins `KREW_PAGE_SPACES` when it does.
- **Requirement-gated vs "the directory is the gate".** The original design had
  only listed and unlisted Krews. `requirement_gated` was added later; confirm
  it stays.
- **Governance leftovers.** `governance_framework`, `governance_threshold`,
  `GOVERNANCE_FRAMEWORKS` and the `seeder` role are still in the model and
  API but grant nothing. Drop them in a cleanup
  migration.
- **Manifest settings** `notify_on_new_post` and `default_visibility` are
  declared in `krew.yaml`; nothing reads them.
- **Account deletion:** confirm what happens to Krew-targeted posts and
  memberships when a member's account is deleted.

## History

Rewritten 2026-10-05 to describe what is built. This file used to be the build
spec (UI decisions of 2026-07-22, built-vs-needed list, build order) and the
model was called `Group` until the Phase 2 rename. Earlier designs and notes:
`git show 231cca937a00bf7bdbee9db6f25b6cbc541a8565:docs/spaces/krew.md`
