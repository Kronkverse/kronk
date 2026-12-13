# Kommons (`kommons`, rendered ₭ommons)

**Manifest:** `config/korners/kommons.yaml` · **Mount:** `/hub/kommons`

Kommons is where Kronk is decided in the open. It has two jobs:

- **Show how Kronk fits together.** The Directory is a map of every space a
  user can reach.
- **Let people shape it.** Anyone can open a proposal about a space, back it
  with Koin (₭), add design docs and comment. When the work is built and the
  proposer signs it off, backers get their Koin back and the author is paid.

Kommons is Kronk-wide only. There is no Krew-scoped Kommons; a Krew
coordinates in its own posts and Huddle.

This doc describes what is built as of 2026-10-05. Earlier designs are in git
history (see [History](#history)).

## The space

The Kommons page is a rotator over five faces, declared as `views:` in the
manifest and matched by URL segment in `features/kommons/index.tsx`:

| Face          | URL                      | Shows                                                     |
| ------------- | ------------------------ | --------------------------------------------------------- |
| **Plan**      | `/hub/kommons`           | Open and claimed proposals, in sections (default face)    |
| **Involved**  | `/hub/kommons/involved`  | Proposals you backed, commented on or (legacy) voted on   |
| **Drafts**    | `/hub/kommons/drafts`    | Always empty: drafts are not modelled (see [Open](#open)) |
| **Closed**    | `/hub/kommons/closed`    | Closed proposals                                          |
| **Directory** | `/hub/kommons/directory` | The Lattice map                                           |

The list is the landing face (Tal, 2026-10-12). The Directory led until then,
as the way to start a proposal; that is the Ж menu's job now. It is the last
face, so one turn back from Open. `/hub/kommons/open` still works, and pages
opened from the tree go back to the tree.

The landing face is **the Plan** (`components/plan.tsx`, 2026-12-11; its key
and URL are still `open`). It is the same list, laid out by where each
proposal stands, in this order and with empty sections left out: **Yours to
close** (your own actioned proposals), **Direction**, **Now**, **Next**,
**Proposed** (open, nobody on it yet) and **Later**, which is folded until
tapped. Headings are the kit's `.korner-section-heading`; there are no counts
or ranks, the order carries the meaning. The other faces are plain lists.

A claimed tile says how far its build has got, from its pull requests
([GitHub](#github)): **Being built** (a PR is open), **Built, being tried
out** (merged, on shadow), **In the next release** (marked ready to ship). A
tile under Later shows its reason instead.

Last on the Plan, folded, is **Shipped**: the five most recent releases that
carried proposals, each version with the titles it took to `main`
(`GET /api/v1/kommons/shipped`). It reads `config/shipped_proposals.yaml`,
which `bin/release cut` writes and which reaches a server only with the
release itself, so it lists what members actually have. It is a list to read
down, not tiles.

**On a wide screen** (1200px and up) the middle of the Plan is a timeline
read left to right: **Shipped** behind, **Now**, **Next**, and **Later**
ahead, four stops of equal width whose headings sit on one rule, each
stop's tiles running down it. All four are open and keep their place even
when empty; Now's heading is the bright one. **Direction** (and Yours to
close) run across the top, and **Proposed** sits underneath as a grid. On a
phone the page only scrolls down, so the same sections stack, with Later and
Shipped folded.

Lists are **most backed** first, 40 per page (the API still takes
`sort=newest`; the board has no sort menu). On the default list, your own
actioned proposals are pinned to the top so a proposal waiting for your
sign-off never gets lost.

The proposal faces show **tiles** in an even grid (`components/proposal_card.tsx`,
on `<StandardCard>`), with no toolbar between the face header and the tiles
(Tal 2026-10-10). The board is wider than the reading column
(`.kommons-page--board`), so a wide screen holds up to five tiles across and
a phone one (Kommons "Wide wide screen", 2026-12-11); the Directory and a
proposal's page keep the reading width. Each tile: the space's icon and name, ₭ backed and backers
(only when backed), the title, a two-line summary, then only what's real —
the latest comment as a quote, "@x is building this", a non-open state — and
a footer with the proposer, comment count and attachment count. Node and
Space pages use the same tiles. Annulled proposals have no
face but are reachable with `?filter=annulled`.

Other routes (all in `features/ui/index.jsx`, signed-in only):

- `/hub/kommons/p/:id`: one proposal ([Proposal page](#proposal-page)).
- `/hub/kommons/space/:slug`: a **Space page**. What a korner or pillar is
  for, and every proposal about it (any node `<slug>` or `<slug>.*`).
- `/hub/kommons/node/:nodeId`: a **node page**. The proposals about one page,
  and a button to propose about it.
- `/hub/kommons/pick`: the target picker (the Lattice in `pick` mode). This
  is the manifest `compose.route`, so the Ж menu's "Open a Proposal" lands here.
- `/hub/kommons/composer` (and the older `/hub/kommons/propose`): the
  composer overlay over Kommons, for links and the Konnect picker's New
  proposal. It takes `?node=<id>`, `?space=<slug>` or `?kind=new_korner`.
  It has no Steps section (see No steps, below); staged files upload as
  attachments. It has
  no Konnect row: a proposal is Konnected from its page (2026-10-29).
- `/hub/kommons/settings`: per-user settings (below).
- Redirects: `/governance` and `/governance/*` → `/hub/kommons` (Rails,
  301); `/hub/kommons/tree` → `/hub/kommons/lattice` (Rails);
  `/hub/kommons/lattice` and `/hub/kommons/skeleton` → `/hub/kommons` (SPA).

**The composer opens over the page you are on** (2026-10-29). Every way to
start a proposal inside the app (the Ж menu's Propose a change, and its +
on a space or node page; the Hub's Propose a Korner tile; Propose a change
in a space's settings; a node page's button; the page picker) calls
`useOpenProposer(scope)` (`features/kommons/use_open_proposer.ts`), which
opens the `PROPOSER` modal (`proposer_modal.tsx`): the same
`<KommonsComposer>` in `<ComposeShell>`, with the scope (`space`, `node`,
`kind`) as a prop. The address doesn't change, Back or Cancel closes it,
and you are where you were. Once the proposal is open, inside Kommons you
land on it; anywhere else you stay put and are told it is open
(2026-10-12).

**Settings** (manifest `settings:`): `notify_on_status_change` (off by
default) nudges you when a proposal you backed completes or is annulled.

**Feed:** creating a proposal also posts a Status (`post_type: proposal`,
`source_korner: kommons`, the author's default visibility). It renders as
`kommons_card` (`components/status_kommons_card.tsx`).

**Search:** proposals are indexed as `kommons_proposals` (`Proposal` includes
`Searchable`).

## The Directory

The Directory is the map of Kronk. The Lattice draws it (see
[Lattice](#lattice)).

- **`Kronk::NodeRegistry`** (`app/lib/kronk/node_registry.rb`) loads nodes
  from `config/kronk_nodes.yaml` (cross-cutting pages) and from each korner
  manifest's `nodes:` block.
- **Eight buckets:** `feed profile hub nudges settings kronk search menu`
  (`NodeRegistry::BUCKETS`). A node with any other bucket is dropped at boot
  with a warning. The frontend's `LIMBS` (`kommons_tree/data/layout.ts`) must
  match; a test asserts it.
- **A node's `id` is stable** and independent of its URL. Proposals key on it
  (`proposals.node_id`), so they follow a page across URL changes.
  `Proposal#node_id_registered` rejects an id the registry doesn't know.
- **API:** `GET /api/v1/kommons/nodes` serves the nodes with their open
  proposal counts.
- **`kommons_tree/data/layout.ts`** builds the tree from the nodes: the core
  (Ӂ), the eight limbs, Hub's korners under Hub. Search, the Ж menu, Settings
  and Kronk hang to the left of the core; the rest to the right. `menu` holds
  one node, `menu.index`, so a proposal can be about the floating menu itself.
- **Drift check:** `bin/tootctl korners doctor` checks manifests, including
  their nodes.

### What earns a node

The Directory is how you navigate the spaces of Kronk, and every end node is a
page you can make a proposal about. That gives one rule and two consequences.

- **One node per space a user can reach.** If someone can get to it, it must
  be on the tree. Otherwise there is no way to propose a change to it.
- **A view is not a space.** A korner with `views:` gets one node, not one per
  face. A proposal about Kommunity's Discover view is a proposal about
  Kommunity. (`kommunity.discover`, `kommons.directory`, `kommons.propose`
  and `kommons.new_korner` were removed on this rule.)
- **A settings page belongs to the `settings` bucket**, even when its URL sits
  under a korner (`settings.hub` at `/hub/settings`, `settings.moments` at
  `/hub/moments/settings`).

When a node is removed, its proposals must be moved, not orphaned:
`node_id` is a plain string, so nothing stops a dangling one. Migration
`ReanchorProposalsToSpaceNodes` did this for the removals above, and
`bin/rails kommons:proposals:remap_stale_nodes` (with `DRY_RUN=1`) does it on
demand.

## Proposals

**Model:** `Proposal` (`app/models/proposal.rb`), tables under the
`proposal_` namespace:

- `proposals`: `title`, `body`, `summary`, `status`, `proposal_type`
  (a legacy size column: nothing sets or reads it since 2026-12-11, see
  [Open](#open)), `node_id`, `parent_proposal_id` (nesting),
  `status_id` (the feed Status, Ruby association `discussion`),
  `created_by_account_id`. That Status reaches a feed only for people tuned
  in to Kommons, which is opt-in (2026-10-11, `docs/spaces/feed.md`, How
  korners reach the feed); it is still the discussion thread for everyone.
- `tasks`: a proposal's steps. Each has a `status` of open, in progress or
  done, and an optional assignee.
- `proposal_backings`, `proposal_attachments` (mockup / brief / reference,
  15 MB max, any signed-in user can attach; only the uploader can remove),
  `proposal_comments` (one level of threading).
- `proposal_votes` with `challenge_conditions` / `challenge_responses`:
  legacy, see [Votes are retired](#votes-are-retired).

Who can do what:

- **Edit a proposal, add or change its tasks:** the proposer, or a steward
  (a role with `administrator` or `manage_reports`).
- **Back, comment, attach:** any signed-in user.

### Lifecycle

`Proposal.status` has five states:

- **open:** accepting backing. Nobody is on it yet.
- **claimed:** someone has claimed it (`claimed_by_account`). Still on the
  board and still accepting backing. Anyone signed in can claim: there is no
  list of who is a dev yet. Once it is claimed, anyone else can **join** the
  claimant on it, and leave again (`proposal_joins`,
  `Kronk::ProposalStates.join!` / `leave!`); the claimant is told. The
  claimant can unclaim it back to open, unless others have joined, in which
  case it stays claimed and whoever joined first takes it on. Only the
  claimant can mark it actioned. **Claim** and **Join** are on the tile in
  every list as well as on the proposal (Tal, 2026-10-12), inside the
  card's frame along its bottom edge, as is **Close proposal**.
- **actioned:** the work is built. Backing closes and **every stake goes
  back to its backer there and then** (2026-12-11): the Koin's job is done
  when the work ships, not when someone presses a button. The proposer is
  notified and can close it; backers who asked to be told are told.
- **closed:** the proposer confirmed it, or fourteen days passed since it was
  actioned and it closed itself (`ProposalStates::AUTO_CLOSE_AFTER`). The
  author is paid. Terminal.
- **annulled:** released without the work. Backers are refunded, the author is
  paid nothing. Terminal.

```
open ──anyone claims──> claimed ──claimant──> actioned ──proposer, or 14 days──> closed
 │                                            refund                              payout
 │  <──claimant unclaims──┘ │
 │                         │
 └──dev or proposer──> annulled <──dev─┘                                            refund, no payout
```

`open` can also go straight to actioned from the back end (the shell, or a
steward's last-task tick), with no claim. `Kronk::ProposalStates`
(`app/lib/kronk/proposal_states.rb`) is the only sanctioned way to change
state: `claim!`, `unclaim!`, `action!`, `close!`, `annul!`, `backable?`.

The integers are unchanged from before the 2026-10-07 rename: 3 was
`delivered` and 5 `completed`. The API still accepts `filter=delivered` /
`completed` and `POST /complete`, and `tootctl kommons deliver` still works,
for anything cached or scripted before the rename.

How each transition happens:

- **Claim:** any signed-in member, proposer included, with the Claim button on
  the proposal page (`POST /api/v1/proposals/:id/claim`). One claimant at a
  time. Nudges the proposer (`kommons.proposal.claimed`, directed, so no Mate
  gate).
- **Unclaim:** the claimant only (`POST /api/v1/proposals/:id/unclaim`).
  Back to open, claim cleared.
- **Action:** the claimant, with **Mark actioned** once their work has merged
  to `main` (`POST /api/v1/proposals/:id/action`), but **never the proposer**,
  even when they claimed it themselves. Also `tootctl kommons action <id>` from
  a server shell, **or** automatically when a steward (not the proposer) marks
  the last open task done (`TasksController#action_proposal_if_work_complete`).
- **Close:** the proposer, in the app (`POST /api/v1/proposals/:id/close`, the
  "Close proposal" button), with optional outcome notes, which are saved.
- **Close from the board:** your own actioned proposals carry **Close
  proposal** under their tile, so a batch can be closed without opening each
  one. It closes on the tap with no outcome notes; the proposal page has the
  form with notes.
- **Withdraw:** the proposer, in the app, with **Withdraw proposal** in the
  Ж menu and a confirm (`POST /api/v1/proposals/:id/withdraw`,
  `Kronk::ProposalStates.withdraw!`). It ends **annulled**: backers are
  refunded, the author is paid nothing, and it leaves the board. Only while
  nobody else is on it: open, or claimed by the proposer with nobody joined.
  Someone else's claim is their work in progress, so the proposer asks them
  to unclaim first (Kommons "Delete Proposals", 2026-11-08).
- **Annul:** `tootctl kommons annul <id>`, for anything else that has to
  come off the board.

**There is no actioned → annulled edge.** Once actioned, the only way out is
the proposer closing it. A problem found afterwards is a new proposal.

Notifications: every transition from actioned on notifies the proposer
(`proposal_status_changed`). Closed and annulled also publish
`kommons.proposal.closed` / `.annulled` on the korner event bus, which
notifies backers who opted in (`config/initializers/nudges_event_bus.rb`).

`vetoed` and `in_progress` were retired (migration `CollapseProposalStates`
remapped them to open). `vetoed` was only ever a cached "has a block vote"
flag; `in_progress` had no producer.

### On the Plan

A claimed proposal has a place, `horizon` on the proposal (built 2026-12-11):

| Place                     | Means                                                                   |
| ------------------------- | ----------------------------------------------------------------------- |
| **Now**                   | being built for the coming release. Where a claim starts.               |
| **Next**                  | soon, not this release.                                                 |
| **Later**                 | a big job, or waiting on something. Carries a one-line reason.          |
| **Direction** (`ongoing`) | an intention refined over months, never "done" (About Space, Coalesce). |

The people building it set it, the claimant or anyone who joined, from **On
the Plan** in the builder row of the proposal page
(`POST /api/v1/proposals/:id/place`, `Kronk::ProposalStates.place!`).
Everyone else reads it there when it is not Now. Unclaiming clears it. The
mirror carries `horizon` and `horizon_note`, and `bin/release check` lists
Later and Direction proposals on their own, without counting them against
the cut: after a release, nothing should be left in Now.

The Plan itself, the Kommons home laid out by these places, is not built yet
(see [Direction](#direction)).

### GitHub

Building a proposal is a pull request, so Kronk reads the repo and knows who
its builders are (built 2026-12-11).

**Pull requests.** Every ten minutes `Scheduler::KommonsPullRequestsScheduler`
reads the 50 most recently updated pull requests of the public repo
(`KOMMONS_GITHUB_REPO`, unauthenticated unless `GITHUB_TOKEN` is set) and
`Kronk::GithubPulls` records the ones into `shadow` that name a proposal, by
`bin/release`'s rules: a `Proposal:` line or any link to a proposal finishes
it, `Part of proposal:` is one PR of several. Each row in
`proposal_pull_requests` holds the PR's number and title, GitHub's numeric id
and login for whoever opened it, whether it is partial, and its stage:

| Stage     | Means                                                    |
| --------- | -------------------------------------------------------- |
| `open`    | open on GitHub                                           |
| `merged`  | merged, so on shadow                                     |
| `ready`   | merged and labelled `ready to ship`                      |
| `shipped` | reached `main`: a merged release PR into `main` lists it |

**What counts is what reaches `main`** (Tal, 2026-12-11). The first three
stages are progress on shadow; only `shipped` means members have it, and it
is read from `main`'s side, not from anyone remembering a step: the sync
also reads merged PRs into `main`, and a release PR's body lists the PRs it
took (`bin/release cut` writes `release-prs:`). Those rows become `shipped`
and keep the release's version in `release`. Once shipped, a row stays
shipped. The `shipped` label is only a fallback for a release the sync never
saw. Anything paid or counted for building a proposal keys off `shipped`.

A PR closed without merging, or edited to stop naming a proposal, is
forgotten. Ids that are not proposals on this instance are skipped: shadow
and production hold different proposals. A proposal's `build` (API and
mirror) is its pull requests plus the stage of the least advanced one that
finishes it; the Plan's tiles show it. After a long gap, catch up with
`Scheduler::KommonsPullRequestsScheduler.new.perform(10)` (ten pages).

**Connect GitHub.** Kommons settings has a **Building** section with
**Connect GitHub**: out to GitHub, back, and the member's GitHub id and login
are kept as an `identities` row (`provider: 'github'`). Kronk asks GitHub
for no scopes and does not keep the access token. One GitHub account connects
to one member; **Disconnect** removes the row. It is a link flow of its own
(`Auth::GithubLinksController`, `Kronk::GithubLink`), not a sign-in provider:
it only ever attaches GitHub to someone already signed in. The section is
hidden unless the server has `GITHUB_LINK_CLIENT_ID` and
`GITHUB_LINK_CLIENT_SECRET` (a GitHub OAuth app whose callback is
`<host>/auth/github_link/callback`; one app per host).

The two meet at `author_uid`: a pull request's builder is the member whose
connected GitHub id opened it.

**Builders are paid** (`Kronk::BuilderRewards`, run after every sync). A
reward is owed once the pull request that finished a proposal has reached
`main` and the proposal is actioned or closed, so its backing is final. It is
the same size as the author's: a tenth of the total backed, at least ₭1
(`Kronk::Tokens.pay_builder!`, ledger kind `builder_payout`).

- **One reward per proposal**, to whoever opened the earliest pull request
  that finished it. A `Part of proposal:` PR carries none.
- **Only with GitHub connected.** Until then the reward waits; it is paid on
  the first run after the builder connects, however much later.
- **The same person proposing and building is paid for both** (Tal,
  2026-12-11): the author's payout on close, the builder's on shipping.
- **Not for work that shipped before 2026-12-11**, when builder rewards were
  decided (`BuilderRewards::SINCE`, against the release's merge date kept in
  `shipped_at`).
- Nothing is paid for an annulled proposal, or for work still on shadow.

### Dev workflow (v0)

> **Status:** built (2026-10-07): the `claimed` state, Claim/Unclaim, the
> rename (`delivered` → `actioned`, `completed` → `closed`) and Mark actioned
> in the app. The mechanics are in [Lifecycle](#lifecycle) above.

The workflow for building a proposal:

1. **Read it as a member.** Ask anything unclear in the proposal's comments.
2. **Claim it** so the proposer and other devs know you're on it.
3. **Build it.** Branch off `shadow`, PR, merge, check it on shadow, mark the
   PR ready to ship. Name the proposal in the PR body on a line of its own
   (`Proposal: <link or id>`; `Part of proposal:` if more PRs are to come).
4. **It is marked actioned when it ships.** `bin/release cut` gathers those
   lines, and any other proposal link in the body, into
   `config/shipped_proposals.yaml`, and the production deploy runs
   `kommons:proposals:action_shipped`, which actions every listed proposal
   still open or claimed. The proposer is asked to close it; several of
   theirs in one run come as one notice ("3 of your proposals were
   actioned", `docs/spaces/nudges.md`, Grouped notices). A proposal whose
   PR carried no line is marked by hand: **Mark actioned** for the claimant,
   or `tootctl kommons action <id>`.
5. **The proposer closes it,** which pays the author. If they don't, it
   closes itself fourteen days after it was actioned. Backers had their
   stakes back when it was actioned.

**Clarity before claiming is the culture.** A dev reading an open proposal
engages first as a regular Kronk user — a comment on the proposal thread
asking anything unclear before claiming. This keeps the proposer accountable
for the shape of their proposal and avoids claim/unclaim churn.

**Mirror export:** `kommons:proposals:export` carries `claimed_by` (the
claimant's username) in `proposals.json`, and `proposals.md` lists claimed
proposals in their own group with "claimed by @…".

**Deliberately deferred for v1:**

- Unhappy-proposer path, likely via `parent_proposal_id` child proposals.
- Duplicate-proposal dedup.
- Clarity-coaching mechanisms on the composer side.

### Anti-gaming

Without a third party in the loop, someone could propose something trivial,
get a friend to back it, mark it done and collect the payout. So actioning is
never the proposer's: it comes from the claimant (who can't be the proposer),
a shell, or a steward ticking the last task. That is why the auto-action
deliberately does nothing when the proposer ticks their own last task, and why
a proposer who claims their own proposal needs a steward to action it.

This doesn't stop a proposer's friend claiming and actioning. What limits
that is the payout: a tenth of the total backed, with stakes returned, and
everyone starts with ₭10. A pair gaming it between them earns ₭1–2 a round,
and anyone can see who claimed and actioned it.

### Koin and backing

The currency is **Koin**, shown as **₭** before amounts (`₭3 staked`). Code
and tables say `token_*`.

- **Everyone starts with ₭10** (`TokenBalance::STARTING_BALANCE`), granted on
  account creation and backfilled for older accounts.
- **Backing** stakes any amount from 1 up to your balance on an open proposal
  (`POST /api/v1/proposals/:id/back`). You can top up; each top-up is its own
  row. There is no un-back.
- **Stakes come back** in full when the proposal is actioned or annulled.
  `Scheduler::KommonsSettleScheduler` runs hourly: it returns any stake still
  held on an actioned proposal (those actioned before 2026-12-11, or a
  refund that failed part-way) and closes the ones fourteen days old. The
  wallet's "staked" counts open and claimed proposals only.
- **The author is paid** on completion, from a Kronk pool, not from the
  backers: `max(1, floor(total_backed / 10))`. ₭80 backed pays ₭8.
- **The daily Koin** (`Kronk::DailyKoin`, built 2026-12-11). One Koin is
  released every day, plus whatever members gave back since the last
  release, and shared among members in proportion to what each holds:
  balance plus stakes on open and claimed proposals, the starting ₭10
  included. `Scheduler::KommonsDailyKoinScheduler` runs hourly and a day
  (UTC) releases once (`token_releases`).
  - A share is a fraction of a Koin and the ledger is whole Koin, so shares
    build up per member in millionths (`token_accruals`) and move into the
    balance one whole Koin at a time, as a `release` transaction. The
    millionths handed out add up to the pool exactly.
  - Someone not signed in for 90 days (`DORMANT_AFTER`), disabled or
    suspended is left out; their share goes to everyone else, and they keep
    what they hold.
  - **Giving back** (`POST /api/v1/token_balance/give_back`,
    `Kronk::Tokens.give_back!`): whole Koin out of your balance, for good,
    into the next release's pool. Kommons settings has it under **The daily
    ₭oin**, beside what you have building up.
  - With nobody to share among, nothing is released and the give-backs wait.

Why Koin instead of a count: it is scarce, so backing means choosing. A stake
is a commitment, not a click.

**Ledger:**

- `TokenBalance`: one row per account, stored. `#reconciles?` checks it
  against the sum of its transactions.
- `TokenTransaction`: append-only, signed amounts, kinds `grant`, `backing`,
  `refund`, `payout`, `builder_payout`, `release`, `given_back`.
- `ProposalBacking`: one row per stake.
- `Kronk::Tokens` (`app/lib/kronk/tokens.rb`) is the only mutation path. It
  row-locks the balance and writes the change and its transaction together,
  so concurrent backings can't overspend. `refund_all!` and `pay_author!` are
  idempotent.
- `GET /api/v1/token_balance` returns your balance. Kommons settings shows
  it in `KoinWallet` (`features/kommons/components/`); the board's balance
  readout was removed 2026-10-10 pending a better design.

`token_balances` and `token_transactions` are platform-level tables, not
`proposal_*`, because a balance isn't Kommons-specific.

Backing publishes `kommons.proposal.backed`, which Nudges routes to the author
(`config/korners/nudges.yaml` `listens:`). Comments
(`kommons.proposal.commented`) and froths on the feed Status
(`kommons.proposal.frothed`) route the same way.

### Votes are retired

Support is backing. The agree / abstain / block votes are gone from the UI.
The API still has `POST /vote` and `DELETE /unvote`: a block vote records
`ChallengeCondition` rows and sends `proposal_challenged`, and votes still
count toward the Involved face. Nothing in the app calls them (see
[Open](#open)).

## Proposal page

`/hub/kommons/p/:id` (`proposal_page.tsx` wrapping
`components/proposal_detail.tsx`) is one scroll, no tabs. It replaced the old
Seed / Kontribute tabs, which hid a proposal's progress one tab away. Its
back badge returns to the list it was opened from (a board face, a page or a
Space), and to the Directory when it was reached any other way. In order:

It is deliberately quiet (Tal 2026-10-10): no boxed sections, no uppercase
section labels, no how-it-works copy — how Kommons works is for page info,
not every proposal.

1. **Title and summary.**
2. **The body**, straight under them, unlabelled.
3. **Meta line:** `@proposer · date · space` (the node's label, linking to
   the node page), plus the state when it isn't open ("claimed by @x",
   "Closed"). Open goes unsaid. Size is not shown here.
4. **Backing** (`proposal_backing.tsx`): one line — `₭total · N backers`
   (and your stake), an amount field, **Back**, and your available ₭.
5. **Comments** (`proposal_comments.tsx`): threaded, one level, behind one
   thin divider.
6. **Builder row** at the foot: "Building this? Claim", or **Mark
   actioned** / **Unclaim** for the claimant, then **Attach a file**, which
   unfolds the upload form (`proposal_attachments.tsx`). Files list under it.

Edit is the Ж menu's **Edit proposal** moon (proposer, until actioned). Once
actioned, the proposer gets **Close proposal** beside the title.

**Share to feed** is a Ж menu moon (a megaphone, so it isn't mistaken for the
menu's own Share) for anyone signed in, on any proposal but a withdrawn one
(Kommons "Add share function to proposals", 2026-11-17). It opens a composer
with a note (up to 500 characters, optional) and the reach, and posts **your
own** post: the note, or the proposal's title without one, then the
proposal's link, which the feed draws as the proposal's card under the note
(`<KronkLinkCards>`). The proposal's own post, its discussion, never moves
(`POST /api/v1/proposals/:id/share`, `proposal_share_form.tsx`; the same
shape as the Booth's Share to feed). Every member can see every proposal, so
any reach is allowed. A toast says it's shared and you stay on the page.

Colours come from `tokens.yaml`, including the `decision-*` tokens.
Both themes are first-class.

**No steps** (Tal, 2026-11-12: "just remove them"). Proposals had steps
(`tasks`), added in the composer and ticked on the page. Neither shows any
more; the `tasks` rows and endpoints are still there, unused by the app.

## Lattice

The Lattice is the Directory's view
(`app/javascript/mastodon/features/kommons_lattice/`). It reads the tree from
`kommons_tree/data/`. The old radial Skeleton view is gone.

> **Structure is fixed and orthogonal. Branches sprout on demand and fold
> away when you leave them.**

Two rules, and the view degrades into a normal tree widget without them:

- **Only one branch is open per level.** Opening a sibling folds the current
  one with its whole subtree.
- **Growth is drawn, not revealed.** New wires draw themselves and rows arrive
  at their ends.

The section numbers below are cited from code comments.

### 1. Layout

`layoutLattice` (`data/layout.ts`) is a tidy tree over the visible subtree,
recomputed on every open or fold. Leaves stack one pitch apart; a parent sits
at the midpoint of its first and last child.

|              | Desktop (`DEFAULT_METRICS`) | Phone ≤640px (`COMPACT_METRICS`) |
| ------------ | --------------------------- | -------------------------------- |
| row height   | 40                          | 56                               |
| row pitch    | 56                          | 72                               |
| column width | 214                         | 56 (icon only)                   |
| column pitch | 290                         | 100                              |
| plane pad    | 40 × 40                     | 20 × 24                          |

- **Two sides.** Limbs in `LEFT_LIMBS` (search, settings, kronk) grow left of
  the core, the rest right. The two stacks are centred against each other.
- **Hub split.** At 15 or more korners (`HUB_SPLIT_THRESHOLD`), Hub's kids
  split alphabetically into two columns (depth +1 and +2). Hub sits **below**
  the block and its wires rise up a shared trunk between the columns. Hub
  returns the block midpoint to its parent so the core stays level.
- **Invariants** (`data/layout.test.ts`): no two rows in a column collide, and
  every parent is centred on its visible children. The test pins reference
  figures on a fixed 14-korner tree: 4 rows at boot; Hub open → 18 rows, Hub
  at y 476, korners 112–840; Hub + Booth → 24 rows over 4 columns.

### 2. Wires

SVG paths, stroked, uniform width (`data/wires.ts`). Each is an orthogonal
elbow from the parent's right edge to the child's left edge, turning in the
middle of the column gap, corner radius `min(11, |dy|/2, COL_GAP × 0.4)`. A
near-flat wire is a straight line. In the Hub split, every Hub wire runs
through the trunk at the middle of the gap between the two columns.

Default stroke is muted at 1.5px; wires on the open path are
`kronk-purple-bright` at 2px.

### 3. Sprouting

Only genuinely new nodes animate; existing ones reflow (§4). Getting this
wrong makes the whole map flicker on every click.

- A new wire draws itself over **340ms** (`stroke-dashoffset` animation).
- New rows fade in over **260ms**, staggered `min(i × 26, 340)ms`.
- Folding is quick: rows fade and go. No reverse-draw.

### 4. Reflow

Existing rows glide to their new place over **380ms** using `transform`, never
`left`/`top`. Reflow (380) ≈ wire draw (340) > row fade (260), so the change
reads as one motion.

### 5. Scrolling, zoom and pan

There is no camera. The plane is an ordinary scrolling container.

- **Zoom is a scale on the plane**, range 0.38–1.6. The plane's box is sized
  `content × zoom` so the scrollbars stay honest.
- **Auto-fit:** when the tree overflows the viewport, zoom shrinks to fit. It
  never zooms in past what the user chose.
- **Wheel zoom** only on ctrl/⌘ + wheel, anchored on the cursor, no
  transition. A bare wheel scrolls.
- **Pinch zoom** on touch, anchored on the pinch midpoint.
- **Buttons:** − and +, bottom right, with a 220ms transition.
- **Detail shedding:** below 0.62 labels fade, so a zoomed-out map reads as
  shape.
- **Drag to pan:** left button on empty canvas only, 4px dead zone, sets
  `scrollLeft` / `scrollTop` directly. A drag that ends on a row doesn't click
  it.
- **Focus after a click:** the view eases so the clicked node and its newly
  shown kids are centred. When Hub opens, Hub itself is left out of the box so
  the korners are what you see.

### 6. Rows

A fixed-size pill: icon, name (a hover label in compact mode), open-proposal
count if non-zero (a branch shows the sum of its subtree), and a chevron that rotates 90° when open. The chevron is what
tells you a row is a branch, not a destination. States (default, hover, open,
on path, core) are in `_kommons_lattice.scss`.

### 7. Reduced motion

Under `prefers-reduced-motion` every duration drops to 0.01ms. The state model
must stay correct with all animation removed.

### 8. Clicking a node

Open/fold state is `data/state.ts`: `toggleBranch` enforces one branch per
level and prunes recursively, so a closed branch leaves no orphans to reappear
later. Clicking the core folds everything back to the limbs.

What a click does (`handleClick` in `components/lattice.tsx`):

| Node                                     | Browse                                | Pick mode                |
| ---------------------------------------- | ------------------------------------- | ------------------------ |
| Aggregator limb (Hub, Kronk)             | Toggles open; closing steps back out  | Same                     |
| Korner or space pillar (Feed, Nudges, …) | Space page `/hub/kommons/space/:slug` | Composer `?space=<slug>` |
| Page with a URL                          | Node page `/hub/kommons/node/:id`     | Composer `?node=<id>`    |
| Anything else with kids                  | Toggles open                          | Same                     |

The tree is a governance surface, not a launcher: it never jumps straight to
the product page. There is no panel inside the map; proposing happens on the
node or Space page, where you can read what has already been said.

### 9. Deliberately absent

- **No camera, no auto-framing** beyond the ease after a click.
- **No curves.** Every wire is horizontal, vertical or a fixed-radius corner.
- **No multi-branch expansion.** It destroys the tidiness that is the point.
- **No randomness.** The view's virtue is that it is predictable.
- **No reverse-draw on fold.**

## Build tracker

`config/kommons_tracker.yaml` plus `bin/rails kommons:tracker:seed`
(`lib/tasks/kommons_tracker.rake`) seed a set of proposals with task
checklists, all children of one root proposal, "Kronk rebuild — build
tracker". The seeder is idempotent, keyed on title. Run it with
`ACCOUNT=<username>`, and `DRY=1` to preview. Track tags go in the body, not
`categories`.

**The YAML is the pre-2.0 backlog** (from the 2026-07-20 phase audit) and has
not been updated since. Much of it shipped with 2.0, and two anchors
(`groups.index`, `profile.edit`) are no longer registered nodes, so those
entries would fail validation. See [Open](#open).

**Exports** for the mainframe shared folder:

- `bin/rails kommons:proposals:export DEST=<dir>` writes `proposals.md` and
  `proposals.json` (title, status, backing, task progress, proposer handle).
- `bin/rails kommons:attachments:export DEST=<dir>` writes each proposal's
  attachments to `DEST/<proposal>/<filename>`.
- `tootctl kommons show <id>` and `tootctl kommons attachments <id> [--dump DIR]`
  inspect one proposal from a shell.

## Direction

**Not built.** Decided by Tal 2026-12-11 (docs/decisions.md); this is what the
next Kommons is designed towards. Everything above this section describes
what exists.

**The chain.** proposal → petition → motion → needs.

| Level    | Reached by                    | Who can act on it                                                       |
| -------- | ----------------------------- | ----------------------------------------------------------------------- |
| Proposal | any member proposing          | a dev who claims it                                                     |
| Petition | enough Koin behind a proposal | anyone willing to take it on, probably as a projekt                     |
| Motion   | enough votes on a petition    | later: its needs (money, skills, volunteers) are published to be filled |

Acting does not wait for climbing: most proposals are small changes a dev
builds straight away and never need Koin. How much support a thing has and
whether anyone is doing it are two separate facts about it.

**The Plan.** The Kommons opens on a timeline of what is being built now,
what is next, what is for later (with a reason), and what has shipped, by
release. Ongoing intentions that are never "done" (About Space, Coalesce)
sit on it as Directions and collect the changes made under them.
Built so far: the places themselves ([On the Plan](#on-the-plan)), the Plan
as the home screen with build state and the Shipped trail
([The space](#the-space)), and build state read from a proposal's PRs
([GitHub](#github)). Not built: koin returning when a change ships.

**Koin.**

- Never votes. It signals how keen people are, and returns to the backer.
- Lives in the Kommons only. No earning for activity elsewhere.
- Proposer and builder each earn a tenth of the backing, at least ₭1, when
  the proposal is actioned. The builder is the author of the PR carrying the
  `Proposal:` line (needs a member's GitHub login linked to their account).
  The same person doing both is paid for both.
- One Koin is released a day, shared in proportion to all Koin held, plus
  any Koin members gave back the day before. Accounts not signed in for 90
  days stop receiving until they return. Built: see
  [Koin and backing](#koin-and-backing).

**Votes.** One member, one vote, at the petition level. Every member votes,
and each ballot shows the voter's verification tick (decisions.md,
2026-12-11, Verification; docs/spaces/profile.md).

**Not decided yet:** how much Koin makes a petition; what "enough votes" is
and how long a vote stays open; whether a
dormant account's share is left unreleased or shared among the rest; what
the Plan's sections are called.

## Open

- **Build tracker is stale.** Either rewrite `config/kommons_tracker.yaml` as
  the post-2.0 backlog (and fix the `groups.index` / `profile.edit` anchors)
  or retire it and its seeder.
- **Drafts** are not modelled. The Drafts face always shows "Drafts land here
  once the writer stage ships."
- **Votes API.** `vote` / `unvote`, `ChallengeCondition`, `ChallengeResponse`
  and the `proposal_challenged` notification have no caller in the app.
  Votes return at the petition level (Direction); keep the tables, decide
  then whether challenges come with them.
- **Parameterised routes** (`/hub/kuestions/:id`, `/@:user`) are registered
  nodes but left out of the drawn tree (`url.includes(':')` in
  `kommons_tree/data/layout.ts`). They are real proposal targets with no way
  to reach them from the map. Either make them reachable or stop making them
  nodes.
- **Legacy columns** due for a cleanup migration: `proposal_type` (sizes
  were removed 2026-12-11; only the stale tracker seeder still writes it),
  `categories` (with
  `CATEGORY_VALUES` and its validator; `node_id` replaced it),
  `discussion_status_id` (dual-written with `status_id`), and unused
  `archived_at`, `decision_type`, `closes_at`, `outcome`.
- **Koin economy.** ₭10 at signup and no other income than completion
  payouts. The answer is decided but not built: see Direction (builder
  reward, the daily Koin, giving back).
- **"Reflect on this page" button.** A quiet, always-present corner button
  that opens a proposal about the current page. Not built.
- **Feed triggers.** Proposals reach the feed only as their own post.
  Undecided: should a Mate raising or backing a proposal, or a wave of
  proposals on a node, show up?
- **Limb labels.** The eight limb names are hardcoded (`LIMB_LABEL` in
  `kommons_tree/data/layout.ts`) rather than read from the manifests. Icons
  already come from the manifests.
- **Keyboard navigation** of the Lattice (↑↓ within a column, → open, ← fold)
  and pan momentum are not built.
- **Deep links into the map.** Open/selected state isn't in the URL, so a
  proposal can't link to its place in the tree.
- **Dead CSS.** `.lattice-panel` styles remain for the retired in-map panel.
- **Manifest copy.** `notify_on_status_change`'s description still mentions
  "gets vetoed".
- **User-designed spaces** (long term): a proposal for a new korner that
  Kommons carries from idea to prototype to shipped. Only the composer's
  `?kind=new_korner` entry exists, and since 2026-12-13 nothing links to it
  (the Hub's "+" tile was removed).

## History

Rewritten 2026-10-05 to describe what is built. Earlier designs and notes
(including the full Lattice motion spec and the Skeleton comparison):
`git show 231cca937a00bf7bdbee9db6f25b6cbc541a8565:docs/spaces/kommons.md`
