# Profile

**Manifest:** `config/korners/profile.yaml` (`core: true`, mount `/@:acct`) ·
**Node:** `profile.view` in `config/kronk_nodes.yaml`

A profile is a person's space on Kronk: who they are and what they've posted.
It is a core space (the "Me" pillar), not a korner, so it
has no Hub tile and can't be tuned out of. This doc describes what is built.
Earlier designs are in git history (see [History](#history)).

## Routes

| URL                | What it is                                                                       |
| ------------------ | -------------------------------------------------------------------------------- |
| `/@:acct`          | The profile: block, Profile face, then their timeline                            |
| `/@:acct/mates`    | The block, then their Mates list (them and their Mates only)                     |
| `/@:acct/settings` | Your settings for this person (signed in only)                                   |
| `/@:acct/mateship` | What you and this Mate share (the two of them only)                              |
| `/@:acct/tagged/…` | A tag-filtered timeline. Not a face; it keeps its own route and draws the block. |

`/accounts/:id` works too. It mounts one component,
`features/profile/index.tsx` (`ProfileSpace`). Routes are in
`features/ui/index.jsx`.

**Redirects.** Old profile pages redirect rather than 404, because links to
them exist in the wild:

- `/posts` (the old Timeline face) → `/@:acct`.
- `/followers`, `/following` (and the `/accounts/…`, `/users/…` spellings) →
  `/@:acct`.
- `/featured`, `/with_replies`, `/media` → `/@:acct`.
- `/@:acct/nudges` → `/nudges`.
- `/@:acct/edit` → `/@:acct` (editing happens on the profile, below).
- On the server, `FollowerAccountsController` and `FollowingAccountsController`
  send browsers to `/@:acct/mates`, the Mates list (or, for someone who may
  not see it, a line saying so).

These retire **pages, not data**. The ActivityPub `followers`/`following`
collections and the REST endpoints (`/api/v1/accounts/:id/followers`,
`/following`) are untouched: federation and the Android app use them.

## The profile block

One identity block (`components/profile_block.tsx`) sits at the top. It is the
only place identity is drawn.

**Contents:** cover, avatar, display name, handle, lock icon, relationship tag
("You're Mates", "Blocking", …), and a row of actions, each a labelled
`<KornerPill>` (icon and word) in a `<KornerActionBar>`, which wraps on a
phone. They were bare icons in circles until 2026-11-19, and nobody could tell
what they did (Tal):

- the relationship button (`FollowButton`: Mate? / Mating… / Accept). Once you
  are Mates it shows nothing, here or anywhere else it is used;
- **Mateship**, for a Mate only: opens the [Mateship](#mateship) page;
- **Nudge**, a link to `/nudges/with/<accountId>`;
- **Post**, for a Mate only: post on their profile (the composer, aimed at
  them);
- **Rose** (see [`rose.md`](rose.md)), for a Mate only; "Rose sent" once
  today's has gone;
- **Share**, which opens the shared `<ShareSheet>`.

Counts: `N posts · N Mates · Joined <month year>`, plain text, not links, and under them the bio
(`AccountBio`; while designing your own, `components/profile_bio_field.tsx`).

The block starts below the top bar's fade (1.5rem under the Frame's first
row), and the avatar rides up over the cover's edge only when there is a
cover. A profile you can't see yet has no cover, and its picture and name
used to sit half under the bar (Kommons "Mateing page", 2026-11-08).

The way to someone's Wachuneed shop is not here but in the header of their
Wachuneed shelf (`components/profile_shop_link.tsx`; Tal, 2026-10-14).

**Deliberately left out** (Tal, 2026-09-15): the domain pill (Kronk isn't
federating, so naming the server is noise), "Followed by X, Y and 25 others",
the notify-me bell (retired), and the three-dot menu (became the per-person
settings screen).

## One page

Top to bottom: the block, the Profile face, then the person's timeline
(`AccountTimeline`, embedded). There is no title or switcher under the block
(Tal, 2026-10-18). This replaced a drum that turned between Profile, Timeline
and Mates faces, which had itself replaced a strip of seven unlabelled icons.
While you design your profile or see it as others do, the timeline is hidden:
those are about the Profile face.

### Deleted, not relocated

Media, Featured, Posts-and-replies and the per-person Nudges thread have no
replacement (2026-09-15). The timeline shows the person's posts. Nudges owns
conversations.

## The Profile face

`features/profile_shelves/index.tsx` (`ProfileFace`). Top to bottom:

1. **Owner toolbar** (own profile, while designing only): Save. There is no
   Log out here; it is in the /me hub (Tal, 2026-10-15).
2. **Mastodon fields** (`ProfileMeta`): the up-to-four name/value pairs from
   the account record (`fields_attributes`). These still federate and are
   separate from the profile Kuestion answers below.
3. **The profile board** (below).
4. **Make it yours** (`components/profile_prompts.tsx`; own profile, outside
   designing, never shown to anyone else; Tal, 2026-10-18). Dashed cards with
   a +, where things could go: one per korner you've posted in that has no
   shelf yet (up to four, most posts first; a tap puts the shelf on, as
   ticking it while designing does), **Say who you are** while no profile
   Kuestions are answered (it starts designing with the Kuestions open and in
   view), and **Design your profile**. Nothing is filled in
   for you; the cards suggest and you choose. They go once there is nothing
   left to suggest, unless the profile is still empty. Anyone else sees "This
   profile is quiet." on an empty profile.

The bio and the Joined · Posts · Mates line are in the profile block above
(Tal, 2026-10-15: the at-a-glance bar repeated the counts under the photo,
and the bio read as a loose, unformatted block).

### Country

Under the bio, two lines, each a First Nations Country: **Born on <name>
Country** and **Living on <name> Country** (Kommons "Introduce First nation
country display", @mangobee, 2026-10-23; born and living added 2026-10-30).
Both are optional, and each shows on its own line wherever the bio does, to
whoever can see the profile. Each opens that Country on the Map
(`/hub/map?country=<name>`). The one Country there was at first is where you
live, so anyone who had set it reads "Living on".

While you design your profile they are two fields under the bio, **Whose
Country were you born on?** and **Whose Country do you live on?**
(`components/profile_country_field.tsx`). Each suggests Countries as you type
from @mangobee's list (`components/first_nations_countries.ts`; 110 by state
and territory, given on the Kommons proposal on 2026-10-23 and replacing the
names first read off the Country map). Each suggestion shows its state or
territory, and the people it belongs to (the Noongar groups) or its other
name; typing that other name (Eora, Woiwurrung, Boonwurrung, Bininj, Yolngu)
finds it too. The open list's names come with it (every name anyone has typed
here or added on the map; `map.md`, First Nations Country). Any other name can
be typed, and joins that list. Each saves when you leave the
field, and a blank one clears it.

Each is a name and nothing else: `accounts.first_nations_country` (where you
live) and `accounts.first_nations_country_born` (60 characters each,
`Account::FirstNationsCountry`), sent through `update_credentials` and shown
on the account (`REST::AccountSerializer`, local accounts, hidden when
suspended). A trailing "Country" is dropped so it is never said twice.
Nothing about where someone is goes with them; the Map's pin is separate (see
`map.md`, First Nations Country, for the Country layer).

### The profile board

`components/profile_board.tsx`. Two zones:

1. **Identity**: the person's pinned profile Kuestion answers (see About
   you, below). Kronk's own are laid out by `<ProfileIdentity>` by what each
   answer is (short facts as a dot-separated
   stat line, lists as bare chips, long answers as folded prose, links as a
   link row), mostly without labels; members' Kuestions follow as
   question-and-answer tiles. Legacy told cards (the old free-text
   About / Note / Where-I-am blocks) still render as tiles here until they are
   converted.
2. **The shelf stack**: one shelf per `ProfileSection`, one korner per screen.
   Each shelf is a full-width band you swipe sideways through; vertical scroll
   moves between korners (`shelf_drawn.tsx`). A shelf with no posts renders
   nothing for visitors.

**Tiles** have sizes `s` / `m` / `l` / `xl`, stored in `settings.size` on both
`ProfileCard` and `ProfileSection`, so a field tile and a korner tile share one
vocabulary. Absent means "derive from the content". A tile can't be sized
below what its content needs.

**Editing** happens on the profile itself rather than a separate page
(decisions.md, 2026-08-14), and starts from the Ж menu: on your own
Profile face it carries **Design your profile** (a page action registered by
`features/profile/index.tsx`, which owns the editing state so the block and
the face edit together; Tal, 2026-10-13). A **Save** button on the face, shown only while editing, ends it. While editing,
everything edits where it already is: the cover and photo take a new
picture from the button on each, the name and bio become fields
(`profile_block.tsx`, `profile_bio_field.tsx`), and each saves as it
changes. There is no second copy of them in a form below. Hold a shelf's
header to lift and drag it; up/down buttons are the keyboard and
screen-reader path (`arrange_stack.tsx`). Under the shelves, **Korners on
your profile** shows every korner that can go there as a tile (glyph, name,
how many posts), the way Krew picks its korners; ticking one puts its shelf
on, unticking takes it off (Tal, 2026-10-15: actual options to choose
from, in place of a + that opened a list). Mastodon's `fields_attributes` aren't edited
here.

Each shelf has three owner-controlled orders: which korners are on, the order
of shelves, and (via `post_picker.tsx`) which posts appear and in what order.
`settings.order` is `newest`, `oldest` or `chosen` (with `order_ids`), plus
`pins` and `hides`. Shelves never copy posts; they resolve at read time through
`Api::V1::Accounts::Profile::SectionsController#statuses`, using each korner
manifest's `status_association`.

**Tagged in photos** (Tal, 2026-10-21) is the one shelf that isn't your own
posts: other people's album photos with you @named in the caption
(`settings.source: 'tagged'` with `korner_slug: 'albutts'`; the library
offers it as `albutts:tagged`, with a count). It is off until you put it on,
like every shelf; Make it yours suggests it once someone has tagged you,
and you hide or pick photos as on any shelf. Each photo still shows only
to people who may see it (`permitted_statuses_from_ids`). A shelf is named
by its key, `korner` or `korner:source` (`shelfKeyOf`).

### The Gallery

**The Gallery** (Kommons, "Adding users gallery of media they have uploaded",
2026-10-22) is the photos and videos from your ordinary posts: one small
square tile per post, two and a bit across (three on a wide screen), holding
up to four of its photos in a 2×2, with a play mark on a video and the count
of the rest on the fourth (mangobee, 2026-10-23: one photo per screen was too
big). It is picked by its source, not its render (`GalleryTile`). It leaves
out what has a home of its own: Albutts photos, Moments, replies, and a
korner's own posts (an Art piece, a Karporn listing), each of which has its
own shelf (`ProfileSection.gallery_statuses`). Audio isn't in it.

It is the one shelf that comes on by itself. Your first photo or video puts
it at the top of your profile (`PostStatusService#add_profile_gallery!`);
everyone who had posted one before got it from a backfill
(`20261023090000_backfill_profile_gallery_shelves`). After that it is a shelf
like any other: drag it lower, hide or pick its posts, or take it off, and
it stays off. Its key is `profile:media` (`settings.source: 'media'` with
`korner_slug: 'profile'`), and the library offers it first, as **Gallery**.
This is not the Media tab that was deleted (above): it is a shelf on the
board, not a second timeline.

`/settings/profile_sections` (`features/profile_sections_settings`) is a
second, list-style place to toggle and reorder sections.

### About you (profile Kuestions)

What someone says about themselves is their answers to **profile Kuestions**,
pinned to the profile. They replaced profile Fields on 2026-10-13; the
Kuestions side is in `docs/spaces/kuestions.md` ("Profile Kuestions").

- **Where you answer.** While designing your profile, **About you** sits
  under your answers: the profile Kuestions grid
  (`features/questions/profile_panel.tsx`, the same grid as the Kuestions
  Profile view), folded behind **Answer kuestions (N)** so it isn't all
  there at once, beside **+ Ask a profile kuestion**, which opens the
  Kuestions composer set to For profiles. What you ask is open to everyone
  on Kronk to answer on their own profile, and each tile says who asked
  it. Answering pins; each answer has its own reach and can be taken off
  the profile without losing it.
- **How it shows.** `GET /api/v2/kuestions/pinned?account_id=` returns what
  the viewer may see, in the owner's order. Answers to Kronk's own Kuestions
  (they carry the old field keys as `seed_key`) are laid out by
  `profile_identity.tsx` by format: short answers in a stat line, lists as
  chips, `longtext` as folded prose, links in a row, the birthday with its
  countdown, the location with its map. Answers to Kuestions members wrote
  are question-and-answer tiles below (`profile_kuestion_tiles.tsx`), at
  the answer's tile size.
- **Arranging them.** While editing, each answer can be dragged within its run
  (the stat line, the chip rows, the paragraphs, the links, the tiles;
  `arrange_group.tsx`), and a tile is sized from the button on it. Pinned
  answers have one order, so a move within a run takes the slots that run
  held and leaves the others put; the whole order is saved
  (`PATCH /api/v2/kuestions/pinned`), the size with
  `PATCH /api/v2/kuestions/:id/answer`. A paragraph tile never goes below
  `m`.
- **The move.** Migration `20261013100000_move_profile_fields_to_kuestions`
  turned each filled Field card into an answer, keeping reach, whether it
  showed, order and size. The cards were left in place and are no longer
  read; a card the answer couldn't hold (a birthday that isn't a date) stayed
  only on its card. Kalendar birthdays and the birthday nudge read the
  `birthday` answer, pinned and within reach.

This is deliberately separate from Mastodon's four `fields_attributes`, which
stay as they are for federation.

## Who can see a profile

Two layers, both on the reach ladder (Just me / Mates / Orbit / Kronkverse):

- **The whole profile:** `accounts.profile_visibility`, default Kronkverse,
  set in the Privacy screen (decisions.md, 2026-08-16).
  `Account#profile_visible_to?` is checked by the profile cards, sections and
  account statuses endpoints. A viewer who fails it sees the block in its bare
  form and a "You need to be Mates with this person to see more" prompt
  (`ProfileGatedHint`) instead of the face and timeline.
- **Each card and shelf:** its own `visibility`, via the `ProfileVisibility`
  concern on `ProfileCard` and `ProfileSection`. Kronkverse means signed-in
  local members, not the logged-out web.

The owner always sees everything.

**Seeing it as others do.** While designing your profile, a **See it as
others do** button sits beside Save (Tal, 2026-10-15: so people can check
who can see what; it is part of designing, so not a moon of its own). A bar
over the profile picks the circle (**Mates**, **Orbit**, **Kronkverse**) and
**Back to designing** ends it; the profile then shows
only what reaches that circle. It reads through the same endpoints anyone
else does, with `as=mates|orbit|kronkverse`, which the server honours only
for the owner (`ProfileViewAsConcern`): cards, pinned answers, shelves, and
each shelf's posts by their own reach. A circle the profile itself doesn't
reach sees nothing on the face. The profile block above (cover, counts,
bio) is not previewed: it shows as it does to you. The check is against the reach
scopes (`ProfileVisibility::AUDIENCE_SCOPES`), not a real member, so a
block or a Krew grant doesn't show in it.

## Posts from Mates

A Mate can write a post on your profile (Tal, 2026-10-06 and 2026-10-12;
Kommons "Post to a profile").

- **Writing one.** A Mate's profile block has **Post on <name>'s profile**
  beside Nudge and Rose. It opens the ordinary composer with "Posting on
  <name>'s profile" above it (`compose/components/profile_target_indicator.tsx`);
  the x there makes it an ordinary post again. The reach picker works as for
  any post, except that its narrowest rung is **Only on <name>'s profile**
  instead of Just me (below).
- **What it is.** Still the author's post (`statuses.profile_account_id`
  names the profile). It travels as any post of theirs does, and wherever it
  shows it says **On <name>'s profile**.
- **Where it shows.** On the owner's timeline, under their profile, with their own posts
  (`AccountStatusesFilter#with_profile_posts`). Who sees it there follows
  the author: everyone for a public one, the author's Mates for a narrower
  one, and always the author and the owner.
- **Only on <name>'s profile** (Tal, 2026-10-29; Kommons "Posting to mates
  profile"). Stored as `self_only` with `profile_account_id`
  (`Status#profile_only?`). It goes into **no** home feed (not the author's,
  not the owner's, nobody's), stream or search, and cannot be boosted. On
  the profile it is seen by **anyone who can see that profile**
  (`Account#profile_visible_to?`; never signed out), and by the author; the
  post page 404s for everyone else (`StatusPolicy#on_visible_profile?`).
  Comments under it take its reach and follow it. It takes no Krews and no
  added or removed people (the server drops them). The owner is still told,
  and people it mentions are told only if they can see the profile. It shows
  **Only on <name>'s profile, not in feeds** above it and a person, not the
  Just me lock, by its time; "Who can see this?" says the same. Since
  2026-12-13 a Me post written on your own profile is stored the same way
  (quiet, not hidden: [`feed.md`](feed.md), The reach ladder); it keeps the
  people it was kept from, and shows no "On <name>'s profile" line.
- **The owner is told** ("posted on your profile"), and can take any such
  post off from its menu, **Remove from my profile**
  (`DELETE /api/v1/statuses/:id/profile_post`). The post is not deleted; it
  just no longer sits on their profile.
- **Turning it off.** Privacy settings, **Mates can post on my profile**
  (user setting `profile_posts`, on by default). Off, the server refuses.

## The Mates list

**Mates only** (Tal, 2026-10-26: "mates list visible to their mates only").
`/@:acct/mates` shows the profile block and, under it, the person's Mates, to
the person themselves and to their Mates. Tapping the Mates count opens it;
the back chip returns to the profile. It was off from 2026-10-18 until this
was settled.

A Mate is a mutual follow (see [`feed.md`](feed.md) for how Mates work). Mates
is the only relationship a profile shows, to anyone, including the owner. A
one-way follow has no list and no count on a profile (Tal, 2026-09-04).
Pending requests to you live at `/mate_requests`.

**Not yet Mates.** Your own Mates list ends with your one-way connections,
each list left out when empty (`mates_tab/not_yet_mates.tsx`, from
`GET /api/v1/kommunity/not_yet_mates`). **Waiting on them** is who you asked,
or added before Mates, and who hasn't added you back. Its button withdraws
the request. **Not Mates yet** is who added you before Mates and was never
added back. Its button makes it mutual. Only the owner sees these. They took
over from the Rails Follows and followers page (Tal, 2026-11-24: merge it
into Mates), and `/relationships` now redirects to your Mates list.

**Who sees it.** The rule is held in three places that must agree:

- **Server** (`Api::V1::Accounts::MatesController#hide_results?`): the owner
  always gets the list. Anyone else gets an empty list (200, `[]`) unless they
  are signed in and `Account#mate?` them, the account doesn't hide its
  connections (`hide_collections`, which hides it from Mates too), doesn't
  block them, and its profile is visible to them
  (`Account#profile_visible_to?`, so a `self_only` profile hides it). Accounts
  the viewer muted or blocked are filtered out. Specs:
  `spec/requests/api/v1/accounts/mates_spec.rb`.
- **The count** (`components/profile_block.tsx`, `canSeeMates`): a link only
  when the viewer is the owner, or `relationship.mate` and the account's
  `hide_collections` is off. For anyone else it is plain text. The count
  itself (`mates_count`) is shown to everyone who sees the block.
- **The page** (`features/profile/index.tsx`): the same test; someone who
  may not see the list, who reaches the URL anyway, gets an `<EmptyState>`
  ("Only their Mates can see who their Mates are.").

The list is plain and paginated (`features/mates_tab/`):

- `useMatesList()` resolves the handle with `accounts/lookup`, then pages
  through `GET /api/v1/accounts/:id/mates`. Results are full
  `REST::AccountSerializer` records, paginated by Follow row id in the `Link`
  header.
- Each row is the shared `<Account>` row, under a `.korner-section-heading`
  and a `<BackToKorner>` chip. Loading, empty and error are `<LoadingState>`
  and `<EmptyState>`; "Load more" is a `<KornerPill>`.

Not to be confused with `GET /api/v1/accounts/:id/matuals` (Mates in common, a
capped preview).

**The Mates count** is `account_stats.mates_count`, kept by `Follow` callbacks.
It read 0 for every account until `BackfillMatesCount` (2026-09-15) set the
starting values; the column had been added with a "follow-up recount" that
never ran. `spec/models/follow_spec.rb` locks the callbacks. Lesson: a
migration that says "will be backfilled later" isn't finished.

## Mateship

`/@:acct/mateship` (`features/mateship/`) is what you and one Mate share,
and your settings for them (Tal, 2026-11-19 and 2026-11-20). It opens from
the **Mateship** pill on their profile and from
the "Mates" marker on a row in a Mates list or Kommunity → Mates
(`<Account markMates>`, which links there).

- **Mates since**: the date, and how long, from the later of the two
  `Follow` rows, which is when the request was accepted.
- **Mates in common** (Matuals), as tiles that open each profile. Hidden when
  the Mate hides their connections, as the Matuals row is.
- **Krews you're both in**, **Events together** (both said Going; coming up
  first) and **Projekts you're both in**, each a section that is left out when
  empty. A projekt brings its own Krew, so it shows under Krews too.
- **What you see from {name}**: a list, one row each for their plain posts
  (`posts`, the Feed icon) and each korner whose cards reach a feed, plus
  **Nudge me when they post** (the `Follow`'s `notify`, the Nudges icon).
  Each row is the space's icon, its name and a switch, as in Settings →
  Korners, and a row turned off greys down (Tal: a list of icons and names,
  not a block of text). Turned off, that kind of post from them
  leaves Home, Kommunity and Kronkverse (`mate_tune_outs`,
  `Kronk::MateTuneOutGate`); they aren't told. `PATCH
/api/v1/accounts/:id/mateship` takes `korner` + `shown`, or `notify`.
- **What {name} sees of yours**, read-only: which reach tiers and Krews
  reach them, and that the People row leaves them out of one post.
- **Quiet** (mute), **Your private note**, and **Ending it**: Remove Mate
  (confirmed), block (confirmed; it ends the mateship) and report.

It is `<Stage>` + `<KornerDetail>` (the Mate's cover, or an accent wash, with both faces as the hero; Nudge as the one
pill), `<SpaceGrid>`/`<SpaceCard>` sections and `<EmptyState>`.

**Only the two of them.** `GET /api/v1/accounts/:id/mateship`
(`Mates::MateshipService`) answers 404 to anyone who isn't the account's Mate,
and the page sends them back to the profile. Every record is one the viewer
can already see (`Event.visible_to`, `Freethedream::Project.visible_to`, Krews
they're in). It shows shared things, never measures: no counts of froths,
messages or visits between the two (decisions.md, 2026-11-19). Specs:
`spec/requests/api/v1/accounts/mateships_spec.rb`,
`spec/system/mateship_spec.rb`.

## Verification

Two layers, each a small tick on the profile, and only there (Tal,
2026-12-11; decisions.md, Verification). One verification on a layer is
enough for its tick; someone verified on both shows the glaucous one only.

| Layer    | Tick     | How                                                       |
| -------- | -------- | --------------------------------------------------------- |
| Kronk    | purple   | A Mate taps **Verify** on your profile                    |
| Anthemos | glaucous | You and they touch your Anthemos phones together (a bump) |

**Verify (Kronk).** `POST /api/v1/verifications` with `account_id`. Only a
Mate (`not_mates` otherwise, and for yourself), and not someone who has
blocked you.

**A bump (Anthemos).** One phone acts as a card, the other reads it. Both
sign

```
kronk-bump-v1
<reader link id>
<card link id>
<reader account id>
<card account id>
<nonce, 16 to 128 characters>
<bumped at, epoch seconds>
```

with the key Kronk knows for each phone (`AnthemosLink`, the same keys that
sign live location; map.md, Live location). The reader posts both
signatures (`POST /api/v1/verifications/bump`: `link_id`, `other_link_id`,
`nonce`, `bumped_at`, `signature`, `other_signature`). Kronk refuses:

- a signature that doesn't check (`bad_signature`), including one phone
  signing for both;
- a time more than two minutes from its own (`stale`);
- a nonce it has seen before (`used_nonce`);
- a bump with yourself, with an account that is suspended or not local, or
  where either has blocked the other (`not_available`).

It then records an Anthemos verification each way, so each has verified
the other, and keeps the bump (`InPersonBump`) with both signatures and
both public keys as they were. That evidence still proves itself after a
phone is unlinked, and can later become a credential the member holds in
their pod.

**Withdrawing.** `DELETE /api/v1/verifications/:account_id` (`layer`,
default `kronk`) takes back yours of them on that layer. The row
(`AccountVerification`) stays, marked withdrawn; verifying again renews it.

**Reading it.** `GET /api/v1/accounts/:id/verifications` gives every
signed-in member `tick` (`anthemos`, `kronk` or none), each layer's `count`
and `verifiers` (your Mates first, then the most recent),
`verified_by_you` per layer, and `can_verify` (you are their Mate and
haven't verified them on Kronk). It leaves out suspended accounts and
anyone you blocked or muted; someone who has blocked you shows none.

**On the profile.** The tick sits after the name in the profile block's
heading (`components/verification_tick.tsx`): purple (`--verified-kronk`,
Kronk purple itself, not the member's accent) or glaucous
(`--verified-anthemos`), nothing when unverified. It opens
`/@acct/verified` (`features/verified/`), who verified them in two lists,
With Anthemos and On Kronk, where a verification you gave can be withdrawn.
**Verify** is a pill on the Mateship page, since only a Mate can give it;
once given it reads **You verified them** and opens that page.

**Not built yet:** the Verify screen in Anthemos; the card path for people
without an Android phone (an Android phone reads an NFC card they carry, one
direction).

## Per-person settings

`/@:acct/settings` (`features/profile_settings_per/`) is your settings for one
person, reached from the Ж menu's Settings while you're on their profile. It
has: mute, block, your private note about them, and report. On your own
profile it points you at your account's Privacy settings instead. **For a
Mate it sends you to the [Mateship](#mateship) page**, where their settings
live (decisions.md, 2026-11-20).

**Unmate lives only on the Mateship page.** No list row, hover card, profile peek card or
profile block offers it: `FollowButton` and the peek card's `MateIconButton`
render nothing for someone who is already your Mate. Ending a Mateship is a
deliberate act on one person, not a button beside every name in a list
(Kommons proposal
[#117481297515130656](https://kronk.info/hub/kommons/p/117481297515130656),
2026-10-25).

## Me (`/me`): the dashboard

`/me` is a dashboard of what's recent around you (Tal, 2026-12-10 and
2026-12-11), with the wheel it used to be still round your avatar in the
middle (Tal, 2026-12-13; `features/me_hub/`). It is built on Kronk's
shared `<Dashboard>` (docs/design.md, Platform primitives), which the Krew
page uses too (Tal, 2026-12-15).

```
   [k][k][k][k][k][k]      pinned, then recent korners,
   [k][k][k][k][k][k]      two rows of small icons
  ┌────────┐    o  o    ┌────────────────┐
  │ Nudges │  o (you) o │ Around you now │
  └────────┘    o  o    └────────────────┘
  ┌──────────────────────────────────┐
  │            Coming up             │
  └──────────────────────────────────┘
```

- **Centre: your avatar, with the wheel round it**, always showing (the
  shared `KronkWheel`): Mates, Settings, Switch, Sign out, Invite, Kronk,
  Timeline, and Admin for admins and moderators. Tapping your avatar opens
  your own profile, `/@{username}`, the page others reach, so there is no
  Profile spoke. It is still your own view of it (Design your profile in
  the Ж menu, no Mate button); "See it as others do", while designing,
  shows it as they would. Your photo changes there too, in Design your
  profile.
- **Top: your korners** (`korner_rows.tsx`), up to twelve in two rows of
  six: pinned ones first, then the ones you opened most recently (the
  recency the sidebar keeps in the browser, `kronk:korner-recency`). Each
  opens its korner and carries its unread count, as on the Hub. **Hold an
  icon** (or right-click it) to pin or unpin it. Pins are the per-person
  Hub order (`UserHubOrder`, `/api/v1/hub/order`), which nothing else
  reads.
- **Left: Nudges**: how many new notifications, then your latest four
  chats with their newest line. A tap opens it in Nudges; nothing is
  answered here.
- **Right: Around you now**: Mates' Moments that are live now, the Huddle
  when people are in it, Kuddles with people in them, and Mates sharing
  their live location with you. There is no "who's online": Kronk keeps no
  presence signal ([`nudges.md`](nudges.md)).
- **Bottom: Coming up**: events you're Going to, Mate requests waiting for
  you, and Roses you got today from someone you haven't sent one back to.

Each box reads APIs the app already has (`dashboard_data.ts`), and a
source that fails leaves its rows out, not the box. **When there isn't
room** for the boxes beside the wheel (a phone, or a narrow window), the
wheel takes its own row and Nudges and Around you now sit side by side
under it. **On a phone** they show faces and icons rather than lines of
text.

## Cutover

`BackfillTopKornersProfileSections` (`db/migrate/20260916100000_*`) gave each
existing local account a starting profile: up to three `ProfileSection` rows
for the korners they had posted in most. It skips any account that already had
a section, so it only wrote onto blank profiles. Owners rearrange from there.

## Open

- **Audit: duplicate controls.** The profile carried its own Log out, which
  duplicated Sign out in the /me hub; it was removed (Tal, 2026-10-15). An
  audit of the space should look for other controls that live in two places.

- **Old Field cards.** Field-keyed `ProfileCard` rows are unread since the
  move. Drop them, and the field keys from `CARD_TYPES` and
  `profile_field_catalog.ts`, once nobody needs to roll back.
- **Legacy told cards.** The old free-text card types are still in
  `CARD_TYPES` and still render. Convert them and drop the types.
- **Chrome.** The profile still renders in the legacy `Column`, not `Stage`
  with `<SpaceHeader slug='profile' />`.
- **Per-person settings gaps.** The plan also listed hiding their boosts,
  cancelling or accepting a pending request, and whether you accept roses from
  them. None are on the screen yet.
- **Mates list:** order (currently newest follow row first; by bond date,
  alphabetical or recent interaction are the alternatives), the bond date
  ("Mates since …", needs a subtitle slot on `<Account>`), a better empty state
  than "No Mates yet.", and what a deleted account shows as.
- **On someone else's profile,** should Mates lead with Mates in common?
- **Anthemos.** The direction is for self-shaped data (name, bio, avatar,
  credentials) to live in the person's Anthemos pod, with Kronk holding a
  pointer. Nothing is built. Prototype:
  `docs/prototypes/kronk-profile-redesign.html`.

## History

Rewritten 2026-10-05 to describe what is built. Earlier designs and notes
(the Mates navigation audit and its stages, the profile-creator build order,
the merged Mates tab doc): `git show 231cca937a00bf7bdbee9db6f25b6cbc541a8565:docs/spaces/profile.md`
