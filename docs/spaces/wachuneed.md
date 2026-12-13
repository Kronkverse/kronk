# Wachuneed (`wachuneed`)

**Manifest:** `config/korners/wachuneed.yaml` · **Mount:** `/hub/wachuneed`

Wachuneed ("what you need") is where members list things for each other: art
they make, stuff they have, services they offer, and the things they're
looking for, and the brands they back. Trust comes from being in the
same Kronk community, not from a reputation system. This doc describes what is
built as of 2026-10-27.

**Kronk does not broker payment.** A listing is for discovery and contact.
Buyer and seller sort out payment themselves (cash, bank transfer, barter,
whatever they agree). Kronk holds no money, runs no escrow and settles no
disputes.

## Categories

Three, split by what the thing is (`Listing::CATEGORIES`):

| Value      | Shown as  | What it is                                   |
| ---------- | --------- | -------------------------------------------- |
| `creation` | Art       | Something the seller made                    |
| `goods`    | Stuff     | A physical thing being passed on             |
| `service`  | Offerings | Time or skill (lessons, massage, production) |

They are three different kinds of exchange (making, passing on, doing for), so
they stay separate. The `subcategory` column exists and is indexed for search,
but nothing in the UI sets or reads it. The browse page has no category filter
(the tabs were removed on 2026-09-07). Since 2026-11-08 nothing asks for or
shows a category either (Tal: the composer doesn't need it): a new listing is
filed as `goods`, an edited one keeps what it had, and no card or listing page
shows a category chip. A card without a photo shows Wachuneed's glyph.

## Offered and wanted

Every listing has a `kind` (`Listing::KINDS`), added 2026-10-09 for the
wanted-ad proposals (Kommons #117396143164043201 and #116512978534279538):

| `kind`   | What it is                          | Price reads as |
| -------- | ----------------------------------- | -------------- |
| `offer`  | Something on offer (the default)    | Price          |
| `wanted` | Something the poster is looking for | Budget         |

Rows from before the column read as `offer`. A wanted listing has a category
like any other, carries a "Wanted" chip on its tile and detail page (it read
"Looking for" until 2026-11-16); something on offer says "For sale" on both
(Offered, and nothing on its page, until 2026-12-11), and
its feed card badge reads WANTED instead of LISTING (LOOKING FOR until
2026-11-16). Answering one works
the same way: "Message the poster".

## Wanted ads

Tal, 2026-11-16: members post jobs and things they want to buy, with money
attached, for others in the community to take on ("record how to play a
song on guitar", design work, architecture, a gardener at $38 an hour). A
new listing, from **+** or **Post a wanted ad** (`/hub/wachuneed/new`,
`?kind=wanted`), offers **Buy** and **Sell** first
(`posting_chooser.tsx`; Tal, 2026-12-11: "The first should be options of
Buy and Sell … the categories should be the same if you're buying or
selling, but they'll get presented differently"). Then the same kinds on
either side, the same large choices (`KindChooser` in
`offering_chooser.tsx`), with **Back to Buy or Sell** under them:
**Something**, **Appointment**, **Service**, **Trip or delivery**,
**Tickets**, **A lesson** and **A job**. `?kind=wanted` opens on Buy.
Both steps are names only (Tal, 2026-12-13): no question over Buy and
Sell, and no line under any choice; until then it asked **Are you buying
or selling?** and each choice said what it was for.
Sell makes a listing on offer (What are you offering?, below; Sell → A job
is `offering: job`, on the job composer). Buy makes a wanted ad, the
choice in the address (`?kind=wanted&looking=`):

| On Buy          | `looking_for`                                                        |
| --------------- | -------------------------------------------------------------------- |
| Something       | `thing`                                                              |
| A job           | `job`                                                                |
| Everything else | the same name: `appointment`, `service`, `trip`, `tickets`, `lesson` |

From 2026-11-17 to 2026-12-11 it was one **What are you posting?** list:
the things on offer, then a **Looking for** heading with A job and
Something; the product read "Something to buy" on the Sell side, which
read as a wanted ad. `made` (Something made) and `help` (Someone for a
time), asked for between 2026-11-16 and 2026-11-17, are no longer offered;
ads that have them keep them, and their pages say so. The kinds Buy gained
on 2026-12-11 ask what the older non-thing ones do (where, by when, how
many people) until each is refined.

The composer is then the listing composer (photos, name, description, the
price; see Prices), with **Change what you are looking for** (back to Buy or Sell) under its
title. A job, wanted or on offer, asks for photos, a title, a description and the money
behind it, under **$**: no kind of price, no **For**, no where, by when or
how many people (Tal, 2026-11-26, Kommons "Wachuneed Composer"). A quiet
chip at the end of the amount's box says what it is for (Tal, 2026-12-10):
**AUD** (the whole job, the default), **$/hr** (`price_unit: hour`),
**$/unit** (`unit`) or **ONO**, or nearest offer (`price_type: ono`).
Saving an older job keeps its where, date and people as they were. For the older
kinds it also asks (`wanted_details_field.tsx`):

- **Where** (`listings.where_mode`): Online, In person, or Online or in
  person; with in person, **Area (suburb or town)**, kept as the listing's
  `location`.
- **By when** (`listings.due_on`), or **What day** for someone for a
  time. Optional.
- **How many people** (`listings.spots`, 1 to `Listing::MAX_SPOTS`, 20):
  more than one is an open call.

The listing page shows them after the price: **Paying A$38.00 / hour ·
A job done · By 3 Dec · 2 people · Fitzroy**. The model keeps them to
wanted ads (`Listing#wanted_details_fit`): something on offer has none,
and a thing has no where and one taker. Wanted ads from before have no
`looking_for` and read as a thing; editing one keeps it that way.

## Answering a wanted ad

A wanted ad is answered, not asked for (Tal, 2026-11-16: "people can come
along and be like, oh, I can deliver on this and earn some money").
Underneath an answer is a request (`listing_offers`, see Requests) on a
wanted listing (`ListingOffer#pitch?`), running the other way: the
offerer is whoever answered, and the poster chooses.

- **Answering** (`answer_wanted.tsx`): on a live wanted ad, anyone who can
  see it (and so message about it) but its poster gets **I can do this**
  (**I have this** for a thing). It opens **What you would do, and when**
  (at least `ListingOffer::MIN_PITCH` characters; "Links to work you have
  done help them choose") and, when the ad has an amount or asks for
  quotes or offers, **Your price** for what the ad's price is for ("Your
  price an hour"), filled in with the ad's set amount. It is
  `POST /api/v1/wachuneed/listings/:id/requests` with `message` and
  `amount_cents` (`ListingOffer.pitch`). One answer each while it waits or
  once chosen. Only the poster sees it. The page then says where yours
  stands: waiting, chosen ("Sort out the rest in your chat"), or not.
- **Everyone sees the count**: the listing's facts line ends with
  **3 answers** (`answers_count`, waiting or chosen); the viewer's own is
  `my_answer`.
- **Choosing**: the poster sees **Answers (N)** on the ad's own page (the
  request cards, led by each person's name, with their price and what
  they said; `GET /api/v1/wachuneed/requests?as=seller&listing_id=`), and
  the same cards on Mine. **Choose** (accept) or **No thanks** (decline,
  which asks first). When as many are chosen as the ad wants people
  (`spots`), the ad is taken: it becomes `reserved`, leaves browse, says
  "Someone has been chosen for this", and every answer still waiting is
  declined (`ListingOffer#choose!`).
- **Carrying it through**: on a chosen answer's card (Mine), whoever
  answered has **Mark delivered** (`POST …/requests/:id/deliver`,
  `delivered_at`) and the poster **Mark done** (`POST …/requests/:id/
complete`, `completed_at`; it can be done without being delivered).
  The card's state reads Chosen, Delivered, then Done. The ad stays taken;
  its poster takes it down when they like. A chosen answer with a date
  (`due_on`) shows in both people's Kalendars under Me on that day, marked
  Due, until it is done ([`kalendar.md`](kalendar.md), Bookings).
- **Nudges** (directed, like requests): `wachuneed.pitch.made` to the
  poster ("answered your wanted ad", to the ad), `wachuneed.pitch.chosen`
  to whoever was chosen, `wachuneed.pitch.passed` to whoever was not, by
  No thanks or because the ad was taken ("didn't choose your answer"),
  `wachuneed.pitch.delivered` to the poster ("delivered your wanted ad",
  to Mine), and `wachuneed.pitch.done` to whoever did it ("marked your
  work done").
- Unpaid samples are not asked for: an answer says what you would do, not
  the work itself (Tal, 2026-11-16).

## Prices

Tal, 2026-11-16: a job can be ongoing ("I need a gardener, $38 an hour"),
and that should show on the card. So a listing's price has a kind
(`listings.price_type`, `Listing::PRICE_TYPES`) and, when it has an amount,
what the amount is for (`listings.price_unit`, `Listing::PRICE_UNITS`:
`hour`, `day`, `week`, `month`, `session`, `unit`; null is the whole thing).

| `price_type` | Composer says (offer / wanted)      | Card says      |
| ------------ | ----------------------------------- | -------------- |
| `fixed`      | A set price / A set amount          | A$38.00 / hour |
| `up_to`      | (wanted only) Up to                 | Up to A$500.00 |
| `ono`        | (a job's chip) ONO                  | A$120.00 ONO   |
| `offers`     | Open to offers                      | Open to offers |
| `quote`      | Quote on request / Ask for quotes   | Quote          |
| `trade`      | Trade or swap                       | Trade          |
| `free`       | Free                                | Free           |
| `donation`   | (lessons only) Free, for a donation | Donation       |

A lesson (see Lessons) offers **A set price**, **Pay what you want** (its
`offers`, read so on the card and the page), **Free, for a donation** and
**Free**, each for the whole lesson.

Null reads as `fixed`, as every older listing does; a `fixed` listing
with no amount is still free or by arrangement and shows no price. Only
`fixed`, `up_to` and `ono` keep an amount (and the first two a unit): the model drops both from
any other kind (`Listing#price_fits_type`), and a listing that comes in
kinds has a price per kind and no type of its own. `up_to` is refused on
something on offer. On the listing page a wanted ad's set amount reads
**Paying A$38.00 / hour**.

The server still formats the amount (`price_display`); the client says
the rest, in one place (`features/wachuneed/listing_price.ts`), for the
tile, the listing page, the feed card and the shop builder. The composer
field is `listing_price_field.tsx`: the kind, then **Amount (in AUD)** and
**For** (The lot, An hour, A day, A week, A month, A session) when it has
an amount. The shop item composer keeps its own plain price for now.

## What you can do

**Browse.** `/hub/wachuneed` has three sections (manifest `views`,
rotator header; Tal, 2026-11-16: everything on one page, your own, and
Brands):

- **Wachuneed** (default, `/hub/wachuneed`, `home_view.tsx`; titled All
  until Tal, 2026-11-17): one page that scrolls down, four sections, each a
  row that scrolls sideways with the next tile peeking in
  (`<SpaceGrid layout='row'>`) and each left out when empty (Tal,
  2026-11-26, Kommons "'Filter'"):
  - **Shops**: every shop with something on offer (wide tiles).
  - **Acquire**: what the community has on offer.
  - **Earn**: what the community wants: jobs, and things to buy.
  - **Offerings**: what you have shared with the community, your own live
    listings, offered or wanted.

  All from everyone's `live` listings, newest first (up to 60,
  `INDEX_LIMIT`). Every tile says what kind of listing it is
  (`listing_card.tsx`): **For sale** (a plain chip), **Wanted** (outlined in
  the accent), **Sold out**, or **Mine · For sale** / **Mine · Wanted**
  (tinted) on your own, from the listing's `account_id`. Mine and a shop page, where every tile has one
  owner, keep the kind instead (`markMine={false}`). With nothing to show,
  the page says so and offers **List something**. From 2026-11-16 to
  2026-11-26 it was the shops along the top and one grid of everything
  under them, narrowed by a **Filter** dropdown (All, Offered, Wanted;
  `?show=`), which is gone.

- **Mine** (`/hub/wachuneed/mine`, `wachugot_view.tsx`; Tal, 2026-11-16:
  "the jobs that I have going on, the things that I'm selling, the things
  that I've bought, as well as my shop front"). Top to bottom, each left
  out when empty:
  - **Waiting on you**: requests for your listings and answers to your
    wanted ads, still to accept or choose.
  - **Work you're doing**: your answers that were chosen; then **Answered
    by you**, the rest of them.
  - **Your wanted ads**, in every state; then **People you chose**.
  - **My shop**: your shop's card, or **Open a shop** (a section of its
    own since 2026-11-16, Tal: the shop apart from the listings).
  - **Selling**: what you offer, in every state; then **Sold and
    booked**, the requests you accepted.
  - **Bought and booked**: what you asked for on other people's listings.

  With nothing at all, Mine offers **List something**, **Post a wanted
  ad** and **Open a shop**. The requests are the request cards
  (`requests_view.tsx`, `useWachuneedRequests` + `RequestSection`), the
  listings the one page's tiles.

- **Brands** (`/hub/wachuneed/brands`): brands members back (see Brands
  below). Last of the three since 2026-11-16 (Tal).

Until 2026-11-16 there were also **Offered**, **Desired**, **Shops** and
**Requests** sections, and the landing was a row each of Offered, Desired
and Shops with See all (Kommons "Home Page", 2026-10-29). Their addresses
redirect: `/offered`, `/desired` and `/shops` to the one page,
`/requests` to Mine (`config/routes.rb`, and `index.tsx` for links followed
in the app). The sections were called Wachuneed, Wachumissing and Wachugot
until 2026-10-12, and those addresses redirect too.

**List something.** The Ж-menu "New listing" action opens `/hub/wachuneed/new`
(`ListingComposer` in `features/wachuneed/new_listing.tsx`). It is the
standard composer overlay (`<ComposeShell>`, over Wachuneed's home), like
every other composer (Kommons "Market Composer", 2026-11-08; until then it
was a page of its own). **It asks for four things and nothing else** (Tal,
2026-11-08, decisions.md "The listing composer is photos, name, description,
price"): up to ten photos (`Listing::MAX_PHOTOS`), the name, a description,
and the price (see Prices: what kind, then the amount in AUD and what it
is for when it has one). The name and
description boxes show just "Title" and "Description" as hint text, no
examples. The reach control in its header is who can see it (see Who can
see it). There is no switcher, Konnect row, shop section, availability,
variations, options or booking here: whether it is on offer or wanted comes
from where it was opened (the Ж menu's New listing is an offering; **Post a
wanted ad**, `?kind=wanted`, is titled **Wanted ad**; Cancel goes back to
the one page, narrowed to Wanted from there). Opened from a
record (`?konnect=`), the new listing is still Konnected to it, with no row
showing. A new listing keeps a draft as you write (`useDraft`, kind
`listing`, or `wanted_listing` for a wanted ad; docs/design.md, Drafts).
The richer settings belong to the shop item composer; a listing that
already has any keeps them (Edit your own, below). A listing's `location`
reads its own old free text first (older listings, the Android app) and its
Konnected Place's name when that is empty.
Photos upload as they are picked; the first is the cover, and **Make cover**
on any other moves it to the front. It always
creates the listing as `live`. No price means free or by arrangement
(`Listing#free_or_by_arrangement?`).

**Look at one.** `/hub/wachuneed/listings/:name` (by name, `Kronk::NamedLink`;
an old number still opens it) shows the title,
photos full size and uncropped (bounded to 60vh) in a strip you swipe or
arrow through (`components/listing_photos.tsx`), the whole description with its
line breaks,
and the seller. On a live listing, "Message the poster" links to
`/nudges/with/<seller's account id>`, carrying the listing with it, and
the message box opens with the listing's link attached, shown as a card and
sent with the message, so the seller knows what it is about (Tal,
2026-11-12; `nudges_messenger/shared_link.ts`). It is
offered to whoever can see the listing (`can_message` on the detail
response; see Who can see it). When the seller has a shop you can see,
**See everything from <shop>** leads to it. The page pads its bottom so the poster line
clears the phone tab bar and the Ж menu.

**Edit your own.** The poster edits from the Ж menu's **Edit listing** moon
(there is no inline Edit on the listing; others see "Message the poster").
It opens `/hub/wachuneed/listings/:id/edit`, the composer prefilled over
the listing's page, with the same four fields and no draft (a listing keeps
its kind). **Take down listing** at its foot asks first (`useConfirmDialog`).
Saving sends only the name, description, price and who can see it, and the
photos only if you added, removed or reordered them; the server changes only
the keys it is sent, so a listing's state, section, availability,
variations, options and booking stay as they were. A listing that comes in
kinds has a price per kind, so the composer shows it no price field, and its
photos keep the kind each one shows. A title change also updates the feed card's companion Status
text.

**Take it down.** The edit form ends with **Take down listing**, for
something sold or no longer on offer (it asks once before doing it).
`POST /api/v1/wachuneed/listings/:id/close`, owner only: the listing becomes
`closed`, so it leaves the browse views, and its feed post is removed. It
stays in Mine marked closed, with its offers. It can't be put
back up; list it again.

**API:** `GET /api/v1/wachuneed/listings` (40 newest; `kind=offer|wanted`
filters, absent returns both), `GET …/:id`,
`POST /api/v1/wachuneed/listings`, `PATCH …/:id` (owner only, 403 otherwise;
same validations as create; `media_attachment_ids` replaces the photos only
when sent), `POST …/:id/close` (owner only; see Take it down)
(`Api::V1::Wachuneed::ListingsController`, serialized by
`REST::WachuneedListingSummarySerializer`; the detail `GET` and `PATCH` also
carry `account`, `price_cents`, `price_currency`, `photo_full_url`,
`visibility` and `can_message`). Create and `PATCH` take `visibility`
(`public | mates | orbit | self_only`) and `krew_ids` (top level; only
Krews the seller is in; on `PATCH` it replaces the set, and leaving it out
keeps it), and `audience_grant_ids` / `audience_exclude_ids` (people let in
and kept out; either one sent replaces both), and the detail carries `krews`,
and, to the seller alone, `audience_people`; the index and the detail show only
what the caller can see (a listing they can't is a 404). Every
response carries `photos` (each `id`, `url` small, `full_url` original, in
order) and `photo_url`, the cover. There is no delete endpoint.

## What are you offering?

Tal, 2026-11-09: a shop should be easy to set up for consultations, music
production, a delivery service and retreats, with a composer that is
"clear and tidy to create, super intuitive, and not overly busy". So an
offer is picked first, and each kind has a short composer of its own
(`offering_chooser.tsx`, `offering_composer.tsx`). What it offers is
stored on the listing (`listings.offering`: `product`, `appointment`,
`service`, `trip`, `tickets`, `lesson`, `job`; null is a product, as every older listing is), so
**Edit** opens the same composer again.

- **Where it is asked.** **+** opens **Buy** and **Sell** (Wanted
  ads, above); **Sell** lists these, and **A job**, by name only. **Add an item** in a shop
  opens **What are you
  offering?** first: five large choices, each with a line saying what it is
  for (`/hub/wachuneed/my-shop?item=new`, then `&offering=`). The quick
  **New listing** (+ on the Ж menu, or **List something**) asks the same
  question first (Tal, 2026-11-09): `/hub/wachuneed/new` is the picker, and
  a choice sets `?offering=` (`product` for **Something**, the
  four-field form). A wanted ad is never asked. Every kind's composer carries the same link while new.
- **Something** (Something to buy until 2026-12-11) is the product form as before: the shop item
  composer in a shop, the listing composer elsewhere.
- **Appointment** (consultations, sessions): **Lengths and prices**, a row
  each (how long, an optional name, a price). One length is the listing's
  price and `booking.minutes`; more than one is a **Length** variation with
  a price per kind, and `booking.lengths` says how long each books, so the
  free times and the booking's end follow the length chosen
  (`Listing#booking_minutes_for`, `Wachuneed::BookingTimes` `minutes:`,
  `GET …/times?variant[]=`; the listing page shows times once a length is
  picked). **Where**: Online, In person or Either (`booking.where`; Either
  adds a **Where** choice for the person booking). **When you are free**:
  weekly hours (Monday to Friday, nine to five to start), in the seller's
  time zone. It books with the `time` part.
- **Service** (production, design, repairs): **Packages**, a name and a
  price each, a blank price read as a quote (a **Package** variation);
  **Also take quote requests** adds a **Something else** package with no
  price; and **What should people tell you?** (`booking.ask`, the
  `details` part). The listing's price is its lowest package's.
- **Trip or delivery**: **Set price** or **Quote each trip** (no price);
  **When**: **Any time** (people suggest one) or **Your hours**; and what to
  ask. It books with `time`, `route` (pick-up and drop-off on the Map, seen
  only by the seller, only on that request) and `details`.
- **Tickets** (retreats, workshops; see Tickets below): **Sell here** or
  **Sold elsewhere** (a link to the ticket site), **Dates** (when, where,
  how many seats), and ticket types with prices (a **Ticket** variation).
- **A lesson** (tutorials, music lessons, videos; see Lessons below): the
  price, **What people will learn**, **The lesson** (uploads and notes) and
  **How to pay you**.

All of them are ordinary listings underneath (category Offerings), so they
show on the one page, the shop, search and the feed as before, and are asked for
or booked through Requests. Kronk takes no payment: the seller says how to
pay in the shop, and accepting is the agreement.

Not built: a Huddle call link for online appointments (in the design).

## Lessons

Tal, 2026-11-22: people should be able to post a tutorial, a music lesson
or a video that teaches something and earn from it, with the price theirs to
set, or left to the person paying, or a donation, while Kronk still takes
no payment (decisions.md, 2026-11-22).

A lesson is a listing (`offering: 'lesson'`) with a lesson behind it:
uploads (videos, recordings, pictures; `listing_lesson_media`, up to 20,
apart from the photos) and notes (`listings.lesson_body`). Everyone who can
see the listing sees its photos, title, price and **What people will
learn** (the description), and how many of each upload it has ("2 videos ·
notes"). The lesson itself opens (`Listing#lesson_unlocked_for?`) for:

- the seller;
- everyone who can see the listing, when it is **Free** or **Free, for a
  donation** (`Listing#lesson_open?`; a donation lesson shows **Support
  {name}** with how to pay them under it);
- anyone whose request to unlock it the seller accepted, while they can
  still see the listing.

**Unlocking** is a request (see Requests). The page says how to pay the
seller (`listings.pay_details`, **How to pay you** in the composer: PayID,
bank details, PayPal.me, a Ko-fi link), and **Unlock** sends the request,
with a note ("Paid by PayID") and, on Pay what you want, what they say
they'll pay (`listing_offers.amount_cents`). The seller hears it in Nudges
(`wachuneed.offer.made`, **See requests**), and the request card says
**Asks to unlock this lesson** with **Let them in** and Decline. Whether
they paid, or talked it over, is the seller's to judge. Letting someone in
sends `wachuneed.offer.accepted` (**View listing**), and the lesson opens.
A declined person can ask again; someone let in can't ask twice, and a
free or donation lesson has nothing to ask. Letting someone in never
reserves the listing.

The serializer (`lesson` on the listing's detail) sends the notes and the
uploads' addresses only to someone who may open it. An upload's address
works for whoever has it, so someone let in could pass a file on: the lock
keeps a lesson to the people the seller chose, it doesn't stop them sharing
it.

Not built: paying by card in Kronk with the lesson opening on payment
(Stripe Connect; a change to "Kronk does not broker payment", for Tal);
the same lock on a Cinema film, a Booth set or a Kronikle; taking someone
back out of a lesson.

## Tickets

A listing that sells seats (`offering: tickets`; Tal, 2026-11-09:
"Both linked, but also someone might be using a separate platform so a
link to that would be necessary").

- **Dates** (`listing_ticket_dates`): each a start, an optional end, a
  place and how many seats (none when sold elsewhere), up to
  `ListingTicketDate::MAX_PER_LISTING`. Sent whole as `ticket_dates` on
  create and edit (a row with an `id` changes that date);
  `Wachuneed::TicketDates.sync` keeps them. A date with accepted tickets
  can't be removed (422).
- **A Kalendar event for each date**, the seller's, with the listing's
  title, description and place, Konnected to the listing (the Konnect
  grid gains Wachuneed → Kalendar as a link). Its Status is at the
  listing's reach and written quietly, without fan-out, since the
  listing's own feed card announces it; title, description and reach
  follow the listing when it is edited.
- **Asking.** On the listing page the upcoming dates are cards to pick,
  each with the seats left (`ticket_dates_field.tsx`); **Ask for tickets**
  sends the date (`ticket_date_id`), the ticket type and how many. A
  request needs a date that is still ahead with room; several requests by
  one person are allowed. The request carries the date's time, so once
  accepted it shows in both people's Kalendars like a booking.
- **Seats** are taken when the seller accepts (`ListingTicketDate#seats_left`
  counts accepted requests); accepting more than are left is refused.
  Nothing waiting holds a seat.
- **Sold elsewhere** (`listings.ticket_url`): the dates still show, without
  seats, and **Get tickets** opens the link; nothing is asked here.

A shop is one seller's live offers on a page of their own, in Kollections
they name (Tal, 2026-10-12; Kommons "Market Layout"; named Kollections
2026-10-29). It is a view of
listings the seller already has, not a second thing to fill: a listing keeps
appearing on the one page and in the feed exactly as before.

- **Opening one** is a choice. Until you have a shop, Mine opens with
  **Open a shop** (it was **+** on the Ж menu in the Shops section from
  2026-10-21, Kommons "Open a shop button", until Shops became the one
  page's top row on 2026-11-16) (`/hub/wachuneed/my-shop`, `features/wachuneed/shop_edit.tsx`): a name, an
  optional line and picture (your avatar until you add one), your
  Kollections in the order you want (up to `ListingShop::MAX_SECTIONS`), and two
  settings. One shop per account. **Close shop** removes the page and its
  Kollections and leaves every listing up.
- **Kollections** (Tal, 2026-10-29; Kommons "Kollections",
  https://kronk.info/hub/kommons/p/117522474156930637) are lines of what
  the seller makes, in their own words: a line of tinctures, a line of
  creams. Underneath they are the shop's sections
  (`listing_shop_sections`; called Sections until then). The seller names,
  orders and removes them in **Shop details**. A listing sits in one or in
  none: the shop item composer asks **Section of your shop** (the listing
  composer does not, since 2026-11-08), and the shop page's **Arrange
  Kollections** changes it in place. Removing a Kollection drops its listings back to "Everything
  else".
- **The shop page** is `/hub/wachuneed/shop/<username>`
  (`shop_page.tsx`), the shop front. It is the standard detail page
  (`<KornerDetail>`; rebuilt on it 2026-10-13 after Tal found the first
  version out of Kronk spec). Hero: the covers of the shop's newest items
  (up to `ListingShop::PREVIEW_PHOTOS`; made from the listings, so there is
  no cover to upload, and no hero until an item has a photo). Title and
  subtitle: the shop's name and line. Facts line (`<KornerMeta>`): the
  seller, the place, how many listings. One action: **Message the seller**
  (same rule as on a listing, `can_message`). Then what the shop says of
  itself (about, how to pay, pickup and postage), its Kollections as pills
  that jump down the page when there is more than one, and each Kollection
  that has something in it as a row that scrolls sideways, the next tile
  peeking in (`<SpaceGrid layout='row'>`), ending with "Everything else". A
  shop with no Kollections shows its items in the ordinary grid. Wanted ads
  are not part of a shop.
- **The owner on their own shop page** sees every Kollection, empty ones
  too, each row ending in an **Add an item** tile (it opens the shop item
  composer; the new item lands in no Kollection until placed), **Add a
  Kollection** under the last row (Shop details, with a new one ready to
  name: `/hub/wachuneed/my-shop?kollection=new`), and **Arrange
  Kollections** in the action bar, which lists each row's items with a
  choice of Kollection beside them. A change saves at once, as the listing's
  own edit (`PATCH /api/v1/wachuneed/listings/:id` with
  `listing_shop_section_id`). The owner changes the shop from
  **Edit** on the Ж menu, and **+** there is **Add an item**: in your own
  shop and in the builder it opens the shop item composer, where everywhere
  else in Wachuneed it is **New listing** (the page registers a page action
  keyed `post`, which takes the + moon over; `page_action_context.tsx`).
  The page carries no Edit or Add button, except **Add an item** in the
  empty state.
- **Finding shops.** The **Shops** row along the top of the one page lists
  every shop with something on offer as a tile (`shop_card.tsx`, a
  `<SpaceCard>`). A shop's tile is made to look unlike a listing's (Tal,
  2026-11-16): Kronk purple rather than the card grey, wider with a
  landscape image (`<SpaceGrid wide>`), up to three pictures side by side
  (the shop's own, then the covers of its newest items) with the seller's
  avatar in the corner, its name, the place and how many listings, and a
  **Shop** chip where a listing says Offered or Wanted. A shop with no
  pictures shows the seller's avatar. (The row was a section of its own
  until 2026-11-16.) Mine has your own shop as the same card under **My
  shop** (Tal, 2026-10-13: a card in place of the See my shop / Edit shop
  buttons), two columns wide.
  Order in the row: your Mates' shops first, then the
  oldest shop first, up to 60. Search and paging are not built.
- **Who can see the shop** (`visibility`, the reach ladder, default
  everyone on Kronk; see Who can see it). Whoever can see it finds it in
  the Shops row and the one page, opens its page, and can message the seller from it,
  even without a listing (`ListingShop.messageable?`, read by the two
  Nudges gates). It is where a new item in the shop builder starts. The
  page lists only the items the visitor can see.
- **On a profile** only if the seller ticks "Link my shop from the Wachuneed shelf on my profile":
  the Wachuneed shelf on their profile carries a **Shop: <name>** link
  in its header (`components/profile_shop_link.tsx`, drawn by
  `shelf_drawn.tsx`). The shelf's cards are the listings the seller chose
  for it (the shelf's own picker); only listings posted to the feed can be
  on it, so a quietly added shop item is not. (Tal, 2026-10-14: with the
  other spaces, not under the profile header where it was.)

**API** (`Api::V1::Wachuneed::ShopsController`): `GET /api/v1/wachuneed/shops`
(every shop the caller can see with something they can see on offer),
`GET …/shops/:id` (by username or account id, a 404 when the caller can't
see it, with `sections`, the `listings` they can see and `can_message`). Both carry `preview_photos`,
the cover photos of the newest items. `GET …/shops/:id/profile` (`{ shop: null }` unless shown on
the profile), `GET /api/v1/wachuneed/shop` (your own, `null` until opened),
`PUT` (open or save; `sections` replaces the list in order; `visibility`),
`DELETE`.

## Who can see it

Whoever can see a listing or a shop can message about it (Tal, 2026-10-19:
"Anyone who can see the items, can message. If a shop is only visible to
mates, or even if an item within a shop is only visible to mates, thats
who can message., full control to seller"). Listings and shops each carry
`visibility` on the reach ladder (`Reachable`), chosen with the same
control as a post's reach (`<ReachDropdown>`). A listing can also be for
Krews (`krew_ids`, the same as an album's; `record_krews`,
decisions.md 2026-10-25): their members see it, and so can message about
it, whatever its reach. On Me, Mates or Orbit it can also be for, or kept
from, people by name (`record_people`, decisions.md 2026-11-19): Me plus
people is how a listing goes to just those people. Every listing composer
(listing, Offerings, shop item) offers Krews and People. Shops have no
Krews.

- **Me** (`self_only`): only the seller. This also pauses an item.
- **Mates**: the seller's Mates.
- **Orbit**: their Mates and their Mates' Mates (`Account#orbit_of?`).
- **Kronkverse** (`public`): everyone on Kronk. The default, and what every
  listing and shop made before this is.

Each is its own. An item's reach decides who sees it wherever it shows
(the one page, its page, search, the feed card, the profile shelf) and
who can message about it. The shop's decides who sees the shop page and can
message the seller from it, and is where a new item in the shop builder
starts; the item can then be set wider or narrower. A shop page lists only
the items the visitor can see. The listing composer and the shop item
composer have the control in their header; shop details ask
**Who can see your shop?**

`Listing#messageable_by?` is `visible_to?` for anyone but the seller, never
across a block either way.

**One door, not general messaging.** "Message the poster" passes the
listing to Nudges (`listing_id`, in the link's history state). The two
gates take it: `POST /api/v1/nudges/conversations` opens the chat, and the
first `POST …/messages` in it is let through, only when the listing is the
poster's, live or reserved, and the sender can see it
(`Listing.enquiry_from`). The message let through carries the listing's
link, appended if the sender didn't include it. Once a chat has a message
it carries on as any chat does. Without a listing, Mates, and anyone who
can see the seller's shop, can open the chat; anyone else is refused as
before.

This replaced `enquiries` (2026-10-12 per shop, 2026-10-17 per listing),
which set who could message apart from who could see. Those columns are
ignored and go in a later migration.

## The shop builder

`/hub/wachuneed/my-shop` is where a seller runs a shop (Tal, 2026-10-13:
a shop is for someone selling what they make, over time, and needs more
than a form for one-offs). It has two parts once the shop exists.

- **Items** (`features/wachuneed/shop_items.tsx`): everything you have on
  offer in one list. **Add an item**, **Edit**, and an availability switch
  on each row. Both open the shop item composer over the list. (**Copy**
  was removed 2026-10-14: Tal found it unneeded.) Up and down arrows on each
  row put the items in the order the shop page shows them (Tal, 2026-10-19),
  saved at once as the whole list (`PUT /api/v1/wachuneed/shop/order`,
  `listing_ids` top first, into `listings.shop_position`). An item not
  placed yet, such as one just added, comes first, newest on top.
- **Shop details**: the name, line and picture, your sections, and four
  things said once and shown on every item and on the shop page: where the
  shop is **based**, **about** it, **how to pay**, and **pickup and
  postage** (`listing_shops.based_in / about / payment / handover`).

**The shop item composer** (`shop_item_composer.tsx`; Tal, 2026-10-13: adding
to a shop was showing the same form as a one-off listing) is how a seller
fills the shop, one product after another. It is the standard composer
overlay (`<ComposeShell>`), not a page, and asks only what a product needs,
in this order: photos, name, price and availability side by side, the
section of the shop, description, and its variations. It does not ask
whether you are offering or looking, where the exchange happens, a
category, extras (Options), or whether there is only one (Tal, 2026-10-14):
a shop item is on offer and ongoing, the shop says where it is based, and
a new item is filed as Art (`creation`). An item that had a category,
extras or one-off set on the listing form keeps them when edited here.

- **Add another after this one** keeps the composer open after saving, on a
  clean form that keeps the section and category, and says what was just
  added. That is the quick way through a product list.
- **Take this item down**, at the foot when editing, asks first
  (`useConfirmDialog`) and closes the listing as the listing form does.
- Which composer is open is in the address: `/hub/wachuneed/my-shop?item=new`,
  `?item=<id>` to edit. The shop page's **Add
  an item** links to the first, and Back or Cancel closes it.
- The photos part (`listing_photo_field.tsx`) is shared with the listing
  form.

The listing form (`/hub/wachuneed/new`, and **Edit listing** on an item's own
page) still opens a shop item, since it is a listing; it no longer has a
shop mode.

A shop item is an ordinary listing underneath, so it shows on the one page and in
search like any other, and a shop can hold one-offs too. What the builder
adds to a listing:

- **Ongoing** (`listings.ongoing`): something you keep selling, not a
  one-off. Its page asks **How many**.
- **Availability** (`listings.availability`: `available | sold_out |
made_to_order`). Flipped by hand; nothing is counted. A sold-out tile says
  so.
- **Variations** (`listings.variants`, `listing_variants_editor.tsx`): what
  a buyer chooses between. **Add a variation**, name it whatever fits
  (Colour, Size, Design, Leather type), and add its choices one at a time
  (type one, then Enter or **Add**); each shows as a pill, and tapping a
  pill removes it. Up to `Listing::MAX_VARIANT_AXES` variations; their order
  is the order a buyer is asked. Every combination is then a **kind** with
  its own price and availability (`off` for one not offered), filled
  quickly with **Quick fill** (every kind alike, or by one variation). The
  listing's own price becomes the lowest kind's, and the tile says "From"
  when they differ. On the page the buyer picks a choice for each variation
  (`listing_variant_chooser.tsx`); one with nothing behind it cannot be
  picked. The section was called "Comes in" and took the choices as one
  comma-separated box until 2026-10-14, when Tal typed two colours with a
  space and got one. Two variations with the same name are one (Tal,
  2026-10-19: Colour added three times, a choice in each, showed three
  Colour rows): the editor says so under the second name, and
  `Listing.clean_variants` merges them, keeping the price of the kind they
  were part of.
- **Photos per choice** (`listing_photos.variant_value`): "What each photo
  shows" on the form. Picking that value on the page brings its photo to the
  front.
- **Quiet adding** (`listings.announced`): an item added from the builder
  posts nothing to the feed unless **Announce it in the feed** is ticked,
  then or later. An ordinary listing is always posted, as before.

Options (below) remain for add-ons that are not a kind of the item, such as
gift wrapping. The message **Message the poster** starts carries the kind,
any extras, the quantity and the total.

To pause an item, set who can see it to **Me** (see Who can see it).

Not built: counted stock, or a payment. A request is the order (see Requests).

## Options

A listing on offer can carry options: what a buyer may choose (Tal,
2026-10-12; Kommons "Functionality for Ordering Services"). An option is a
named group of choices, such as Length (30 minutes, 1 hour) or Size, and a
choice can **add** to the listing's price. The listing keeps one base
price; nothing replaces it.

- **Setting them** (`features/wachuneed/listing_options_editor.tsx`; out of
  the listing composer since 2026-11-08, so nothing currently sets them,
  until the shop item composer takes them): nothing shows until asked for. A row of suggestions fits
  the category (Offerings: Length, Style, Where, When; Stuff: Size, Colour,
  Condition, Pickup or delivery; Art: Size, Medium, Framing, Edition), plus
  **Something else**. Tapping one opens it as its own card, with the usual
  choices filled in where they are known. Up to `Listing::MAX_OPTIONS`
  options of `Listing::MAX_OPTION_CHOICES` choices.
- **Choosing** (`listing_options_chooser.tsx`, on the listing page): each
  option is a row of choices to tap, with what a choice adds beside it and a
  running **Total** when the listing has a price.
- **Then what.** **Ask for this** sends the seller a request with what was
  chosen (see Requests). **Message the poster** with something chosen opens
  the chat with the choices and the total already written in the message
  box, for the buyer to send or change (`writeComposerDraft` in
  `hooks/useComposerDraft.ts`).
- **Stored** as JSON in `listings.options`, cut to shape and limits by
  `Listing#options=`. Sent on create; on an edit they replace the set when
  present (an empty list removes them). Served on the detail response only.
  A wanted ad has none.

## Requests

A buyer asks for something on offer, and the seller accepts or declines
(Tal, 2026-10-19: "Choosing a kind and extras sends the seller a request,
and they can Accept or Decline it"). Kronk still takes no payment: an
accepted request is the two of them agreeing, and the rest is in their chat.

- **Asking.** On a listing page, under what can be chosen, **Ask for this**
  (`ask_for_listing.tsx`) sends the kind (a choice for every variation, and
  not one sold out or not offered), the extras and how many. It shows to
  anyone who can message the poster, on something live and on offer, never
  to the poster. One request waiting per buyer per listing.
- **Kept as asked.** The request keeps the choices, the extras with what they
  added, and the total at the time (`ListingOffer.ask`), so a later edit to
  the listing doesn't change it. The server works the total out; the page's
  own total is only shown.
- **Answering.** Mine (`requests_view.tsx`; a section of its own,
  `/hub/wachuneed/requests`, until 2026-11-16) lists what was asked of you, with **Accept**
  and **Decline** (which asks first) while it waits, then what you asked
  for, with **Take it back**. One flow card each. Accepting a one-off
  reserves it; an ongoing item stays up for the next buyer.
- **Nudges.** The seller is nudged that someone asked (to Mine), and
  the buyer when it is accepted or declined. All three are directed, since
  the buyer can be anyone who can see the listing.

**API** (`Api::V1::Wachuneed::RequestsController`):
`POST /api/v1/wachuneed/listings/:id/requests` (`variant`, `options` as
`[{ name, choice }]`, `quantity`, `message`), `GET /api/v1/wachuneed/requests`
(`as=seller`, the default, or `buyer`), and `POST
/api/v1/wachuneed/requests/:id/accept | decline` (the seller) or `withdraw`
(the buyer). A request already answered stays as it is.

Not built: a counter-offer (`amount_cents` is there for it), a message with
the request (the API takes one; the page doesn't ask), requests lapsing,
and counted stock going down on accept.

## Booking

Kommons "Goods & Services" (Tal, 2026-10-29,
https://kronk.info/hub/kommons/p/117522445809187696): "Message the user" is
a cop out for a service; a member should see when a naturopath can take
them, or book a ride at a time, from one place to another. Tal's answers
(on #2423, which held the first design): a listing is **built from parts**,
with templates as editable presets rather than one fixed mode; the seller
chooses how they are available (weekly hours, posted times, or both); an
accepted booking goes into both people's Kalendars; bookings and jobs are
built together.

Built: the parts and the seller's availability, booking against them,
accepted or declined on Mine, and accepted bookings in both people's
Kalendars.

- **Parts** (`Listing::BOOKING_PARTS`), each something the person booking
  gives: **A time** (`time`), **From and to** (`route`, two places on the
  Map, for a trip or a job) and **Their details** (`details`, what they
  need in their own words, asked with the seller's own line).
- **Templates** (`listing_booking_editor.tsx`, **How people book it** in the
  listing form, on offer only): **Ask for this** (no parts: today's
  request), **Appointment** (a time, an hour long, weekdays nine to five),
  **Job** (a time, from and to, and "What needs doing?") and **Open
  request** (a time and their details). A template only fills the parts
  in; the seller ticks parts on or off and changes anything. Which template
  it started from is kept as a label.
- **When the seller is free** (with A time): **How long** one booking takes
  (or no set length), **Weekly hours** (a day, from and to, in the seller's
  own time zone, kept with them) and **Times you post** (each a start,
  kept only while it is ahead). Either, both, or neither: with neither,
  people suggest a time.
- **On the listing page** (`listing_booking_summary.tsx`): how long it
  takes, the weekly hours (naming the seller's time zone when it isn't
  yours), the posted times in your own time, or "Suggest a time", and what
  else it asks for.
- **Booking it** (`booking_fields.tsx`, above **Book**, which takes the
  place of Ask for this): only the parts the listing has. **A time** is
  the free times for two weeks grouped by day, in your own time, with
  **Later times** for the next two (`GET
/api/v1/wachuneed/listings/:id/times`, `Wachuneed::BookingTimes`: the
  weekly hours cut into starts one booking-length apart, an hour when
  there is no set length, plus the posted times, less any time a booking
  waiting or accepted already holds); with no hours and no posted times
  it is **When suits you**, any time ahead. **From and to** is two pins
  dropped on the Map picker; only the seller sees them, and only on this
  booking. **Their details** is a box under the seller's own question.
  Book stays greyed until every part is given.
- **A booking is a request** (`listing_offers`, see Requests) with
  `starts_at`, `ends_at` (when there is a set length), `route` and
  `details`. The server checks every part is there and the time is still
  free (`ListingOffer#booking_given`). Unlike a plain request, one person
  can have several bookings of a listing waiting, and accepting one
  leaves the listing up for the next.
- **On Mine** a booking shows when, the from and the to, and what was
  asked; the seller accepts or declines as with any request. Once
  accepted, either of the two can **Call it off** (`POST
/api/v1/wachuneed/requests/:id/cancel`, which asks first): it becomes
  `cancelled`, its time opens again, and the other one is nudged
  (`wachuneed.offer.cancelled`).
- **In Kalendar.** An accepted booking with a time shows under Kalendar's
  **Me** for both of them, with the other person, until it is called off
  ([`kalendar.md`](kalendar.md), Bookings).
- **Stored** as JSON in `listings.booking`, cut to shape by
  `Listing#booking=` (unknown parts dropped, settings of a part left out
  dropped with it, bad hours and past times dropped); `{}` is a listing
  that is not booked. Sent on create; on an edit it replaces the whole
  thing when present and is left alone when absent. Served on the detail
  response only. A wanted ad has none. Since 2026-11-08 neither composer
  asks (the listing composer was cut to four fields): existing booking is
  kept and still works for buyers, and the editor
  (`listing_booking_editor.tsx`) waits for the shop item composer.

## Brands

Brands whose mission members have looked into and respect (Tal,
2026-10-27; Kommons "Reccomened brands space",
https://kronk.info/hub/kommons/p/117432251243226073). A section of
Wachuneed, not a korner of its own. A brand is not a listing: nothing is
sold through it, it has no reach, and it never reaches the feed.

- **Proposing one.** In Brands, + on the Ж menu is **Propose a brand**. It
  opens the brand composer over the list (`brand_composer.tsx`, on
  `<ComposeShell>`; `/hub/wachuneed/brands?brand=new`): a logo or picture
  (optional, `<PhotoDropZone>`), the name, its website (http or https; a
  bare `zorali.com` is sent as `https://zorali.com`), **Why we back them**
  (required: it is the point of the list) and an optional category from a
  fixed list (`WachuneedBrand::CATEGORIES`: Clothing, Art, Food and drink,
  Home and garden, Health and body, Outdoors, Something else). One brand
  per name, whatever the case. A new brand keeps a draft
  (`wachuneed`/`brand`). No Konnect row: a brand isn't Wachuneed's record
  to Konnect.
- **Backing.** Any member backs a brand once, from its page (**Back this
  brand**), and can take it back (**Backed · take it back**). The proposer
  backs it from the start and can't take that back; taking the brand down
  is how they withdraw it.
- **Listed or Proposed.** A brand shows in the Brands list once
  `WachuneedBrand::BACKERS_TO_LIST` members (3, the proposer counted) back
  it. Until then it is under **Proposed** (`?show=proposed`), so people can
  find it and back it; its tile says "1 of 3 backers". Brands lists A to Z,
  Proposed newest first; nothing is ranked. If a backer takes their backing
  back and a brand falls below three, it goes back to Proposed.
- **A brand's page** (`/hub/wachuneed/brands/:name`, by name,
  `Kronk::NamedLink`; an old number still opens it; `brand_page.tsx`) is
  the standard detail page (`<KornerDetail>`): the picture as the hero, the
  name, then a facts line with its website (opens in a new tab,
  `rel="noopener noreferrer nofollow"`), the category, how many back it and
  who proposed it. A brand still gathering backers says how many more it
  needs. Then why we back them, and the faces of who backs it, first to
  back first (up to `WachuneedBrand::MAX_FACES`).
- **Changing or taking it down.** The proposer edits from **Edit** on the Ж
  menu (`?edit=1`, the same composer), which ends with **Take this brand
  down** (asks first). Taking it down deletes it and its backings.
- **Moderation.** Staff who handle reports (`manage_reports`) see
  **Remove** on any brand's page; it does the same as a take-down
  (`WachuneedBrandPolicy`). There is no report button; a brand that
  shouldn't be there is taken down after the fact.
- **Who sees them.** Every signed-in member, except brands proposed by
  someone who blocks you. No reach to pick.
- **Nudge.** The first time a brand has the backers it needs, its
  proposer is nudged: "Ana backed your brand, and it is in Brands now",
  opening the brand (`wachuneed.brand.listed`, directed, once per brand:
  `wachuneed_brands.listed_at`).

**API** (`Api::V1::Wachuneed::BrandsController`,
`BrandBackingsController`, serialized by `REST::WachuneedBrandSerializer`):
`GET /api/v1/wachuneed/brands` (listed, A to Z; `status=proposed` for the
rest, newest first; `category=` narrows either; up to 120),
`GET …/brands/:id` (adds `backers` and `picture_id`), `POST …/brands`
(`name`, `url`, `why`, `category`, `picture_id`: your own unattached
upload), `PATCH …/brands/:id` (the proposer; 403 otherwise),
`DELETE …/brands/:id` (the proposer or staff), and
`POST | DELETE …/brands/:id/backing`. Every brand carries `backers_count`,
`backers_to_list`, `listed`, `backed` (you back it), `can_edit` and
`can_remove`. A bad address is a 422 that says so.

Not built: the split the proposal floated between friends' brands and
larger ones, searching brands, a category filter in the app (the API has
one), and Kronk search.

## Feed and profile

A live listing gets a companion `Status` from `Wachuneed::PublishListing`
(`visibility` the listing's reach, `source_korner: 'wachuneed'`, linked by
`listings.status_id`). That is what puts the `wachuneed_card` in the feed and on
the seller's profile. Drafts never get one. Changing the listing's reach
moves the card with it (`PublishListing#rescope`), and a narrowed card leaves
the home feeds of those who can no longer see it. There is no Krew-only
listing.

The card shows the listing's photos in the same strip as the listing page,
cropped to 4:3, so they can be looked through without leaving the feed. The
strip scrolls sideways natively, so the home feed's scope swipe leaves it
alone, and a tap anywhere on the card still opens the listing.

Listings are searchable through `Kronk::Search` as `wachuneed_listings`;
a hit shows only to whoever can see the listing (`PolicyFilter`).

## Data

- **`listings`**: `title`, `description`, `category`, `subcategory`, `kind`
  (`offer | wanted`, default `offer`), `price_cents`, `price_currency`
  (3 letters), `location` (free text), `state`, `closed_at`, `status_id`.
- **States** (`draft | live | reserved | closed`) only move forward: an
  update may move a listing on (a draft goes live) but never back.
  Reopening a closed listing means a new row. `Listing#close!` sets
  `closed_at`.
- **`listing_photos`**: ordered links to `MediaAttachment`, up to ten. The
  media belong to no post, so `Vacuum::MediaAttachmentsVacuum` excludes them
  from its sweep of unattached uploads.
- **`listing_lesson_media`** (`ListingLessonMedium`): a lesson's uploads, in
  order, up to 20; kept from the vacuum the same way. `listings.lesson_body`
  holds its notes (a lesson only) and `listings.pay_details` how to pay the
  seller (anything on offer, shown with a lesson).
- **`listings`** also carries `ongoing`, `availability`, `announced`,
  `variants`, `options` and `booking` (see The shop builder, Options,
  Booking), and
  `visibility` (integer enum `public 0 | mates 1 | orbit 3 | self_only 4`,
  as ArtPiece; see Who can see it). `enquiries` is ignored, to be
  dropped.
- **`listing_shops`**: one per account. `name`, `description`,
  `media_attachment_id` (the picture, excluded from the unattached-media
  sweep), `visibility` (as listings), `show_on_profile` (`enquiries` is
  ignored, to be dropped). **`listing_shop_sections`**: `name`
  and `position`. `listings.listing_shop_section_id` places a listing; it has
  no database foreign key and is cleared by the model.
- **`listing_offers`**: a request (see Requests). `quantity`, `choices`
  (`{ variant: [...], options: [{ name, choice, extra_cents }] }`),
  `total_cents` and `price_currency` as asked, an optional `message`, a state
  (`pending | accepted | declined | withdrawn | expired | cancelled`) and
  `responded_at`. A booking adds `starts_at`, `ends_at`, `route` (`{ from,
to }`, each `{ lat, lng, name? }`), `details`, `cancelled_at` and
  `cancelled_by_id`; a partial index on (`listing_id`, `starts_at`) over
  waiting and accepted ones finds held times. `amount_cents` is for a
  counter-offer, which nothing makes yet. `accept!` reserves a one-off
  that isn't booked. The model publishes `wachuneed.offer.made`,
  `.accepted`, `.declined` and `.cancelled` on the korner event bus.
- **`wachuneed_brands`**: `account_id` (who proposed it), `name` (unique
  ignoring case), `url`, `why`, `category`, `media_attachment_id` (the
  picture, excluded from the unattached-media sweep), `listed_at` (when it
  first had the backers it needs). **`wachuneed_brand_backings`**: one row
  per member per brand (`wachuneed_brand_id`, `account_id`, unique).
- Media prefix `spaces/wachuneed/`.

Old URLs (`/market`, `/hub/marketplace`, `/hub/martketplace`) 301 to
`/hub/wachuneed`. The korner was briefly renamed mARTketplace in July 2026 and
returned to Wachuneed, slug and all, on 2026-09-07.

## Open

- **Counter-offers.** A request is at the asked price; offering less
  (`listing_offers.amount_cents`) is not built.
- **Booking, still to build** (see Booking): a marker for bookings on
  Kalendar's Spiral; reminders before it starts (Nudges has no scheduled jobs yet); days off
  on top of the weekly hours; how far ahead and how much notice. Undecided:
  a class or workshop that many people book into (one item with seats, or
  a Kalendar event Konnected to it).
- **Other interaction modes.** The older design also had `buy_now`,
  `buy_or_bargain` (or nearest offer) and `contact_to_discuss`. None exist
  in code beyond Ask for this and Message the poster.
- **Managing your listings.** Editing and taking down (closing) are built
  (above); there is still no way to reserve or delete a listing from the
  app, and no draft flow. The `auto_close_after_days` setting (default 90)
  is declared but nothing reads it.
- **"Or trade" flag.** Designed (a price plus "open to trade"), not built.
- **Location and Map.** A location is a Konnected Place. Undecided:
  whether listings show on Map, and how remote or digital services are
  marked.
- **Trust signals.** The design shows mutual Mates, shared Krews and time on
  Kronk beside a listing, with no stars or reviews (a real concern goes to
  Kommons). Not built.
- **Notifications.** The manifest declares none, though requests and
  brands nudge through the Nudges bus (`nudges.yaml`). The `notify_on_offer` and
  `default_publish_visibility` settings are declared but unused, and the
  feed card is always public whatever the latter says.
- **`subcategory`.** Unused; remove it or give it a purpose.

## History

Rewritten 2026-10-05 to describe what is built. Earlier designs and notes
(the full interaction-mode and reputation design, the half-done slug rename):
`git show 231cca937:docs/spaces/wachuneed.md`.
