# Kalendar (`kalendar`)

**Manifest:** `config/korners/kalendar.yaml` · **Mount:** `/hub/kalendar`

Kalendar maps the rhythms of the shared space. It holds the events people
organise, and alongside them the ambient rhythms the community lives inside:
Mates' birthdays, new and full moons, solstices and equinoxes. Less an RSVP tool,
more a community almanac. This doc describes what is built as of 2026-10-05.

## Faces

Three faces on a rotator header (manifest `views`), mounted by
`features/kalendar/index.tsx` inside a `FeedDrum`:

- **Spiral** (`/hub/kalendar`, default): `KalendarSpiral`
  (`features/kalendar/spiral/`). Days run along a spiral, one turn per half
  lunation. Each day tile can carry a marker: an event, a Mate's birthday, a
  new or full moon, or a solstice or equinox. An event marks every day from
  its start to its end, and the day sheet lists it on each of them
  (`spiral/event_days.ts`; 2026-12-09, Kommons "Lineup"). Tapping a day, or the today
  badge, spins the spiral to it and opens `DayDetailsSheet`. The stage holds
  pointer capture for dragging, so a click is matched to its tile by where
  the pointer is, not by `e.target` (mouse clicks did nothing until
  2026-10-21, Kommons "Click on date auto align"). Moon phases and seasonal markers are computed in the
  browser (`spiral/astronomy.ts`, standard low-precision formulae, named by
  month so they read right in both hemispheres). They do not come from Inflow.
  Down the left, under the today badge, the next six events (date, name, a
  line of description; date and name only on a phone) link to their pages
  (`spiral/upcoming_rail.tsx`, fed by the Spiral's own events fetch;
  2026-11-11, Kommons "Upcoming events").
- **Events** (`/hub/kalendar/events`): upcoming events in the shared space
  grid (`events_view.tsx`).
- **Me** (`/hub/kalendar/me`): your accepted Wachuneed bookings, then your
  Mates' birthdays, each in the next 90 days and soonest first
  (`me_view.tsx`; see Bookings).

`/hub/kalendar/list` and `/hub/kalendar/birthdays` (the old face names) still
resolve. `/kalendar/*` 301s to `/hub/kalendar/*`.

## Events

**Creating.** The Ж-menu "New event" action opens `/hub/kalendar/composer`
(`features/kalendar/event_composer.tsx`, on the shared `ComposeShell`). Fields:
title, description, start and optional end, cover image, invitees, reach,
Krews, and the Konnect row. Where it is, is a Konnection to a Map Place
(Konnect → Map opens the map to pick or make one without leaving the composer;
decisions.md, 2026-10-23, "Location fields become Konnect → Map"). The event
reads its `location_name` and `location_url` from that Place when its own are
empty; older events, and the Android app, keep their own. The event page
shows where it is once: as the Place's card in Konnected when it has one
(then its own address, if it also has one, isn't shown), otherwise its own
address and map (decisions.md, 2026-10-27). Every event made here is an
in-person event with RSVP on.

**Who sees it.** An event posts a companion `Status` (`source_korner:
'kalendar'`) that carries its reach, using the standard reach ladder and Krews
(see `docs/spaces/feed.md`). The composer defaults to Kronkverse.
`Event#visible_to?` is the rule:

- The host and anyone invited can always see it.
- If `invite_only` is set, nobody else can, and the Status is `self_only` so
  nothing fans out.
- Otherwise it's whatever `StatusPolicy` allows on the companion Status.

The list (`GET /api/v1/events`) applies the same rule to every row, so it
never shows an event its viewer could not open. Before 2026-10-14 it only
left out invite-only events, and a Mates event was listed for everyone.

**Events for a Krew** (Kommons "Krew-Specific Events"). Reach **Me** with a
Krew ticked is an event for that Krew alone: its members see it, in their
Kalendar and feed, and nobody else does. The composer offers Me to anyone
who has a Krew to tick, and says in words who will see the event. A Krew's
page lists what it has coming up (`GET /api/v1/events?krew_id=`) when its
**Kalendar** tile is open, and the Ж menu's + there opens the composer
(`/hub/kalendar/composer?krew=<id>`) with that Krew already the only
audience. Made from a Krew (or a projekt or Komponent with one), the
composer asks **Who is it for?**: **Just the Krew** (reach Me, the Krew
ticked) or **Open, hosted by the Krew** (Kronkverse, the Krew still ticked,
still on the Krew's page). The reach menu says the same thing and stays in
step. With a Krew in the audience it also asks **Who is invited?**: **Pick
people** (the default; nobody is invited until picked) or **Everyone in the
Krew**, which sends `invite_krew_members` and invites each member
(`EventsController#invite_krews!`): an `EventInvitation` and an
`event_invitation` notification each, for the Krews the host belongs to, not
the host. Until 2026-11-18 everyone was invited every time (Kommons
"Creating krew event invitations", 2026-11-08); Tal made it a choice
(decisions.md, 2026-11-18). Each event carries `krews` (id and name) and
`krew_only` (`Event#krew_only?`: reach Me with a Krew, not invite-only) in
the API.

**A call in the space's Kuddle** (decisions.md, 2026-11-11). Made from a
Krew, projekt or Komponent (`?krew=`, or `?konnect=krew:` /
`?konnect=freethedream:`), the composer offers "Call in the Krew's Kuddle"
(or "Call in its Kuddle"). Ticked, the event is Konnected to that space's
own Kuddle (`kuddle_space`, `EventsController#konnect_space_kuddle!`; made
the first time it's asked for, `HuddleSession.for_space!`), so it shows in
the event's Konnected. From half an hour before it starts until it ends (or
four hours on, with no end), its page has **Join the call**, for whoever
may get into the Kuddle (`kuddle` on the event, its own page only).
`post_to_feed: false` skips the Status, which leaves host and invitees only.

There is no anonymous access; every event endpoint needs a sign-in.

**URLs.** An event lives at `/hub/kalendar/<slug>`, the slug made from the
title (`Kronk::NamedLink`, decisions.md 2026-10-22). A rename takes a new slug
and the old one keeps opening the page. Slugs that would shadow a face or route
(`Event::RESERVED_SLUGS`), or that are a bare number, get a `-1` suffix.
Numeric ids still work. An event the viewer can't see answers 404.

**RSVP.** `going`, `interested`, `not_going` (`EventRsvp`), shown as Going,
Interested and Can't go. `going_count` / `interested_count` are cached on the
event. An RSVP publishes `kalendar.event.rsvpd`, which Nudges routes to the
host if the two are Mates.

**Invitations.** `POST /api/v1/events/:id/invite` writes `EventInvitation`
rows and sends an `event_invitation` notification. Only the host can invite,
and the event page shows its **Invite** to the host on every event, Krew-only
and Mates ones included (until 2026-11-08 it showed on public events only,
and to everyone, though only the host's invites went through). Someone
invited can always see the event. **An event for a Krew alone is asked of
its members only** (decisions.md, 2026-11-18): the composer's and the
page's search look in the Krew (`GET /api/v1/krews/:id/members?q=`,
`features/kalendar/invitee_search.ts`), and `invite` answers 422, inviting
nobody, if any account sent isn't in one of the event's Krews. Any other
event searches all of Kronk.

**Editing.** The Ж menu's Edit event on the event page
(`features/events/event_detail.tsx`) opens the same `EventComposer` over the
page, as albums and films do (decisions.md, 2026-10-27). It edits title,
description, start and end, and cover, and saves them with a `PATCH`; Delete
event is at its foot. It has no reach control (an event's audience is its
post's, set when it is posted), no invitees (the page's Invite) and no
Konnect row: the page's Konnected squares, under its description, are where
an album, a Huddle Room, a Krew or a Place is Konnected or Diskonnected. It
sends no `event_type`, `rsvp_enabled` or `recurrence_rule`, so an event keeps
what it has. An older event with an address typed into it
(`own_location` in the API) shows that address with **Remove**, which sends
`location_name` and `location_url` empty; that is the only location control.
The older `CreateEventForm`, and the unrouted `features/events` page that
also used it, were deleted.

**API:** `/api/v1/events` (index with `filter=upcoming|past|mine|invited`,
show, create, update, destroy, plus `rsvp`, `attendees`, `invite`,
`my_invitees`), `GET /api/v1/kalendar/birthdays` and `GET
/api/v1/kalendar/bookings`.

## Schedule

What happens when (Kommons "Schedule", Tal 2026-11-18; decisions.md). An
event has **one schedule**: lines of a day, a start and an optional end,
what happens and an optional note (`EventScheduleLine`, up to 200). Times
are the event's own wall clock (minutes from midnight), the same for
everyone wherever they are.

- **Who keeps it.** The host, and when the event is Konnected to a projekt
  or one of its Komponents that the host is in, anyone in the projekt
  (`Kronk::EventSchedule`), from either page. The projekt counts as its
  Events section does (`Freethedream::Project#event_links`). Whoever can see
  the event can read it.
- **How it reads.** A grid (`features/events/event_schedule.tsx`): a column
  for each day the event runs, as the viewer's calendar has it, up to 14,
  plus any other day a line is on, and times running down the side. A line
  is an **Activity** (it has an end: a workshop, a ceremony), drawn as a
  block from its start down to its end, overlapping ones side by side, or
  a **Checkpoint** (no end: an arrival), a purple line at its time (Kommons
  "Schedule", Tal, 2026-12-20). One day is one column, a list. Days are
  narrow enough to see a weekend at a glance (Tal, 2026-12-20): two and
  the edge of the next on a phone, three or more on a wide screen; past
  that they scroll sideways. The page doesn't.
- **The event's frame.** The grid marks where the event itself starts and
  ends (Kommons "Schedule", Tal, 2026-12-11), so an empty schedule is
  already the event's frame and a line before or after it sits outside.
- **A Kalendar tool.** A projekt, and an event's host on its page, turns
  Schedule on from Konnect, a tile of its own (`konnect.tools` in the
  manifest; decisions.md, 2026-12-11 and 2026-12-15).
- **Where.** On the event's page, a **Schedule** section once it has a
  line, or once the host picks Schedule in Konnect to start one (not
  stored: an event's schedule with no lines is gone on the next visit),
  with "Kept by the people in {projekt}" when a projekt keeps it, and an
  hourglass square among the Konnected squares that scrolls to it. On a
  projekt's page, under its Events (docs/spaces/freethedream.md).
- **Editing.** **Add** asks **Activity** or **Checkpoint** first, as
  Wachuneed's + asks Buy or Sell, then opens that one's composer: an
  Activity takes what happens, day, starts, ends (needed) and a note; a
  Checkpoint takes what happens, day, one time (**At**) and a note. A tap on
  a line opens its own kind's composer; **Take off the schedule** removes
  it, after asking. (The one-step quick row of 2026-12-11 folded into
  Checkpoint, Tal, 2026-12-20.)
- **API:** `GET /api/v1/events/:id/schedule` (`lines`, `can_edit`,
  `projekt`), and `POST`/`PATCH`/`DELETE`
  `/api/v1/events/:id/schedule/lines[/:line_id]` (`day`, `start`, `end` as
  "HH:MM", `title`, `note`), each answering with the whole schedule.
- **A projekt's own schedule** (Tal, 2026-12-13: "should be able to create
  a schedule without needing to create/konnect an event first"). A line
  belongs to an event or to a projekt, never both
  (`event_schedule_lines.freethedream_project_id`, a check constraint
  holds it to one). A projekt's lines have no event to frame them: no
  Starts/Ends marks, each column headed with its date, and a line can be
  on any date. Kept by anyone in the projekt (`konnectable_by?`), read
  by whoever can see it: `GET /api/v1/freethedream/projects/:id/schedule`
  and `POST`/`PATCH`/`DELETE` `…/schedule/lines[/:line_id]`, the same
  shape. No event is made for them, so nothing shows in Kalendar.

## Birthdays

Birthdays aren't stored as events. `Api::V1::Kalendar::BirthdaysController`
reads each Mate's answer to the `birthday` profile Kuestion, counting only
answers pinned to their profile (`Answer.birthdays.pinned`) whose reach lets
you see them (`Answer#visible_on_profile_to?`). It works out the next
occurrence and returns the ones in the next 90 days. So the list is
Mates-only and always current. You set your birthday by answering that
profile Kuestion (see [`kuestions.md`](kuestions.md), Profile Kuestions).

## Bookings

A booking accepted in Wachuneed (Kommons "Goods & Services", Tal
2026-10-29: "an accepted booking or job goes into both people's
Kalendars"; [`wachuneed.md`](wachuneed.md), Booking) shows under **Me** for
both of them: the listing's name, who it is with, the day and the time,
leading to the listing. Like birthdays it isn't stored as an event:
`Api::V1::Kalendar::BookingsController` reads the accepted requests with a
time where you are the one who booked or the seller, from the start of
today for 90 days, so a booking called off is gone at once. Nobody else
ever sees it: it has no reach, feed card or RSVPs, which is why it isn't
an `Event`. A chosen answer to a Wachuneed wanted ad with a date (the
ad's by when, or the day someone is wanted for) shows the same way on
that day, marked **Due** instead of a time, until the poster marks it
done ([`wachuneed.md`](wachuneed.md), Answering a wanted ad). Not yet: a
marker on the Spiral's day tiles (the day sheet would need to show
bookings too).

## Links to other korners

Kalendar is the source side of `korner_attachments`
(`Kronk::AttachmentSource`):

- **Link to anything** that accepts links (`accepts: [{ from: '*', kind: link }]`):
  an album, a Huddle room, a Wachuneed listing, a Kommons proposal, a Booth
  set. The composer can also create a new album or Huddle room and link it in
  one go.
- **No spawns.** `spawn_album` (an album made with the event, deleted with it)
  was retired 2026-10-23; the API ignores it. Albums spawned before then are
  still deleted with their event (`kind: spawn` rows cascade).
- **Map:** your events (the ones you host, are going to or are interested
  in) that their host Konnected to a Place show as pins on Map, at the Place
  (`/api/v1/map/events`), and the event page links to
  `/hub/map?event=<slug>`. Only through a Place (2026-12-22): an event's own
  old `location_url` doesn't pin it, and the API no longer takes one.

`kalendar.event.created` is still published on create, but nothing subscribes.

Events are searchable through `Kronk::Search` as `kalendar_events`, and the feed
card is `StatusEventCard`.

**On the event's page, what it's Konnected to is live** (decisions.md,
2026-12-22; `features/events/event_spaces.tsx`). Under the title, **Part
of** names its Krews and projekts. Lower down, each Konnected Krew is a
section with its faces and, for members, its chat; each projekt has its
wheel, what's new and, for members, its chat; each Kuddle is its call (the
one the event's own call already shows is left out); each album is its
photos in the album's grid (the first twelve), each opening the lightbox
and taking froths and replies, with **Add photos** for whoever may add to
it (phase 2, 2026-12-22), and no second card for it further down. Only what
the viewer can see shows. Their squares at the top scroll to these sections
rather than leaving the page. Booth sets, films, Kronikles, listings, kars
and art follow, one at a time.

## Open

- **Recurring events.** `recurrence_rule` can be saved, and the schema has
  `parent_event_id`, `occurrences` and `occurrence_date`, but nothing turns a
  rule into occurrences. Also undecided: edit one versus edit all, and
  cancelling one occurrence.
- **Spawn a Krew for attendees.** Designed: a checkbox at creation makes
  "[Event name] Krew", and everyone who RSVPs joins it (and can leave without
  un-RSVPing). Not built. Linked question: does attending give lasting access
  to that Krew and its Huddle, or only around the event?
- **Inflow rhythms in Kalendar.** The design had Inflow own celestial rhythms
  and publish them for Kalendar. Today the spiral computes its own. Decide
  whether Inflow should feed Kalendar, and which markers count.
- **RSVP wording.** The proposed Kronk labels ("I'll be there", "I'm a round",
  "I'll be square") aren't used.
- **Settings.** `reminder_lead_time`, `default_event_visibility` and
  `week_start` are declared in the manifest but nothing reads them, and there
  are no event reminders. `default_event_visibility` still lists the retired
  `unlisted` and `private`.
- **Legacy fields.** `event_type` still has a `huddle` value and `huddle_url`
  remains on `events` (see `huddle.md`). The web no longer makes either, but
  cards, the event page, Map and Nudges still show a `huddle` event as one, and
  the Android app still creates and edits them (`event_type`) and opens
  `huddle_url`. Dropping them waits on the app. The `events.spawn_album`
  column is unused since 2026-10-23. `max_attendees` has no UI, and since
  2026-10-27 neither has `recurrence_rule` (the old edit form had a Repeat
  menu).

## History

Rewritten 2026-10-05 to describe what is built. Earlier designs and notes
(the 1.7 shape, the four-scope visibility proposal, the spiral plan):
`git show 231cca937:docs/spaces/kalendar.md`.
