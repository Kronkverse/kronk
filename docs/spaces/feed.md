# Feed

**Node bucket:** `feed` (Kronk::NodeRegistry) · **Cross-cutting**: not owned by a single korner manifest.

Feed is the home screen: one continuous scroll where Kronk reads as one
thing rather than a set of separate tools. This doc covers what the feed
shows, who sees what, and how korners get into it. It describes what is built
as of 2026-10-05. Earlier designs are in git history (see [History](#history)).

## Nodes

Declared in `config/kronk_nodes.yaml`:

- **`feed.home`**: the feed itself, at `/home`.
- **`settings.feed`**: the feed's settings (`bucket: feed`), at
  `/home/settings`.

Feed is **one** destination, not a set of timeline tabs. Local, federated
and explore timelines are the same feed at a different width (a setting, not
a node). Bookmarks, froths and lists are your content, not the feed. The
composer is the global Post action. `feed.nudges` belongs to the Nudges
pillar.

## Who sees what

### Mates

There is no one-way following in the product. The only person-to-person
relationship is **Mates**: mutual, formed by request then accept.

- **The API:** `POST /api/v1/accounts/:id/mate` and `/unmate`, with
  `/api/v1/mate_requests` to accept or reject (`app/services/mates/`).
- **Underneath, it's still Mastodon's follow tables.** A pending request is a
  `FollowRequest`. Being Mates means two `Follow` rows, one each way
  (`Account::Interactions`). There's no Mate model.
- **No conversion at cutover.** Follows were never mass-converted. A
  leftover one-way follow is tidied up the next time either person sends a
  request.
- **What two Mates share** (when they became Mates, Mates in common, Krews,
  events and projekts) is the Mateship page, `/@:acct/mateship`, which only
  the two of them can open (docs/spaces/profile.md, Mateship). It is also
  where you choose what of one Mate's reaches your feed: their plain posts
  and each korner's cards, one switch each (`mate_tune_outs`, applied by
  `Kronk::MateTuneOutGate` beside the tune-in gate on Home, Kommunity and
  Kronkverse; decisions.md, 2026-11-20).

### The reach ladder

One scale, from narrowest to widest. It's used both for how far a post goes
and how wide a feed reads:

| Tier           | Who                      | `Status#visibility` |
| -------------- | ------------------------ | ------------------- |
| **Just me**    | The author; profile only | `self_only` (8)     |
| **Mates**      | Your mutual connections  | `mates` (6)         |
| **Orbit**      | Mates, and their Mates   | `orbit` (7)         |
| **Kronkverse** | Everyone on the instance | `public`            |

- **Just me** reaches no feed at all, not even the author's own home feed,
  and sends no mention or quote notifications. **It is quiet, not hidden**
  (Tal, 2026-12-13): a new top-level Me post with no Krews or added people
  is stored as **Only on <your> profile** (`profile_account_id` = the
  author), so whoever can see the profile sees it there, less anyone kept
  out, and the author's Me width lists it. Older Me posts have no profile
  and stay the author's alone. With Krews or added people, Me is theirs, as
  before. Korner records are quiet the same way (a `quiet` flag on those
  with a reach of their own, `Reachable`); decisions.md 2026-12-13 lists
  where Me is still only you. Written on a Mate's profile, the same `self_only` is **Only on
  <name>'s profile**: still in no feed, but seen on that profile by whoever
  can see it ([`profile.md`](profile.md), Posts from Mates).
- **The old Mastodon visibilities are retired** as choices. The composer
  hides `unlisted`, `private`, `direct` and `limited`, and old rows were
  folded at cutover (decisions.md, 2026-08-28 and 2026-09-16). Slot 5 is
  empty (it was `krew`) and is not renumbered.
- **Orbit is computed live**, with an EXISTS query or subqueries
  (`Account::Interactions#orbit_of?`, `Reachable.visible_to`). There's no
  maintained set (see [Open](#open)).
- **Where it's enforced:**
  - reads in `StatusPolicy#show?` and `AccountStatusesFilter`;
  - fan-out in `FanOutOnWriteService`;
  - the shared rule in `app/models/concerns/reachable.rb`.

### Krew is a separate axis

Krew is not a rung on the ladder. A post has **exactly one** reach tier
**and**, separately, **any number of** krews (`statuses_krews`). Its audience
is _the tier's audience_ **plus** _the members of those krews_, so "Mates and
Krew X" is a valid audience. `krew` is not a visibility value on any model.
The main composer, Moments and Albutts all offer it through the shared
`reach_dropdown.tsx` (`krewSingleSelect` for Moments). Decision:
decisions.md, 2026-08-09.

### Per-post audience

On top of the tier and krews, the author can add or remove specific people
on their own posts:

```
audience = tier  +  krews  +/−  people
```

- **Public is a true broadcast.** People can only be added or removed on the
  gated tiers (Mates, Orbit, Just me). A Kronkverse post can't be narrowed
  person by person, because that would only pretend to be private.
- **Storage:** `status_audience_grants` and `status_audience_exclusions`,
  enforced in `StatusPolicy`. An exclusion beats every grant.
- **Readout:** `GET /api/v1/statuses/:id/audience` (owner only) says who can
  see a post.
- **Editing afterwards:** `UpdateStatusService` accepts a changed tier,
  krews, and people, and reconciles who has the post in their feed.
- **`self_only` plus added people** is how you post to specific people,
  replacing Mastodon's `direct`. It reaches the author's own home feed too,
  as `self_only` plus a Krew does.
- **Korner records take people too** (films, kars, kronikles, art pieces,
  listings): `record_people` (Kronk::PeopleAudience), the same rules, read by
  `Reachable` and copied onto the record's feed post. Their composers send
  `audience_grant_ids` / `audience_exclude_ids` beside `krew_ids`; the owner
  reads them back as `audience_people`. Albums keep their own add-only
  viewers.
- **One picker.** `<ReachDropdown>` draws the People row and panel
  (`AudiencePeoplePanel`) for any composer that passes `people` +
  `onPeopleChange`, so a change to it reaches every composer.

Decisions: decisions.md, 2026-08-28 and 2026-11-19.

### Comments

A reply is a **comment**, whether it answers a post, another comment, or
your own post. It takes the reach of its thread's root post. You can't write
a Mates-only comment under a public post, or a public comment under a private
one (Tal, 2026-09-14).

- **It's applied when the comment is written,** not when it's read
  (`PostStatusService#inherited_comment_visibility` via `Status#thread_root`).
  The client's choice is ignored. Older replies keep the reach they had: 84 on
  the live instance were narrower than their root, and recomputing at read
  time would have published them.
- **The composer hides the reach picker** when replying.
- **Nothing tags the person answered.** Neither the composer nor the comment
  box under a post puts "@name" in front; the parent's author is told by the
  reply itself (`status.replied`, `PostStatusService#publish_reply_nudge!`).
- **You can tag a Mate in a comment.** Typing `@` and a name in either
  comment box under a post offers your matching Mates, and picking one puts
  their handle in (`CaptionTextarea`, the same box album captions use). See
  [Mentions](#mentions).
- **A korner post opens as its card.** The post page picks the same card the
  feed does (`components/korner_cards.tsx`) and leaves the text out with it.
- **Long text folds behind _Read more_ in the feed, and opens in place.** The
  button unfolds the card where it is; it doesn't go to the post's page. The
  post's own page never folds (`detailed` on `components/status.jsx`).
- **The home feed shows no replies at all**
  (`FeedManager#filter_from_home`). Search labels a comment as a Comment.
- **A comment never appears as a post.** It has no page of its own: its
  address opens the post at the top of its thread with `?comment=<id>`, and
  the comment section marks that comment, opens the branch above it and
  scrolls to it (`features/status/index.jsx`, `status_replies.jsx`). So any
  link to a comment — its time, a nudge, push, search, a shared link — lands
  in the right place. If that post is gone, the page says so and doesn't show
  the comment (Tal, 2026-11-09).
- **No list shows a comment as a post.** Besides Home: a Krew's Posts,
  profile shelves, the quotes list, hashtag and link timelines, the
  hashtag stream and followed hashtags into Home all leave replies out.
  **Froths and Bookmarks** list what you frothed or bookmarked, so a comment
  there shows as the post it is on, once, with a line above naming it
  ("You frothed a comment on this") that opens the post at that comment
  (`KronkCommentsAsPosts`, `kronk_comment_id`, `StatusCommentLabel`). A
  comment whose post is gone, or that you can't see, is left out.

### Reposts

A **repost** is a quote post: your words above someone's post, embedded
(Tal, 2026-11-08). **Repost** on a post's action bar opens the composer
with the post attached (`quoteComposeById`). It replaced the retired boost,
and new quote posts, retired on 2026-09-13 (#1848), are back.

- **Anyone who can see a post can repost it.** For Kronk's own posts the
  author's quote-approval policy doesn't apply
  (`Status#quote_policy_for_account` answers from `StatusPolicy#show?`);
  federated posts keep Mastodon's rules. `Quote#validate_visibility` allows a
  non-public local post to be quoted.
- **A repost reaches only people who could already see the original.**
  `PostStatusService#cap_repost_reach!` gives a repost of a narrower post the
  original's reach tier and its Krews, and drops added people, so a
  Krew-only post stays Krew-only inside it. Reach alone isn't enough (your
  Mates aren't the author's), so `StatusPolicy#show?` hides a repost from
  anyone who can't see its original, and `FeedManager#push_to_home` keeps it
  out of their home feed. Public originals cost nothing on either path.
- **The original is drawn inside the repost** for those who can see it
  (`REST::BaseQuoteSerializer`, `StatusFilter`).

### Mentions

**You can only tag your Mates** (Tal, 2026-10-29: "users should only be able
to tag their mates").

- **Suggestions are your Mates only.** Typing `@` and a name in the
  composer, a comment box or an album caption offers your Mates whose
  username or display name has it, names that start with it first
  (`apiSearchMatesToMention` → `GET /api/v1/nudges/mates?q=`). Nobody else
  is suggested.
- **Only a Mate is told.** The "mentioned you" nudge (`status.mentioned`,
  `Kronk::MentionNudges`) goes to Mates of the author who can open the post,
  once each: for a new post from `PostStatusService`, for the people an edit
  newly names from `ProcessMentionsService`. Typing a non-Mate's handle
  nudges no one.
- **Still Mastodon underneath.** A typed handle of any member still becomes a
  mention link in the post, and the engine still writes a legacy `mention`
  notification for it. That one shows only in the legacy archive, not in
  Nudges, and doesn't push (`Nudges::PushPreferences.skip_legacy_push?`).
- **Tagging people in a photo is the same.** The Tag people pickers (a
  post's photo in the composer, `TagPeopleModal`; tagging in a photo you
  can see, `SelfTagModal`; a Moment, `MomentsTagPeoplePanel`) offer your
  Mates only, through the same search, and `POST /api/v1/media/:id/tags`
  refuses anyone but yourself or a Mate (422, "You can only tag your
  Mates."). Tags made before 2026-10-29 stay. Albutts tags with an @name in
  a caption, so it follows the rules above (albutts.md, Tagging people).
- **Who is tagged shows as faces** (Tal, 2026-12-13), under the post and in
  the photo viewer alike: `<PeopleRow named>`, no "With:" and no names.
  Hover or tap a face for the name. In the viewer your own tag keeps its x.

### The composer's draft

The post composer keeps drafts like every composer (`design.md`, Drafts;
korner `feed`, kind `post`), with the Drafts row above the box
(`compose/components/compose_draft.tsx`). Only a plain new post, as the
composer opened: never a reply or an edit. A draft only fills an empty box,
so a composer opened with a mention keeps it. Posting deletes the draft.
Files dropped on another page's own drop zone, such as an album's,
are that page's alone: the app-wide drop handler in `features/ui/index.jsx`
only takes a drop nothing else handled.

### Formatting

A post understands **bold** (`**text**`), _italic_ (`*text*`) and bulleted
lists (lines starting `- ` or `* `), nothing more (Tal, 2026-12-13). In the
composer Ctrl+B and Ctrl+I (Cmd on a Mac) wrap the selection in the markers,
or take them off; typing them works too. There are no toolbar buttons.

- **Rendered on the server**, from the stored text, by `Kronk::PostMarkdown`
  through `TextFormatter` (option `markdown: true`, passed only by
  `status_content_format`, so bios and profile cards are untouched). The
  stored text keeps the markers, so editing shows them, and an older post that
  happened to contain `**x**` now reads bold.
- **Strict on purpose**, so ordinary text stays as typed: a marker sits on one
  line, hugs its words, and does not touch a letter or digit outside it
  (`snake_case`, `2*3*4`, `a * b` are left alone). `_underscores_` are not
  italic. Markers inside a link, mention or hashtag are never read; a span may
  wrap one whole.
- **Plain text drops the markers**: `PlainTextFormatter` (nudge titles and their
  push, notification emails), the web push body, and the post page's title and
  OpenGraph description.
- The Kronikle composer has the same two shortcuts; its body was already
  markdown (kronikles.md).

## What the feed shows

**Width.** Home opens on `UserSettings` `kronk.feed_opens_on` (`me | mates
| orbit | kommunity`, default `orbit`; `kommunity` reads as Kronkverse),
chosen under **Opens on** in feed settings (`/home/settings`) (Tal,
2026-11-11; Orbit default since 2026-11-26). The home feed turns between widths with `FeedDrum`, and the
title above it (`ScopeTitle`, the same rotator every space uses) is the
selector; a turn lasts for the visit and isn't saved. The title and
feed wait until the saved width is read, so Home opens straight on it
rather than drawing Orbit and turning (Tal, 2026-12-08). The older
`kronk.feed_scope` held the last width turned to and is no longer read.

The API reads width from the `scope` parameter, defaulting to Orbit
(`Api::V1::Timelines::HomeController`). The client passes the width it's
showing. With `feed_scope_enforced` on (in production, per
`config/feature_flags.yaml`), the timeline is narrowed through
`Kronk::AudienceScope`. Kommunity width reads the local timeline.
A New on the Hub post (`source_korner: 'hub'`) passes the Mates width too:
it is meant for everyone ([`hub.md`](hub.md), New on the Hub).
**Me** reads the viewer's own posts (no replies, no older Just me; quiet
ones on their own profile are in) from the
database rather than the home feed, which keeps only the latest 800 entries
from everyone.

**Filtered pages don't end the feed** (2026-10-11). The read filters below
(suppressed post types, proposals, reach) drop statuses after a page is
read, so a page can come back short or empty. `Kronk::FilteredFeedPage`
keeps reading until the page is full (up to five reads) and pages on the raw
cursor, so the next link survives an emptied page. Before this, one page of
album photos or of other people's posts on Me ended the feed.

**Replies:** none on the home feed (see [Comments](#comments)).

**Korner cards:** see the next section.

**Media on a post.** Up to 30 files (`Status::MEDIA_ATTACHMENTS_LIMIT`).
Photos and videos mix freely in one post, in the order they were added
(Tal, 2026-10-12): the gallery shows a video as a tile with its length, and
the full-screen viewer plays it. Until then a post was either photos or a
single video. An audio file still has to be posted on its own.
The card shows at most **four tiles** (proposal 117490082074180046, 2026-10-27),
on the feed and on the post's own page alike. With more, the fourth carries
**+N**, the number not shown, and tapping it opens the viewer at the fifth
(`components/media_gallery.jsx`). Before, all 30 laid out in rows and a
big post ran on for screens.

## How korners reach the feed

A korner posts to the feed by creating a real `Status` through
`PostStatusService`, stamped with the korner's slug in
**`statuses.source_korner`** (null means an ordinary post). The korner's
record links back with `status_id`.

- **Cards go out automatically when content is created** for Kalendar,
  Kommons, Albutts, Art, Cinema, Kronikles, Karporn, Kuestions and Wachuneed
  (live listings only).
  - **Booth** posts a card only when shared.
  - **Map** posts one only when a trek is published.
  - **Moments** mints no `Status`, by design.
- **The card is chosen by `source_korner`** (falling back to the associated
  record) from the list in `components/korner_cards.tsx`, inside the shared
  `StatusKornerCard` frame: one primary action, and tap for the full record.
- **Adding a card** means adding a component and an entry in that list.
  `tootctl korners doctor` checks that every manifest's `feed_projection.card`
  is in it.

**Tuning decides whether a korner reaches your feed** (2026-10-11). It is the
one lever: tune out on Hub settings, Feed settings or the korner's own
settings, and its cards leave Home (every reach), Kommunity and Kronkverse.
It is about the feed only: a tuned-out korner keeps its place in the sidebar
and on the Hub (2026-10-12).

- **Server:** `Kronk::TuneInGate` on `Api::V1::Timelines::HomeController` and
  `PublicController`, behind `tune_in_enforced` (on in production). A card is
  matched by `feed_projection.status_post_type` when the manifest has one,
  else by `status_association`; a boost is judged by what it boosts. Only the
  korners you've tuned out of are checked, with their associations preloaded
  per page.
- **Live posts:** `features/home_timeline/tuned_out_live.ts`, from
  `updateTimeline`, drops streamed cards matched by post type. Cards matched
  by association leave on the next read.
- **Starting korners:** a new local account starts tuned in only to the
  korners whose manifest says `feed_projection.tuned_in_by_default: true`
  (Albutts, Booth, Huddle, In Flow, Krew, Map, Wachuneed) and tuned out of
  the rest (`Account::KornerTuneIn`; decisions.md, 2026-12-13). Kommons was
  the first opt-in korner; migration `TuneEveryoneOutOfKommons` tuned out existing accounts,
  except those who had turned on "Show Kommons proposals in my feed".
- **Not filtered:** profiles, the korner itself, search, notifications.

## Open

Not built, or not decided:

- **Korner reach ceiling.** The design gives each korner a default reach
  that authors can narrow but never widen. No manifest declares one and
  nothing enforces it. `feed_projection.default_visibility` appears in 13
  manifests, but nothing reads it.
- **Tune-in and Krews.** If you're in a Krew whose post came from a korner
  you tuned out, do you see it? Today you don't: the gate doesn't look at
  Krews.
- **Unused manifest fields.** The card fields in `feed_projection`
  (`title_from`, `summary_from`, `links_to`) aren't read anywhere: make the
  list manifest-driven, or delete them.
- **Default reach for your own posts.** `default_privacy` defaults to nil,
  and its allowed values still include the retired `unlisted`/`private`.
- **Computing Orbit at scale.** It's live per query today. Decide when a
  maintained set becomes worth it.
- **What a comment is, as a model.** The reach rule is decided, but not the
  storage. Options: keep it a post with a parent (today), add a `comment`
  value to `post_type`, or give comments their own model like Kuestions
  answers. There's also the question of whether korner-native comments
  (albums, events, proposals) are the same thing.
- **A shared composer frame.** Proposed, not built: one `<ComposerFrame>`
  for the chrome around every korner composer (identity, the reach slot,
  media, the primary action), each korner posting to its own endpoint.
- **Small leftovers:**
  - Booth's unused `shared_status_id` column.
  - Moments' uncalled `mint_backing_status!`.
  - A redundant reply check below the one in `FeedManager#filter_from_home`.
- **Missing decisions entries.** `decisions.md` has nothing on Mates
  replacing following, on comments inheriting reach, or on the scope
  carousel.

## History

This doc was rewritten on 2026-10-05 from the version the 2026-10-04
consolidation produced. That version merged four older documents:

- the Feed & Reach spec (2026-07-24);
- per-post audience (2026-08-28);
- the scope carousel and composer-frame investigation (2026-08-06);
- the comments exploration, with its live-data analysis (2026-09-14).

Their reasoning, phasing and data are in git:
`git show 231cca937:docs/spaces/feed.md`.
