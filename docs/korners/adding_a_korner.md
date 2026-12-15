# Adding a korner

How to propose and build a korner in Kronk as it works today. Read
[`korner_standard.md`](korner_standard.md) first: it says what "done" means,
and `bin/tootctl korners doctor` checks it. This doc is the recipe.

It has five parts:

- **[Proposing a korner](#proposing-a-korner)**: the question flow that
  produces the first PR.
- **[Building it](#building-it)**: the steps, in order, from migration to
  `enforced: true`.
- **[Anatomy](#anatomy)**: two diagrams of how the pieces connect.
- **[Korner attachments](#korner-attachments)**: the cross-korner link
  primitive.
- **[Framework spec (v0.5)](#framework-spec-v05)**: the manifest field
  reference and the framework rules. The name is historical; code comments
  cite its section numbers, so they are kept.

**Reference implementation: Kronikles** (long-form writing, PR #1795 and
follow-ups). It is small, complete and feed-projected: one table, one API
controller, one publish service, a feed card, a composer and a manifest.
Where this doc says "copy", copy Kronikles.

---

## Proposing a korner

A new korner starts as a Kommons proposal on kronk.info
(`/hub/kommons/propose?kind=new_korner` opens the composer for one), and a
conversation. Once it has backing, run this question flow to turn it into a
first PR. The flow is written for whoever runs it, person or agent; an agent
can ask the questions with `AskUserQuestion`.

Before you start, read [`korner_standard.md`](korner_standard.md), and check
the slug against `config/korners/reserved_slugs.yaml`.

### Round 1: ten questions

| #   | Question                                                     | Feeds                                           |
| --- | ------------------------------------------------------------ | ----------------------------------------------- |
| 1   | **What is it for?**                                          | `purpose`, `tagline`, `hub_teaser.static`       |
| 2   | **What do people create here?** The primary thing.           | `resources:`, the model                         |
| 3   | **Does it need a composer?**                                 | `compose:`                                      |
| 4   | **Who sees it?** Which tiers of the reach ladder, and Krews? | `security.visibility_scopes`, the model's enum  |
| 5   | **Does it hold media?** Audio, video, images, files.         | Storage and upload work                         |
| 6   | **Does it notify anyone?**                                   | `notifications.types`                           |
| 7   | **Does it post to the feed?**                                | `feed_projection:`                              |
| 8   | **Should items carry Kategories?**                           | Design only; there is no manifest field         |
| 9   | **What other korners does it touch, and how?**               | `emits:` / `listens:`, `attaches:` / `accepts:` |
| 10  | **What settings does a person get?**                         | `settings:` (Standard L8)                       |

Three batches work well: framing (1, 2, 9), shape (3, 4, 5), structure (6, 7,
8, 10).

### Round 2: drill into the yeses

Only for the answers that need it.

- **Composer:** what is the action, which fields are required, what does the
  button say?
- **Notifications:** which events fire one, is push on by default (on for
  things a person must act on, off for things that merely happened), how
  should they aggregate, and do they open something?
- **Feed card:** what does the card show, who sees it, and where does a tap
  go?
- **Settings:** each one's `name`, `kind` (`boolean`, `integer`, `number`,
  `string`, `enum`, `multi_enum`, `duration`), `default`, and a short label.
  Note any with privacy weight (Klot's sharing settings are the example).
- **Connections:** exact event names and payloads, who listens, and what
  attaches to what.

Some korners needed a third round (Kuestions, Krew, Kalendar, Kommons,
Wachuneed). Most settle in two.

### The first PR

Three files, one PR into `shadow`:

1. **`docs/spaces/<slug>.md`**: the space doc. Purpose, what a record is,
   where you see it, composer, feed card, data, nodes, open questions,
   related docs. [`../spaces/kronikles.md`](../spaces/kronikles.md) is a good
   model.
2. **`config/korners/<slug>.yaml`**: a skeleton manifest from
   [`template/mykorner.yaml`](template/mykorner.yaml), with `enforced: false`
   and the index node at `lifecycle: soon`. Fill in what Round 1 answered.
3. **A row in [`../spaces/README.md`](../spaces/README.md).**

Then build it, below.

---

## Building it

The steps follow the order the dependencies run in. File paths use
`<slug>` for the korner and `<noun>` for its primary thing.

### 0. Decide the shape

| Decide           | Rule                                                                                    | Kronikles                                                   |
| ---------------- | --------------------------------------------------------------------------------------- | ----------------------------------------------------------- |
| **Slug**         | One lowercase word, `a-z0-9`. No hyphens, no underscores. Equals the manifest filename. | `kronikles`                                                 |
| **Name**         | Display name, used in copy.                                                             | `Kronikles`                                                 |
| **Primary noun** | One model per noun. The table is the noun, prefixed so `db_namespace` can find it.      | `Chronicle`, table `chronicles`, `db_namespace: chronicle_` |
| **Feed card?**   | What a post from this korner looks like, if it posts at all.                            | Title, kind badge, excerpt                                  |

The slug is the URL (`/hub/<slug>`), the manifest filename, the feature
directory, the API namespace and the i18n key root. All five must agree, so
pick a word that works as all five. `korners doctor` fails a slug that isn't
one word or doesn't match its file (Standard L1).

In Flow is why. It shipped as `in_flow.yaml` with slug `in-flow`, so the icon
map and `useKorner('in-flow')` keyed on a string that matched neither the
file nor the directory. Renaming it to `inflow` touched the manifest, routes,
API namespace, controller, feature directory, stylesheet, specs and docs, and
needed permanent 301s (`config/routes.rb`). If the name is two words, join
them or pick another.

### 1. Data

**Files:** `db/migrate/<timestamp>_create_<slug>.rb`, `app/models/<noun>.rb`.

- **Name tables so `db_namespace` matches.** The doctor (L2) checks that some
  table equals the namespace's plural or starts with it. Kronikles declares
  `chronicle_` for the table `chronicles`.
- **Owner:** `t.references :owner, foreign_key: { to_table: :accounts, on_delete: :cascade }`,
  and `belongs_to :owner, class_name: 'Account'`.
- **Reach:** if people choose who sees a record, give it an integer
  `visibility` enum with the reach ladder (`public`, `mates`, `orbit`,
  `self_only`) and `include Reachable` (`app/models/concerns/reachable.rb`).
  That gives you `Model.visible_to(viewer)` and `record.visible_to?(viewer)`
  with the platform's rule, including the optional Krew axis. Albums, Art,
  Kronikles, Cinema, Karporn and Moments all use it.
- **Feed-projected korners** carry a `status_id` (see step 11). Use that
  name. Booth and Kommons also carry older columns (`shared_status_id`,
  `discussion_status_id`); don't copy them.
  - On a **new** table, a plain reference is fine, as in Kronikles:
    `t.references :status, null: true, foreign_key: { on_delete: :nullify }, index: { unique: true, where: 'status_id IS NOT NULL' }`.
  - On an **existing** table, `strong_migrations` blocks a foreign key, so add
    the column with `disable_ddl_transaction!` and
    `add_reference :table, :status, null: true, index: { unique: true, algorithm: :concurrently }`,
    and rely on `Status has_one … dependent: :nullify`.
- **Account side:** add `has_many` lines to
  `app/models/concerns/account/associations.rb`, not to `Account` itself
  (Kronikles: `has_many :owned_chronicles, … dependent: :destroy`).
- **Ids** are ordinary bigint sequences. Snowflake ids for korner records are
  not adopted (see [Open](#open)).
- **A record's page is reached by its name** (`docs/decisions.md`,
  2026-10-22). A record with a title gets a `slug` column (string, not null,
  unique index; fill it for existing rows in the same migration, as
  `20261213100000_name_films_books_and_more.rb` does) and
  `include Kronk::NamedLink`. Set `self.named_link_reserved` to the words
  your korner already uses at the same depth (`composer`, `mine`, `mates`,
  `settings`), so a record called "Mine" becomes `mine-1`. A model whose
  title column is called something else defines `title` and
  `will_save_change_to_title?` (`KollectionApp`, `WachuneedBrand`). The
  doctor flags a page `path:` taking `:id` whose model doesn't include it; a
  record with no title says why on its resource (`numbered: <why>`).

### 2. API controllers

**Files:** `app/controllers/api/v1/<slug>/<nouns>_controller.rb`, namespaced
`Api::V1::<Slug>::`, inheriting `Api::BaseController`.

Copy `Api::V1::Kronikles::ChroniclesController`:

- `doorkeeper_authorize!` with `read`/`read:statuses` on reads and
  `write`/`write:statuses` on writes, plus `require_user!` on writes.
- Lists go through `Model.visible_to(current_account)`. The record is found
  with `Model.by_link!(params[:id])`, which takes its name, an old name or its
  number. `show` raises `ActiveRecord::RecordNotFound` unless `visible_to?`:
  something you can't see answers 404, the same as something that isn't
  there. Update and destroy check ownership.
- Keep controllers thin. Put the feed post in a service
  (`app/services/<slug>/publish_<noun>.rb`, step 11).

There is no shared korner policy layer. Each korner authorises in its
controller, and `Reachable` is the shared visibility rule. See
[§7](#7-security-and-access-control).

#### Never call PostStatusService inside a transaction

If your controller posts a status (on create, or from a share action), don't
wrap it in `ApplicationRecord.transaction`:

```ruby
# WRONG: the status silently misses home feeds
ApplicationRecord.transaction do
  @thing.save!
  @status = PostStatusService.new.call(current_account, text: ...)
end

# RIGHT: save, then post outside any transaction
@thing.save!
Kronikles::PublishChronicle.new(@thing).call
```

`PostStatusService` enqueues `DistributionWorker`, which can start before
your transaction commits. It then can't find the status, rescues
`ActiveRecord::RecordNotFound` and returns. The status exists, shows on the
profile and by URL, but never reaches anyone's home feed. Kalendar hit this.
The cost of doing it right is an occasional saved record with no status if
the post fails, which the person can retry.

### 3. Serializers

**Files:** `app/serializers/rest/<noun>_serializer.rb` (full record, for your
own API) and, if you post to the feed, `rest/<noun>_summary_serializer.rb`
(a thin slice for the feed card, so timeline JSON stays small). Kronikles has
`REST::ChronicleSerializer` and `REST::ChronicleSummarySerializer`. Return
ids as strings, and the record's `slug` beside its `id` in both: cards and
links build its address from it (step 1).

### 4. Frontend module

**Directory:** `app/javascript/mastodon/features/<slug>/`, plus
`mastodon/api/<slug>.ts` (fetch wrappers) and `mastodon/api_types/<slug>.ts`
(types), as Kronikles does.

Start from [`template/`](template/). Then:

- **Let the Frame draw the chrome.** Read
  [`docs/design.md` (Frame)](../design.md) first. On every `/hub/<slug>`
  route the Frame renders, from your manifest:

  | Slot                 | Component               | Manifest field    |
  | -------------------- | ----------------------- | ----------------- |
  | Back pill (top left) | `<AutoSpaceBadge>`      | `name`            |
  | Title + tagline      | `<AutoSpaceHeader>`     | `name`, `tagline` |
  | View picker          | `<AutoSpaceViewPicker>` | `views:`          |

  Don't render your own `<h1>`, tagline or tab row (Standard L11; the doctor
  warns). Views are URL-driven, `/hub/<slug>/<key>`, never `useState` tabs.

- **Two shapes work.**
  - **`<KornerShell>`** (`components/korner_shell.tsx`) for a korner with a
    few plain views: it owns the `<Stage>` and maps the URL to a view. Its
    `views` keys must match the manifest's `views:` in the same order.
    Moments, Rose, Kommunity, Kollection and Wachuneed use it. The template does too.
  - **`<Stage>` + a `<Switch>`** when the korner has a rotating title, detail
    pages and a composer route. Set `header.rotator: true` in the manifest and
    the Frame renders the title as a `<ScopeTitle>` cycling through `views:`.
    Kronikles, Art and Albutts work this way.
- **Colour:** use `var(--accent)` and the semantic tokens. Korners have no
  colour of their own.
- **Copy:** all user-facing strings through react-intl with
  `defineMessages`. Never pass a dynamic id to `FormattedMessage`; it breaks
  the build.

### 5. Register the route

Three edits, all needed.

**`app/javascript/mastodon/features/ui/util/async-components.js`**, so the
korner is its own chunk:

```js
export function Kronikles() {
  return import('../../kronikles');
}
```

**`app/javascript/mastodon/features/ui/index.jsx`**, import it and add a
route:

```jsx
<WrappedRoute path='/hub/kronikles' component={Kronikles} content={children} />
```

Wrap it in `{signedIn && …}` if the korner is members-only. Specific
sub-routes (and any bespoke `/hub/<slug>/settings` page) go above the generic
ones. The doctor's L5 check looks for `/hub/<slug>` in this file.

**`config/routes.rb`**, so a direct load or hard reload of `/hub/<slug>`
boots the SPA instead of Rails' 404 (Art shipped without this):

```ruby
get '/hub/kronikles', to: 'home#index'
get '/hub/kronikles/*path', to: 'home#index', format: false
```

Server-rendered pages (embeds, share pages) go above the wildcard. Never mount
at a bare `/<slug>`; old top-level paths 301 to `/hub/<slug>`.

### 6. API routes

**`config/routes/api.rb`**, inside `namespace :api / :v1`:

```ruby
namespace :kronikles do
  resources :chronicles, only: [:index, :show, :create, :update, :destroy]
end
```

### 7. Styles

**Files:** `app/javascript/styles/mastodon/_<slug>.scss` (and
`_status_<slug>_card.scss` for the feed card), each with a `@use` line in
`app/javascript/styles/application.scss`.

- Prefix every selector with the slug.
- Use tokens for every colour, radius, elevation and duration. Tokens live in
  `app/javascript/mastodon/tokens/tokens.yaml`, generated into `_tokens.scss`
  by `bin/generate-tokens`. Rules and names: [`docs/design.md`
  (Aesthetic system)](../design.md).
- **Add each file to the token-enforcing `files:` list in
  `stylelint.config.js`.** The doctor fails an enforced korner whose SCSS
  isn't on it (L7). On that list, raw hex and pixel radii are stylelint
  **warnings** (they annotate the PR but don't fail `lint`), and hand-rolled
  back links (`__back`, `__back-link`, …) are **errors**.

### 8. The icon

**File:** `app/javascript/mastodon/hooks/useKornerIcon.tsx`.

The manifest names an icon:

```yaml
icon:
  material: kronikles
```

That name must be a key in `MATERIAL_TO_ICON`, the one icon lookup for the
Hub, the sidebar, the space badge and the composer. Put the SVG in
`app/javascript/material-icons/400-24px/<name>.svg` (24px,
`viewBox="0 -960 960 960"`, single path), then import it and add the row,
both alphabetical.

A Kronk glyph is the goal; a Material Symbol is scaffolding. Starting on a
stock symbol is fine, but name a Kronk glyph after the korner and swap it in
before the korner is done. If the key is missing, the korner silently wears
the default glyph. The doctor (L1) and
`spec/lib/kronk/korner_registry_icons_spec.rb` both catch it.

### 9. Hub, sidebar and Directory: nothing to wire

All three read the korner registry (`GET /api/v1/korners`), so the manifest is
enough:

- **The Hub** (`/hub`, `features/hub/`) shows every non-core korner as a tile,
  alphabetically: the ones the member is tuned in to, then the rest under
  "Tuned out". The tile text is `hub_teaser.static`.
- **The sidebar** (`features/ui/components/korner_sidebar.tsx`) lists
  enforced korners the viewer is tuned in to, most recently visited first.
- **The Kommons Directory** (the default face of `/hub/kommons`) builds
  itself from the node registry. Your manifest's `nodes:` block puts you on
  it. A korner node defaults to `bucket: hub` and `parent: <slug>`:

  ```yaml
  nodes:
    - id: kronikles.index
      label: Kronikles
      url: /hub/kronikles
      lifecycle: live
      spa: true
  ```

  One node makes the korner a leaf; several make it a branch. Routes with
  `:id` are templates and stay off the tree. Every node gets a page at
  `/hub/kommons/node/<id>`, where people propose changes to that part of
  Kronk, so **declare a node for every page someone might want changed**.

The old `navigation_panel` is legacy Mastodon chrome and only appears on
`/getting-started`. Don't add korners to it.

### 10. Settings page

Every korner gets `/hub/<slug>/settings` for free: the generic route mounts
`KornerSettings` (`features/korner_settings/`), which renders the tune-in
toggle, a push toggle per declared notification type, and your manifest's
`settings:` entries using the shared widgets. Each entry needs `name`,
`kind` and `default`; `enum` and `multi_enum` add `options`; `integer`,
`number` and `duration` add `min`/`max`. Values are stored per user in
`user_korner_settings` through `/api/v1/korners/:slug/settings`.

A korner with real state to show (Kommons, Kuestions, Kollection) can mount a
bespoke page instead; Inflow adds Your sacred moon's sections to the
generic page (`KornerSettings` takes `slug` and `children`). Register it in `ui/index.jsx` **above** the generic
`/hub/:slug/settings` route, and follow Standard L12.

### 11. Feed projection

Only if the korner posts to the feed. A korner card is a real `Status`
underneath, so it flows through the normal timeline, notifications, search and
moderation. Don't build a parallel feed. Four pieces:

**a. The publish service.** Copy `Kronikles::PublishChronicle`: idempotent
(return early if `status_id` is set), calls `PostStatusService` with the
record's reach mapped to a status visibility, saves `status_id` on the record,
and stamps `statuses.source_korner` with the slug. Call it from `create`,
outside any transaction (step 2). Sibling services: `Art::PublishPiece`,
`Albutts::PublishAlbum`, `Cinema::PublishFilm`, `Karporn::PublishKar`.

**b. The association.** In `app/models/status.rb`:

```ruby
has_one :chronicle, dependent: :nullify, inverse_of: :status
```

**c. Serializer exposure.** In `REST::StatusSerializer`:

```ruby
has_one :chronicle, serializer: REST::ChronicleSummarySerializer, if: :chronicle_visible_to_viewer?
```

If the record has its own reach (it includes `Reachable`), add the public
`<noun>_visible_to_viewer?` guard next to the others, so a leaked status
render can't spill the card. It must be public: AMS calls association
conditions with `public_send`.

**d. The card.** Create `components/status_<slug>_card.tsx`, rendering
inside the shared `StatusKornerCard` frame (see `status_kronikles_card.tsx`,
and the six-slot card contract in [`docs/design.md`](../design.md)). Register
it in `components/korner_cards.tsx`:

```tsx
{
  slug: 'kronikles',
  assocField: 'chronicle',
  card: (s) => <StatusKroniklesCard chronicle={dataFrom(s, 'chronicle')} />,
},
```

`pickKornerCard` picks the entry whose `slug` matches `source_korner` (or,
for unstamped statuses, whose `assocField` is present), and `hasKornerCard`
hides the raw post text. There is no separate list to edit.

Then declare it in the manifest:

```yaml
feed_projection:
  card: kronikles_card
  status_association: chronicle
```

The doctor checks the `slug:` entry exists in `korner_cards.tsx` (L4) and
that `REST::StatusSerializer` exposes `status_association` (L3). If the card
isn't built yet, add `planned: true` and the doctor warns instead of failing.

Eleven korners project today: Kalendar, Kommons, Kuestions, Wachuneed, Booth,
Map, Albutts, Art, Kronikles, Cinema, Karporn. Inflow (with Your sacred moon) and
Moments deliberately don't.

### 11.5. Compose action: declare `compose:` and let the Kronk bubble host it

**Never build a per-page "Add", "New X" or "Create" button.** The floating Ж
menu (`features/ui/components/kronk_menu.tsx`) is the one place to create
things. While the viewer is under `/hub/<slug>`, its Post action reads your
manifest through `useKorner()`:

```yaml
compose:
  label: 'Start a Kronikle'
  route: '/hub/kronikles/composer'
```

- **The route is `/hub/<slug>/composer`** (decided 2026-08-12, see
  `docs/decisions.md`). It mounts your korner with the composer open over it,
  so the directory stays behind (Kronikles routes `/hub/kronikles/composer` to
  `<Directory autoOpenComposer />`).
- **The composer renders inside `<ComposeShell>`**
  (`components/compose_shell.tsx`): the shared overlay with the korner icon,
  label, body slot and Cancel/submit bar. Your component owns only the
  fields and the submit. The doctor warns on any `*composer*.tsx` under
  `features/` that doesn't use it, or that uses `createPortal`, `openModal` or
  a local `<ComposeFab>`.
- **Empty states point at the Ж menu**, not at a button.

Without a `compose:` block the bubble shows no Post action in your korner.
Kommons is the one variation: its route is a picker (`/hub/kommons/pick`),
and on a Kommons space or node page the menu goes straight to
`/hub/kommons/propose?space=<slug>` (or `?node=<id>`) instead.

### 12. Write the manifest

**File:** `config/korners/<slug>.yaml`, started from
[`template/mykorner.yaml`](template/mykorner.yaml). Copy
`config/korners/kronikles.yaml` for a complete live example. The field
reference is [§1.1](#11-manifest-fields) below.

Keep the template's `attaches:` / `accepts:` and set the `path:` of its
primary resource to the record's page, so its records can be linked from
anywhere; or replace them with `no_attachments: <why>` ([Korner
attachments](#korner-attachments)).

Leave `enforced: false` and the index node at `lifecycle: soon` until the
korner meets the whole Standard. Then flip both (`enforced: true`,
`lifecycle: live`) in the same PR.

Be honest in comments: mark a field `# not-implemented` or `# not-applicable`
rather than filling it optimistically. Several manifests already carry
fields nothing reads (see [§1.1](#11-manifest-fields)); don't add more.

### 12.5. Write the space doc

**File:** `docs/spaces/<slug>.md`. Required once `enforced: true`:
`bin/lint-korner-docs` runs in the required `lint` job and fails the build
for an enforced korner without one. (Krew is grandfathered in
that script.) Add a row to [`../spaces/README.md`](../spaces/README.md) too.

Cover: purpose, what a record is, where you see it, the composer, the feed
card, the data, the nodes, what's open, and related docs. Describe what is
built. Put what isn't in an Open section.

### 13. Test and go live

Locally, or on shadow after your PR merges:

```bash
bin/rails db:migrate
bin/tootctl korners doctor      # read the lines naming your slug
bundle exec rspec spec/lib/kronk/korner_registry_icons_spec.rb
```

Then check by hand:

- `/hub/<slug>` loads directly and on hard reload, with the Frame's title and
  no doubled header.
- Create a record through the composer. Its card appears in the feed and
  taps through. Someone outside its reach can't see it, and gets an error from
  the API.
- The Hub tile and the sidebar row show your icon, not the default glyph.
- The korner is on the Directory at `/hub/kommons`.
- `/hub/<slug>/settings` renders.
- Both themes look right, and so does a changed Personal Appearance accent.

Open the PR against `shadow` (repo [`CLAUDE.md`](../../CLAUDE.md) has the
workflow). Shadow auto-deploys a couple of minutes after the merge.

### Files touched

A korner with a feed card touches about twenty files:

| File                                                           | Step  |
| -------------------------------------------------------------- | ----- |
| `db/migrate/*_create_<slug>.rb`, `db/schema.rb`                | 1     |
| `app/models/<noun>.rb`                                         | 1     |
| `app/models/concerns/account/associations.rb`                  | 1     |
| `app/controllers/api/v1/<slug>/*_controller.rb`                | 2     |
| `app/serializers/rest/<noun>_serializer.rb`                    | 3     |
| `app/serializers/rest/<noun>_summary_serializer.rb`            | 3, 11 |
| `app/javascript/mastodon/features/<slug>/**`                   | 4     |
| `app/javascript/mastodon/api/<slug>.ts`, `api_types/<slug>.ts` | 4     |
| `app/javascript/mastodon/features/ui/util/async-components.js` | 5     |
| `app/javascript/mastodon/features/ui/index.jsx`                | 5     |
| `config/routes.rb`                                             | 5     |
| `config/routes/api.rb`                                         | 6     |
| `app/javascript/styles/mastodon/_<slug>.scss` (+ card partial) | 7     |
| `app/javascript/styles/application.scss`                       | 7     |
| `stylelint.config.js`                                          | 7     |
| `app/javascript/mastodon/hooks/useKornerIcon.tsx` + the SVG    | 8     |
| `app/services/<slug>/publish_<noun>.rb`                        | 11    |
| `app/models/status.rb`                                         | 11    |
| `app/serializers/rest/status_serializer.rb`                    | 11    |
| `app/javascript/mastodon/components/status_<slug>_card.tsx`    | 11    |
| `app/javascript/mastodon/components/korner_cards.tsx`          | 11    |
| `config/korners/<slug>.yaml`                                   | 12    |
| `docs/spaces/<slug>.md`, `docs/spaces/README.md`               | 12.5  |

---

## Anatomy

Two diagrams: the runtime map every korner has, and the feed projection only
some need.

### The runtime map

Solid arrows are runtime data flow. Dotted arrows are declarations: written
once, read from then on.

```mermaid
graph TB
    User(["User opens /hub/slug"])

    subgraph SPA["Browser — React SPA"]
        UIRoute["ui/index.jsx<br/>WrappedRoute path='/hub/slug'"]
        Async["ui/util/async-components.js<br/>lazy import"]
        Frame["Frame: AutoSpaceBadge,<br/>AutoSpaceHeader, AutoSpaceViewPicker"]
        Module["features/slug/index.tsx<br/>KornerShell or Stage"]
        API["api/slug.ts"]
        Chrome["Hub · KornerSidebar · Ж menu<br/>(useKorners / useKorner)"]
        Icon["hooks/useKornerIcon.tsx"]
    end

    subgraph RailsBE["Rails"]
        Routes["config/routes.rb (SPA shell)<br/>config/routes/api.rb"]
        Ctrl["api/v1/slug/*_controller.rb"]
        Ser["serializers/rest/noun_*.rb"]
        Model["models/noun.rb<br/>include Reachable"]
        Registry["Kronk::KornerRegistry<br/>GET /api/v1/korners"]
    end

    Tables[("noun tables")]
    Manifest{{"config/korners/slug.yaml"}}

    User --> UIRoute
    UIRoute --> Async
    Async ==>|lazy-loads| Module
    Module --> API
    API ==>|fetch| Routes
    Routes --> Ctrl
    Ctrl --> Model
    Ctrl --> Ser
    Model --> Tables

    Manifest -.->|loaded at boot| Registry
    Registry -.->|name, tagline, views| Frame
    Registry -.->|tiles, rail, compose| Chrome
    Icon -.->|icon.material| Chrome
    Frame -.-> Module
```

What happens on a load:

1. Rails matches `/hub/<slug>` in `config/routes.rb` and returns the SPA
   shell.
2. `ui/index.jsx` matches the route; `async-components.js` lazy-loads the
   feature module.
3. The Frame draws the badge, title, tagline and view picker from the
   manifest, which the client fetched from `/api/v1/korners`.
4. The module renders the view for the current URL and calls `api/<slug>.ts`.
5. The API controller authorises, scopes to `current_account` and what it can
   see, and serialises.

When a korner "isn't showing up", the cause is almost always one of the
declarations: no `routes.rb` mount (direct loads 404), an icon key missing
from `MATERIAL_TO_ICON` (default glyph), no `nodes:` (not on the Directory), or
`enforced: false` (no sidebar row, and no row in Settings → Korners).

### Feed projection

```mermaid
graph TB
    Create(["create via API"])

    subgraph Backend["Rails"]
        Pub["slug/publish_noun.rb<br/>PostStatusService, then<br/>status_id + source_korner"]
        StatusModel["Status has_one :noun"]
        Sum["noun_summary_serializer.rb"]
        StatusSer["REST::StatusSerializer<br/>has_one :noun"]
    end

    subgraph Frontend["Browser"]
        TL["timeline JSON<br/>status.source_korner, status.noun"]
        Reg["korner_cards.tsx<br/>pickKornerCard"]
        Card["status_slug_card.tsx<br/>inside StatusKornerCard"]
    end

    Create ==> Pub
    Pub --> StatusModel
    StatusSer --> Sum
    StatusSer ==>|JSON| TL
    TL --> Reg
    Reg ==>|renders| Card
```

If the association isn't in the JSON (not exposed, or hidden by a
`*_visible_to_viewer?` guard), no card renders and the plain status text is
shown instead.

---

## Korner attachments

### 1. What it is

One table links a record in one korner to a record in another: an album to
the event it came from, a booth set to the event it was played at. Before it,
each pair was its own foreign-key column and its own subscriber. Now a new
pair is manifest config plus UI wiring, with no migration.

Decided 2026-08-14 (`docs/decisions.md`). All of the original plan is built,
and the three bespoke pairs (Kalendar to Albutts, Booth and Huddle) were
moved onto it; their old columns are gone.

### 2. Data model

#### 2.1 The `korner_attachments` table

| Column                     | Notes                                               |
| -------------------------- | --------------------------------------------------- |
| `source_slug`, `source_id` | The source korner's slug and its primary record id. |
| `target_slug`, `target_id` | The same for the target.                            |
| `kind`                     | `spawn`, `link` or `reference`.                     |
| `metadata`                 | jsonb, optional. `audience_follows`: §2.7.          |
| `created_by_account_id`    | Who made it.                                        |

Unique on all five endpoint-and-kind columns, so the same pair can carry a
`spawn` and a later `link`. There are no foreign keys on the ids, because the
target table depends on the slug; integrity is in the model.

The three kinds:

- **`spawn`**: created automatically when the source is created, and the
  target is destroyed with the source (it exists because of it). No korner
  spawns today: Kalendar's "spawn an album" was retired 2026-10-23 in favour
  of Konnecting the album (decisions.md). Albums it spawned before then still
  go with their event.
- **`link`**: added by a person. Deleting the source removes only the row.
- **`reference`**: a passive mention. Same lifecycle as a link. Nothing
  creates one yet.

#### 2.2 The manifest fields

Both sides must consent:

```yaml
# kalendar.yaml: what this korner may attach to (it is the source)
attaches:
  - to: '*'
    kind: link
    trigger: user
    lifecycle: keep
  # a spawn would name its target and trigger:
  # - to: albutts
  #   kind: spawn
  #   trigger: field:<boolean column>
  #   lifecycle: cascade

# albutts.yaml: what may attach to this korner (it is the target)
accepts:
  - from: '*'
    kind: link
  # - from: kalendar
  #   kind: spawn
```

`'*'` on either side matches anything. `korners doctor` fails any `attaches`
entry the target doesn't `accept`, and `KornerAttachment` refuses to save one.

**Every korner with records takes part, unless it says why not**
(decisions.md, 2026-10-21). Albutts, Art, Booth, Cinema, FreeTheDream,
Huddle, Kalendar, Karporn, Kommons, Krew, Kronikles, Kuestions, Map (its
Places, decisions.md 2026-10-23) and Wachuneed each carry `attaches: [{ to: '*', kind: link }]` and `accepts: [{ from: '*',
kind: link }]`. A new korner needs four things:
both entries, a `path:` on its primary resource (§2.3), and the model concern
(§2.4). The template has the manifest half. The other way is to opt out in
the manifest, with the reason:

```yaml
no_attachments: 'A Moment is gone in a day; a link to it would soon point at nothing.'
```

Moments, Inflow, Rose and Kollection do (Map did until its Places, 2026-10-23). `korners doctor` and the `across_korners`
request spec both fail a korner with a primary resource that does neither,
naming what to add (`Kronk::KornerRecords.attachment_gaps`).

#### 2.3 The model

`app/models/korner_attachment.rb`. `Kronk::KornerRegistry.model_for(slug)`
resolves a slug to the class of its manifest's `primary: true` resource, so
`source_record` and `target_record` find the rows. The primary resource also
names its page, which every link to one of its records points at:

```yaml
resources:
  - name: albums
    primary: true
    path: /hub/albutts/albums/:id # or :slug, as /hub/krew/:slug
```

Without a `path:` it is `/hub/<slug>/:id`.

What a record answers for the things pointing at it (who can see it, who
looks after it, its title and page) is in `Kronk::KornerRecords`
(`app/lib/kronk/korner_records.rb`), shared with link previews. A model with
`visible_to?` and an `owner_id` or `account_id` needs nothing there; a model
without them gets a line in `SEEN_BY` / `LOOKED_AFTER_BY`, matching what its
own API allows, or it is treated as private and unowned. Validations check that the
kind is known, that both manifests consent, and that both records exist.
Scopes: `from_source(slug, id)` and `to_target(slug, id)`.

#### 2.4 Spawning and cleanup

A source model opts in with the concern:

```ruby
class Event < ApplicationRecord
  include Kronk::AttachmentSource
  self.attachment_source_slug = 'kalendar'
end
```

`Kronk::AttachmentSource` (`app/models/concerns/kronk/attachment_source.rb`):

- **After create**, for each `spawn` entry whose `trigger: field:<name>` is
  truthy on the record, runs the registered factory and writes the
  attachment row.
- **After destroy**, destroys every `spawn` target and its row, and deletes
  the other rows, including those pointing at the record. Link targets
  survive.

Every linkable korner's primary model includes it, whether or not it spawns;
the cleanup is what most of them need.

Only `field:` triggers are built; `event:<bus-event>` triggers are not (see
[Open](#open)).

#### 2.5 What a link does: `Kronk::AttachmentEffects`

Most links are only a row. A few pairs keep something else in step with
it: an event or album linked to a Krew joins the Krew's audience, so its
members can open it and the Krew page lists it (decisions.md, 2026-10-22).
`Kronk::AttachmentEffects` (`app/lib/kronk/attachment_effects.rb`) holds
those pairs, keyed by the **unordered** pair of slugs, so a link behaves the
same whichever end made it (album → krew or krew → album):

| Pair                                                   | Handler                  | What follows                                                                      |
| ------------------------------------------------------ | ------------------------ | --------------------------------------------------------------------------------- |
| kalendar ↔ krew                                       | `Kronk::EventLinks`      | The Krew joins the event's post audience; the Krew's emergence gets the event too |
| kalendar ↔ freethedream                               | `Kronk::EventLinks`      | The emergence's Krew joins the event's post audience                              |
| albutts ↔ krew                                        | `Kronk::AlbumLinks`      | The Krew joins the album's audience (`album_krews`) and its posts'                |
| art / cinema / karporn / kronikles / wachuneed ↔ krew | `Kronk::RecordKrewLinks` | The Krew joins the record's audience (`record_krews`) and its post's              |

The audience only widens when the record's owner makes the link and is in
the Krew; a link anyone else makes stays a link. Every way of linking such a
pair goes through the registry: `AttachmentsController` create and destroy
call `linked` / `unlinked`, and a space's own Link buttons call
`AttachmentEffects.link!` / `unlink!` rather than writing the audience
themselves. Where the audience can be set some other way (an album's
composer picks its Krews), that write keeps a link beside it (`AlbumKrew`'s
callbacks, `EventLinks.posted`), so the row and the audience never disagree.

A new pair adds a module with `linked(attachment, actor)` and
`unlinked(attachment)` (optionally `removable?(attachment)`, which turns a
destroy into a 422) to `AttachmentEffects.handlers`, and reads the two ends
with `AttachmentEffects.ends(attachment, '<its slug>')`, never with
`source_*` / `target_*` directly. It also lists the pair in a manifest's
`konnect.effects` (§2.6), or the doctor fails.

A korner whose records can be for Krews and has no Krew column of its own
uses the shared one: include `Kronk::KrewAudience` in its model (it adds
`record_krews` and `krews`, keyed by the korner slug and record id), point
Reachable's `reachable_krew_scope` / `reachable_krew_member?` at
`audience_krew_scope` / `audience_krew_member?`, pass `krew_ids:
record.krew_ids` when it posts its feed card, include `KrewAudienceParams`
in its controller (`sync_krew_audience!(record)` after create and update:
top-level `krew_ids`, as albums take), serialize `krews` as albums do, add
its slug to `Kronk::RecordKrewLinks::SLUGS`, and list the pair in
`krew.yaml`'s `konnect.effects`. Each `RecordKrew` keeps a Konnection to its
Krew beside it, as `AlbumKrew` does.

#### 2.6 The manifest's Konnections: `konnect:`

A korner Konnects only where the **Konnect grid** says (decisions.md,
2026-11-08, which replaced "any creation Konnects to any other"):
everything Konnects to a Krew, a projekt (`freethedream`), an event
(`kalendar`) or a Place (`map`). `attaches:` / `accepts:` say a korner takes
links at all; the `konnect:` block says where and how:

```yaml
konnect:
  # Its kind, and where it Konnects: per korner, `space` (turns a section
  # on there, with New and Add existing) or `link` (ties one record).
  kind: happening
  to:
    krew: space
    freethedream: space
    map: link
  # What one of its records is called beside its title ("the Ember event").
  noun: event
  # Konnect can make a new one of these from anywhere: the picker's
  # "New …" opens compose.route with ?konnect=<source slug>:<source id>,
  # and the composer Konnects what it makes to that source.
  make: true
  # What a Konnection with a given space does beyond the link itself.
  effects:
    - with: krew
      does: "The Krew joins the event's audience and the Krew page lists it under Kalendar; …"
  # Its tools: a tile each in these spaces' Konnect grid, turning that
  # section on there.
  tools:
    - key: schedule
      name: Schedule
      icon: hourglass
      to: [freethedream]
```

- **`tools`** are parts of a korner that a page turns on as a section of
  its own, rather than records to link (decisions.md, 2026-12-11). Each is a
  tile in the Konnect grid of the spaces it's `to`, beside the korners,
  shown where the page lists its `key` in `turnOnSlugs` and handles
  `onTurnOnSpace` (`components/attachment_picker.tsx`). Kalendar's
  Schedule on a projekt is the first.

- **`kind`** and **`to`** are the korner's row in the Konnect grid. A
  pair is offered (the picker, `hooks/useAttachTargets.ts`) and accepted
  (`POST /api/v1/attachments`, `Kronk::KonnectGrid`) when either side's
  `to:` names the other; anything else is refused with "… don't Konnect".
  Links Kronk makes itself (a Krew audience from a composer, an event's
  Place) and links made before the grid are untouched. **Where does a new
  korner Konnect?** Start from its kind's row and argue only for what
  differs, in its PR:

  | kind      | typical row                                                                   | examples                                    |
  | --------- | ----------------------------------------------------------------------------- | ------------------------------------------- |
  | group     | others Konnect to it (`to: {}`)                                               | Krew                                        |
  | happening | `space` on Krew and projekt, `link` to a Place                                | Kalendar, Huddle                            |
  | work      | `link` to Krew, projekt and event (a `space` on a Krew once it has a section) | Art, Cinema, Booth, Kronikles, Albutts      |
  | exchange  | `link` to Krew and projekt                                                    | Wachuneed                                   |
  | talk      | `space` on Krew and projekt                                                   | Kuestions; Kommons Konnects nowhere for now |

  `space` on a Krew means the Krew page has a section for it. A space that
  is turned on when picked rather than by linking one record is listed in
  the page's `TURN_ON_SPACES` (`krew_detail.tsx`: Kuestions); Albutts and
  Kalendar turn on when a record is linked. Works don't Konnect to works,
  nor groups to groups, except a Booth set to the Art on its cover.
  `korners doctor` fails a korner that takes links with no `kind:` or
  `to:`.

- **`noun`** is what one of its records is called. Wherever Kronk names
  a record (Konnected cards and tiles, the Konnect row, Same as, pop-ups and
  notes) it says the title and the noun: "the Ember event", "the Ember
  Krew". The records around one situation often share a title, so a title
  alone can't tell them apart (decisions.md, 2026-10-26). Every korner that
  takes links needs one (`korners doctor`). The attachments and candidates
  APIs send each record's own `noun` (a FreeTheDream gang says gang), and
  `hooks/useRecordName.ts` does the naming.
- **`make: true`** says the korner's composer Konnects what it makes
  (`useKonnect`, §4.4). The Konnect picker then offers **New …** (the
  manifest's `compose.label`) once this space is picked, from any record,
  and opens `compose.route` with `?konnect=<source slug>:<source id>`. It
  needs somewhere to go and a label: the manifest's `compose:`, or its own
  `route:` and `label:` inside `konnect:` when the Ж menu's composer isn't the
  one that makes the korner's linkable records (Map's composer makes treks;
  a Place has its own composer). It also needs a korner that takes links.
  Every korner whose composer calls `useKonnect` says it: Albutts, Art,
  Booth, Cinema, FreeTheDream, Huddle, Kalendar, Karporn, Kommons, Krew,
  Kronikles, Kuestions, Map and Wachuneed. A composer that Konnects but
  isn't offered as New … is a gap (decisions.md, 2026-10-25).
- **`effects:`** lists, per other korner (`with:`), what a Konnection does
  beyond being a link (`does:`, one sentence a member could read). It is
  exactly the pairs in `Kronk::AttachmentEffects` (§2.5): Kalendar ↔ Krew,
  Kalendar ↔ FreeTheDream, Albutts ↔ Krew, and Krew with Art, Cinema,
  Karporn, Kronikles and Wachuneed. A pair can be listed from either
  end or both, in that end's words.

`korners doctor` (`Kronk::KornerKonnect`, also run against the real
manifests by `spec/lib/mastodon/cli/korners_spec.rb`) fails a block that
isn't that shape, a korner that takes links with no grid row (`kind:`,
`to:` naming korners that take links, as `space` or `link`), `make: true` with no route (`konnect.route` or
`compose.route`) or label, or on a korner with
`no_attachments:`, an `effects` entry whose pair has no handler, and a
handler whose pair neither korner lists, so the manifests stay the true
list. `GET /api/v1/korners` serves the block as `konnect` (`ApiKornerJSON`).

#### 2.7 Same as: a Konnection that carries audience

A link can say that one end's audience **follows** the other's
(decisions.md, 2026-10-25). The row's `metadata.audience_follows` names
the end that leads: `'target'` (the source follows the target) or
`'source'` (the target follows the source). A record follows one leader at
most; setting a new follow drops its old one. Clients never write the key
into `metadata` themselves (create strips it); they ask for it (§3.1).

`Kronk::Audience` (`app/lib/kronk/audience.rb`) reads and writes every
korner's audience as `{ tier:, krew_ids: }`, through one adapter per
korner, each using the model's own columns so `visible_to?` and the
`visible_to` scopes are unchanged:

| Korner                                              | Adapter        | Reads / writes                                                                                            |
| --------------------------------------------------- | -------------- | --------------------------------------------------------------------------------------------------------- |
| albutts                                             | `Album`        | `visibility` + `album_krews` (each a Krew Konnection, §2.5), its posts' reach and Krews; not a Krew album |
| cinema, karporn, kronikles, art                     | `KrewReach`    | `visibility` + `record_krews` (Kronk::KrewAudience) and its post's Krews                                  |
| wachuneed                                           | `ListingReach` | as `KrewReach`, and its feed card's reach (`PublishListing#rescope`)                                      |
| kalendar                                            | `Event`        | reads its post's reach and `statuses_krews`; invite-only or unposted is not followable; never written     |
| booth                                               | `Booth`        | public once published; never followed, never written                                                      |
| kommons, kuestions, krew, huddle, map, freethedream | none           | can't follow or be followed                                                                               |

- **Followable** (`Audience.followable?`): `public`, or `self_only` with
  Krews. Mates, Orbit and owner-only are the leader's owner's, so no.
- **Set** (`follow_error` says why not): the follower's korner writes an
  audience, the leader's is followable, a Krew audience goes only to a korner
  with Krews whose owner is in all of them, and no circle. Then `follow!`
  copies it (`fit`).
- **Follow**: a leader's change reaches its followers synchronously
  (`Audience.changed` → `propagate`, down a chain to `MAX_DEPTH`, each record
  once). Models include `Kronk::AudienceBearer` (an `after_update` on
  `visibility`); `AlbumKrew` reports Krew changes; an event's are reported
  by `EventLinks` (Krew links) and the events controller (re-posting).
  A copy never widens: a leader that is no longer followable holds its
  followers at `self_only`, and Krews a follower can't carry are left out. A
  public leader leaves the follower's own Krews alone.
- **Stop**: clearing the flag or Diskonnecting leaves the audience as it is.
  A change the follow didn't make (the owner's edit) clears it
  (`Audience.changed`, told apart by `Audience.write`).

A new korner joins by adding an adapter to `Audience::ADAPTERS`
(`read`, `read_many`, `write`, `fixed_reason`, `krews?`) and including
`Kronk::AudienceBearer` in its model, or reporting changes itself with
`Kronk::Audience.changed(record)` where its audience isn't a `visibility`
column.

### 3. API

#### 3.1 REST endpoints

`Api::V1::AttachmentsController`, guarded by `KornerAttachmentPolicy`:

```
GET    /api/v1/attachments?source=<slug>/<id>   rows from a record
GET    /api/v1/attachments?target=<slug>/<id>   rows to a record
POST   /api/v1/attachments                      { source_slug, source_id, target_slug, target_id, kind, metadata? }
PATCH  /api/v1/attachments/:id                  { audience_follows: 'target' | 'source' | null }
DELETE /api/v1/attachments/:id
GET    /api/v1/attachments/candidates?korner=<slug>&q=<query>
GET    /api/v1/attachments/audience?korner=<slug>&id=<id>[&for=<slug>]
```

- Lists return newest first, at most 80, and only rows where the viewer can
  see **both** records (`visible_to?` where the model has it; otherwise
  treated as private).
- Create requires looking after the source record (`KornerRecords`), and
  refuses `spawn`: spawns are only made by the framework.
- Delete is allowed for the row's creator, the source owner or the target
  owner.
- Each row serialises with a small `source` and `target` preview: `slug`,
  `id`, `title`, and `url` (the record's page, from `path:`), or
  `missing: true`. Each preview also has `audience` (below), and each row
  `audience_follows` (`'target'`, `'source'` or `null`, §2.7).
- **Same as** (§2.7): create with `metadata: { audience: 'same' }` makes the
  source follow the target. `PATCH` sets or clears it later
  (`audience_follows`, or the shortcut `audience: 'same' | null`, where the
  end you look after follows). Only whoever looks after the follower may
  (403); a leader that can't be followed is a 422 with the reason, and on
  create nothing is made.
- An `audience` is `{ tier, krews: [{ id, name, slug }], hidden_krews,
followable }`: Krews the viewer may not see named are only counted
  (`Kronk::VisibleKrews`); `null` for a korner without one. The index reads
  every row's in a fixed number of queries (`Audience.summaries`).
- `audience` (the endpoint) is a composer's look at a record it could
  follow, before its own record exists: the same fields plus `title`,
  `followable` and `reason` (why not; for a new record in `for`'s korner,
  made by the viewer, when `for` is given). A record the viewer can't see
  is a 404.
- `candidates` searches the target korner's primary model by
  `title`/`name`/`display_name`, limited to what the viewer can see and,
  where narrower, what they may find (`FOUND_BY`: an invite-only Krew only
  for its members). A korner that takes no links returns nothing. It powers
  the picker. A model can search its own way with a class method
  `attachment_search(query)`, and give each row a second line with
  `attachment_subtitle` (`subtitle` in the JSON): a Map Place is found by
  name or address and shows its address.

#### 3.2 Spawn factories

A factory turns a source record into a new target record. Register it at boot
in `config/initializers/attachment_factories/<source>_<target>.rb`:

```ruby
require 'kronk/attachment_factories'

Rails.application.config.after_initialize do
  Kronk::AttachmentFactories.register(source: 'kalendar', target: 'albutts', kind: 'spawn') do |event|
    Album.create!(owner: event.account, title: event.title, visibility: :public)
  end
end
```

The `require` matters: `lib/` isn't autoloaded, and without it the boot fails
with a `NameError`. There are no factories today; the last, `kalendar_albutts.rb`,
went with "spawn an album" on 2026-10-23 and is in git history
(`git log --diff-filter=D -- config/initializers/attachment_factories`).

### 4. React primitives

Listed in [`docs/design.md` (Platform primitives)](../design.md).

#### 4.1 `useAttachments(slug, id)`

`hooks/useAttachments.ts`. Returns the record's attachments with
`addLink` and `removeLink`, over `api/attachments.ts`. Plain component state,
no shared cache.

#### 4.2 `<AttachmentSection>`

`components/attachment_section.tsx`. What a detail page is **Konnected**
to (on screen an attachment is a Konnection: Konnect, Konnected,
Diskonnect), showing both ends: what the record links to and what links to
it. On every detail page it is a row of small squares under the title
(`squares`, Tal, 2026-12-15, as on a projekt since 2026-11-26), one per
record, with + (Konnect) and a pencil that shows Diskonnect for whoever
looks after it when its korner can attach to anything (`useAttachTargets`,
wildcards included). A page on `<KornerDetail>` passes
`attached={{ korner, id, canManage }}` and gets it; the bespoke pages
(album, film, kar, chronicle, proposal, Krew, projekt, event, listing, a
Kuddle room, and the Kuestions reveal sheet) mount it themselves, squares
under their title and a second, `cardsOnly`, lower down.

A Konnected record with something to show is a **card** in that second
instance
(`components/konnected_card.tsx`; decisions.md, 2026-10-26): a Place its
map, an album its photos, an event its date and where, a Booth set, film,
kar or listing its picture, a kronikle its opening lines. Each end in the
attachments API carries `preview` from `Kronk::KonnectedPreview`
(`app/lib/kronk/konnected_preview.rb`), one small builder per korner; a
korner with no builder, or a record with nothing to draw (an album with no
photos), is only a square. A new korner whose records have a picture, a place or
a time adds a builder there and, if it is a new shape, a case in
`KonnectedCard`.

A page that already shows a linked record its own way leaves it out with
`exclude` (a list of `{ slug, id }`, also on `attached`), so it isn't listed
twice: an emergence's event card shows its Kalendar event and its Krew row
its Krew, and a Krew album names its Krew, so their Konnected squares skip
those. `excludeSlugs` leaves out a whole korner, and `leading` puts the
page's own squares first in the same row: the Krew page's and a projekt's
squares for their spaces and sections (which list their albums and events,
so those korners are skipped), an event's Schedule, and then the rest of
what it's Konnected to.

#### 4.3 `<AttachmentPicker>`

`components/attachment_picker.tsx`. The modal behind Konnect: the target
korners as space tiles (Change goes back to them), then a search of the
chosen korner's records through `candidates`, each a title over its
`subtitle` when the korner gives one (a Place's address). When the chosen korner's
manifest says `konnect: { make: true }` (§2.6), a dashed **New …** button
(its `konnect.label`, else `compose.label`) sits above the search: it closes the picker and opens
that composer with `?konnect=<source slug>:<source id>`. From a Krew, New
album and New event make a Krew album or a Krew event, as `?krew=<id>`
always did.

Given `onPick`, the picker saves nothing and hands back the record chosen
(`{ slug, id, title }`), leaving out what `exclude` lists. That is how a
composer uses it (§4.4), since the record Konnecting doesn't exist yet. It
offers no New … then, and Escape closes only the picker.

#### 4.4 In a composer: `useKonnect` and the Konnect row

`hooks/useKonnect.ts`. A composer's Konnections, held until what it makes
exists. `useKonnect(korner, { sourceHandled? })` returns:

- `source`: the record from `?konnect=<slug>:<id>` (or the older
  `?krew=<id>`, read as `krew:<id>`), and `pending`: it first, then any the
  person added;
- `add(target)`, `remove(target)`, `removable(target)`;
- `saved` and `restore(list)`, to keep them in the composer's draft
  (`konnections` in its params);
- `commit(createdSlug, createdId)`: after the create succeeds, POSTs a link
  from the new record to each pending one. A link that fails is returned in
  a list, never thrown, so the record is made either way.

`sourceHandled` is for a composer that Konnects the source its own way: an
album made for a Krew is the Krew's album, and an event made for a Krew is
posted to it (both keep their link through `AttachmentEffects`). Its tile
shows but has no ×, and `commit` leaves it out.

Pass the result to `<ComposeShell konnect={…}>` and the shell draws the
**Konnect row** (`components/konnect_row.tsx`) at the foot of the body,
above the drafts line: a **Konnected** heading, a space tile per pending
record with a × (Diskonnect), and a Konnect tile that opens the picker in
pick mode. A composer outside the shell (Wachuneed's new listing) renders
`<KonnectRow konnect={…} />` itself. `parseKonnectParam(search)` and
`konnectSearch(slug, id)` read and write the URL param.

Every composer passes `konnect`: the prop is required, so leaving it out is
a type error. A composer that makes a record wires `useKonnect` (Albutts,
Art, Booth, Cinema, FreeTheDream projects, Huddle rooms, Kalendar, Karporn,
Kommons, Krew, Kronikles, Kuestions, Map places, Wachuneed listings and shop
items); one that makes nothing new to Konnect passes `null` (editing,
adding to a record that exists, treks, FreeTheDream items, Moments). Editing
something already made has no row: its page's Konnected block does that.
The Kalendar composer's own "Konnect a korner" bar is gone (2026-10-23): it
uses the row like every other composer.

### 5. Where it is used

| Pair                           | Kind | How it's made                                                                  |
| ------------------------------ | ---- | ------------------------------------------------------------------------------ |
| Kalendar → Huddle              | link | Linked from the event                                                          |
| Kalendar → anything            | link | Event composer's Konnect row, or the event detail page                         |
| A composer's korner → anything | link | The composer's Konnect row, or the picker's New … (`?konnect=`), on create     |
| Any linkable korner → anything | link | The Attached block on the record's detail page (every linkable korner has one) |

A link always joins two korners: an album can't link to another album
(decisions.md, 2026-10-22). The picker never offers the record's own korner
and the model refuses it.

The migration ran in phases 1 to 6b (PRs in mid-August 2026). It backfilled
the old `albums.event_id`, `booth_sets.event_id` and
`events.huddle_session_id` values into `korner_attachments`, deleted
`albutts_event_bus.rb`, then dropped the three columns. Booth's composer no
longer offers an event picker; sets are linked from the event side. The
`korner_attachments` migrations of 14 and 15 August 2026 in `db/migrate/` have
the detail.

### 6. Access rules

| Action                        | Who                                                                                                                                                                                              |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Create a `spawn`              | The framework only, on the source author's behalf.                                                                                                                                               |
| Create a `link` / `reference` | Whoever looks after the source record and can see the target, if both manifests consent. A proposal's proposer or claimer; anyone in a Krew. A target they can't see answers 404, as if missing. |
| See an attachment             | Someone who can see both records.                                                                                                                                                                |
| Set or clear Same as          | Whoever looks after the follower, who can see the leader (§2.7).                                                                                                                                 |
| Remove an attachment          | Its creator, the source owner or the target owner, unless the pair says no (a Krew album and its own Krew, §2.5).                                                                                |
| Source destroyed              | `spawn`: target destroyed. Others: row removed.                                                                                                                                                  |
| Target destroyed              | Row removed.                                                                                                                                                                                     |

---

## Framework spec (v0.5)

The framework rules every korner is built against: the manifest, addressing,
storage, communication, access and the feed. "v0.5" is the version of the
draft this started as; the section numbers are kept because code comments
cite them. For the visual system see [`docs/design.md`](../design.md); for
vocabulary, the Language table in the repo [`CLAUDE.md`](../../CLAUDE.md).

Why it exists: korners are built by many hands. Without shared rules each one
reinvents navigation, storage, permissions and look, and the seams between
them are where things leak. The payoff is the feed: one place where Kronk
reads as one thing, with each korner's posts arriving as recognisable cards.

### 1. What a korner is: the manifest

A korner is a space declared by a manifest, `config/korners/<slug>.yaml`.
`Kronk::KornerRegistry` (`config/initializers/kronk_korner_registry.rb`)
loads every manifest at boot. At boot it only logs warnings (duplicate or
reserved slug, no table for `db_namespace`, missing `Status` association); it
never stops the app. `bin/tootctl korners doctor` is the strict check.

**Core spaces** (`core: true`: feed, hub, nudges, profile, settings)
are manifests too. They declare their own `mount:`, have no Hub tile, can't be
tuned out of, and skip the korner checks. A **portal** (`portal: { url: … }`,
YOU) is a live landing page for an external app at `enforced: false`.

#### 1.1 Manifest fields

"Read by" says what uses the field today. A field nothing reads is
documentation only.

| Field                                                                                                                                                                                         | Read by                                                                                                                                                  |
| --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `slug`, `name`                                                                                                                                                                                | Everything. Doctor L1 checks the slug.                                                                                                                   |
| `tagline`, `purpose`                                                                                                                                                                          | The Frame's header shows `tagline`, falling back to `purpose`, `launch.blurb`, then `hub_teaser.static`. `purpose` also shows on the Kommons space page. |
| `icon.material`                                                                                                                                                                               | `useKornerIcon`; doctor L1. (`icon.glyph_path` draws the Hub tile line art; `text_glyph` is ignored.)                                                    |
| `version`                                                                                                                                                                                     | `korners list`.                                                                                                                                          |
| `resources` (`name`, `primary: true`)                                                                                                                                                         | `KornerRegistry.model_for` (attachments, candidates search).                                                                                             |
| `storage.db_namespace`                                                                                                                                                                        | Doctor L2 and the boot check.                                                                                                                            |
| `security` (`permissions`, `visibility_scopes`, `maintainers`, `federates`)                                                                                                                   | Doctor L1 checks the nested shape exists. The values are not enforced.                                                                                   |
| `feed_projection.card`, `.status_association`, `.planned`                                                                                                                                     | Doctor L3/L4.                                                                                                                                            |
| `notifications.types`                                                                                                                                                                         | Per-korner push toggles, `Nudges::Aggregator` windows, doctor L10.                                                                                       |
| `settings`                                                                                                                                                                                    | `KornerSettings` and `/api/v1/korners/:slug/settings`.                                                                                                   |
| `compose` (`label`, `route`)                                                                                                                                                                  | The Ж menu.                                                                                                                                              |
| `views`, `header.rotator`                                                                                                                                                                     | The Frame.                                                                                                                                               |
| `hub_teaser.static`                                                                                                                                                                           | Hub tile and feed settings.                                                                                                                              |
| `emits`, `listens`                                                                                                                                                                            | Doctor (a `listens` nothing `emits` is an issue); `nudges.yaml`'s `listens:` drives `Nudges::EventRouter`.                                               |
| `attaches`, `accepts`                                                                                                                                                                         | [Korner attachments](#korner-attachments).                                                                                                               |
| `konnect` (`make`, `effects`)                                                                                                                                                                 | The Konnect picker's New …; doctor (Korner attachments §2.6).                                                                                            |
| `nodes`                                                                                                                                                                                       | `Kronk::NodeRegistry`: the Directory and doctor L6.                                                                                                      |
| `mount`, `core`, `portal`                                                                                                                                                                     | Routing, Hub and doctor (see above).                                                                                                                     |
| `enforced`                                                                                                                                                                                    | Sidebar, Settings → Korners, and which doctor checks apply.                                                                                              |
| `steward`                                                                                                                                                                                     | The Kommons space page.                                                                                                                                  |
| `render_target`, `storage.media_prefix`, `storage.redis_prefix`, `aesthetic`, `feature_flag`, `launch.cta`, `feed_projection.title_from` / `summary_from` / `links_to` / `default_visibility` | Nothing. Parsed or served, never acted on.                                                                                                               |
| `subscription`                                                                                                                                                                                | Not even parsed. Tune-in is opt-out by default (§8.6).                                                                                                   |

#### 1.2 The manifest is served

`GET /api/v1/korners` returns every manifest (core spaces included) plus the
viewer's `tuned_in`, `tune_in_count` and `unread_count`; `GET
/api/v1/korners/:slug` returns one. The web client's Hub, sidebar, Frame and
Ж menu all read it (`hooks/useKorner`), so a new korner appears without a
client release.

### 2. Language

Use the vocabulary in the repo `CLAUDE.md` (Language). A korner extends it;
it doesn't invent its own word for a shared action (tune in, nudge, froth,
Mate). User-facing strings go through react-intl, which is also where shared
vocabulary stays consistent.

### 3. Aesthetic

Moved to [`docs/design.md` (Aesthetic system)](../design.md). One palette
(Kronk-purple) for everything; a korner is told apart by its icon, name and
content, never colour. Tokens come from `tokens.yaml`; `/styleguide` renders
them.

### 4. Navigation and addressing

- **Every korner lives at `/hub/<slug>`.** Feature code is in
  `features/<slug>/`. Core spaces are the exception (`/home`, `/nudges`,
  `/@:acct`, `/settings`).
- **Views** are `/hub/<slug>/<key>` from the manifest's `views:`; the first is
  the bare path.
- **Settings** are at `/hub/<slug>/settings`; the **composer** at
  `/hub/<slug>/composer`.
- **Items** have a permalink under the korner. Two shapes are in use:
  `/hub/<slug>/<name>` (Kronikles, Cinema, Karporn, Library, Kalendar) and
  `/hub/<slug>/<resource>/<name>` (Albutts, Art, Wachuneed). The name is the
  record's `slug` (`Kronk::NamedLink`, step 1); its number still opens it,
  and the page calls `useNamedLink(param, record.slug)` to put the name in
  the address bar. Every link the client builds (cards, lists, "open" after
  saving) uses the slug, and the server's `Kronk::KornerRecords.path_for`
  fills `:id` with it. Kuestions, Kommons, Huddle, Booth and Map Places still
  use numbers, each saying why in its manifest (`numbered:`).
- **Renames keep the old URL working** with a 301 in `config/routes.rb`
  (`/hub/in-flow`, `/market`, `/hub/marketplace`, …). Feed cards and
  bookmarks hold old URLs.

#### 4.4 Reserved slugs

`config/korners/reserved_slugs.yaml` lists slugs no korner may claim:
platform surfaces (`home`, `explore`, `search`, `settings`, …), framework
roots (`hub`, `kronk`, `feed`), ex-slugs that still redirect, and protocol
paths (`api`, `oauth`, `.well-known`). `tree` is held for a future
invite-lineage space. The boot check warns and the doctor fails on a
reserved or duplicate slug.

### 5. Storage and data

Kronk is one Rails app on one database, so this is naming discipline, not
separate services.

- **Tables** use the korner's `db_namespace` prefix (`chronicles`,
  `art_pieces`, `art_piece_photos`). No separate Postgres schemas.
- **Feed-projected records** carry `status_id` (step 1).
- **Media** reuses Mastodon's `MediaAttachment`: a korner row points at one
  (`KarPhoto#media_attachment`, `BoothSet#audio_attachment`), stored like all
  the instance's media. The per-korner `spaces/<slug>/…` layout that
  `media_prefix` describes is not used.
- **Schema changes** need migration review. Keep them out of UI-only PRs.
- **Self-shaped data** (data about the person rather than the social fabric)
  is meant to live in Anthemos, reached through the membrane, once that
  exists.

### 6. Inter-korner communication

- **No reaching in.** A korner calls another's service objects; it never
  reads another korner's tables directly.
- **The event bus** is `Kronk::KornerEvents` (`lib/kronk/korner_events.rb`):
  in-process, synchronous, not durable. `publish(name, **payload)` calls each
  `subscribe(name)` block in the publisher's thread, logging subscriber
  errors. Push slow work to Sidekiq inside the subscriber. Name events
  `<slug>.<noun>.<verb>`.
- **Declare it** in the manifest: `emits:` for what you publish, `listens:`
  for what you consume. The doctor fails a `listens` nothing emits.
- **Nudges** is the main consumer: an entry in `nudges.yaml`'s `listens:`
  routes the event to a person's Nudges through `Nudges::EventRouter`.
- **Attachments** cover the "this record belongs with that one" case
  ([Korner attachments](#korner-attachments)).

### 7. Security and access control

- **Reach** is the shared rule. Records with their own audience
  `include Reachable` and filter with `visible_to(viewer)`; everything else
  inherits the reach of its `Status`. Reach never widens beyond what the
  author chose.
- **Authorisation** is per controller today: an ownership check for writes, a
  `visible_to?` check for reads. `KornerAttachmentPolicy` is the only
  korner-level policy class. The single shared policy layer the original
  spec called for doesn't exist (see [Open](#open)).
- **Your sacred moon** (in Inflow; was Klot) is the sanctioned exception: its `klot_phase_viewer` scope is
  enforced by ownership plus the share allowlist, and moves to the shared
  layer if one is built (Standard L1).
- **The instance is invite-only.** That is the outer gate; korner rules gate
  within it.
- **Federation is closed** (limited mode, empty allowlist). `federates: false`
  in every manifest. Korner cards are local-only.

### 8. Feed projection and tune-in

#### 8.1 A card is a Status underneath

A korner's feed item is a real `Status` with `source_korner` set and the
korner's record attached, so it uses the normal timeline machinery:
FeedManager, notifications, search, moderation. Don't build a parallel feed.
How to build one: [step 11](#11-feed-projection).

#### 8.2 Card anatomy

Every card renders inside `StatusKornerCard`: korner icon and name, then the
six slots from [`docs/design.md` (Card standard)](../design.md) (`media`,
`badge`, `title`, `meta`, `body`, `actions`), and a tap through to the record.
Korners look alike by structure and differ by icon, name and content.

#### 8.3 Declaring the projection

`feed_projection.card` and `status_association` in the manifest; the card
itself is registered by hand in `korner_cards.tsx`. Generating that registry
from the manifests isn't built.

#### 8.4 Two gates, never conflated

Whether a card reaches someone is two separate questions, asked in this
order:

1. **Permission:** may this person see it? Reach (`StatusPolicy`, `Reachable`)
   decides. This is security.
2. **Tune-in:** has this person tuned this korner out? This is preference.

Never let tune-in stand in for permission. Tune-in is
`Kronk::TuneInGate`, on Home and the public timelines, behind
`tune_in_enforced` (on in production since 2026-10-11). It finds a korner's
cards by `feed_projection.status_post_type`, else `status_association`, so
declare one of them. New accounts start tuned out of a korner unless its
manifest sets `feed_projection.tuned_in_by_default: true` (seven do; a new
korner should not without Tal's say). Detail: `docs/spaces/feed.md` (How korners reach the feed).

#### 8.5 Per-post reach

A korner post uses the platform reach ladder (Just me, Mates, Orbit,
Kronkverse), plus Krews where the korner offers them. The publish service maps
the record's reach to the status visibility. A korner doesn't invent its own
visibility values.

#### 8.6 Tune-in

Every korner can be tuned out of (older comments cite this as §N.5). It is
opt-out: a `korner_tune_outs` row means tuned out, no row means tuned in.
`POST /api/v1/korners/:slug/tune_out` and `/tune_in`; the toggle is on each
korner's settings page and in feed settings. Tuning out takes the korner's
posts out of your feed and changes nothing else: it stays in the sidebar and
on the Hub. Core spaces can't be tuned out of.

Tune-in is the only lever against feed noise, because ranking content by
algorithm is ruled out.

#### 8.7 Launch announcement

Designed, not built: a one-time feed card when a korner opens, exempt from
tune-in (nobody can have tuned in to a korner that didn't exist), carrying
`launch.blurb` and a tune-in button (`launch.cta`). Today `launch.blurb` is
used only as a fallback tagline and by the `KornerStub` placeholder.

#### 8.8 Federation

Closed (§7). If it reopens, korner cards will need a plain-text-plus-link
fallback for other servers.

### 9. The app

The Android app is a separate codebase on Play Store review cadence. The
manifest is served (§1.2) so a client can learn about korners without a
release. The manifest's `render_target` (`native` / `web`) was meant to say
whether the app renders a korner natively or as hosted web; nothing reads it,
and the app decision is open.

### 10. Operations and lifecycle

- **Proposal path.** A new korner, a new visibility scope, a new storage
  pattern, or a change to these rules goes through a Kommons proposal.
- **Lifecycle.** A korner moves from `soon` (manifest and stub, maybe a
  `KornerStub` placeholder from `features/korner_stub/`) to `live`
  (`enforced: true`). What each stage owes is in the Standard (§1).
- **Feature flags** (`config/feature_flags.yaml`, `Kronk::FeatureFlags`)
  gate work that lands dark. A flag not declared is off; per-environment
  blocks override `default:`. The manifest's `feature_flag` field is not
  wired to them.
- **Observability is not surveillance.** Error rates and storage use are
  fine; profiling what people do is not.

### 11. Governance fit

Ideas anyone can plant need no proposal. Anything that changes shared
structure (reach, storage, the feed contract, the manifest schema) is a
Kommons decision.

### 12. Non-negotiables

- No tracking, no data sales, no algorithmic manipulation, no extraction. A
  korner can't introduce any of these.
- Permission is checked before tune-in, always.
- Every korner can be tuned out of.
- Shared systems (tokens, the Frame, `ComposeShell`, `StatusKornerCard`,
  `Reachable`, the event bus) are used as they are. A korner doesn't fork
  one quietly; if it needs something new, that goes into the shared kit first.

---

## Open

Not built, or not decided:

- **One authorisation layer.** Korners authorise in their controllers. A
  shared policy layer (and Klot moving onto it) is still the stated goal, with
  no design.
- **Unused manifest fields.** `render_target`, `media_prefix`, `redis_prefix`,
  `aesthetic`, `feature_flag`, `subscription`, `launch.cta` and the card fields
  `title_from` / `summary_from` / `links_to` / `default_visibility` are read by
  nothing. Wire them or delete them from the manifests and the template.
- **Card registry from manifests.** `korner_cards.tsx` is hand-maintained;
  generating it from `feed_projection` would remove a step.
- **Launch cards** (§8.7) aren't built.
- **Permalink shape.** Both `/hub/<slug>/<id>` and
  `/hub/<slug>/<resource>/<id>` are in use. Pick one for new korners.
- **Ids and deletion.** The original spec wanted Snowflake ids for korner
  records (so ids can't be counted by walking them) and tombstones that
  answer 410 Gone for deleted items. Neither is built: korner ids are
  sequential and deletes are hard deletes.
- **App rendering** (`render_target`): native, hosted web, or hybrid. Not
  decided.
- **Hard-refuse a bad manifest?** The boot check only logs. Whether the app
  should refuse to mount a korner with an invalid manifest is undecided.
- **Attachments:** `event:` spawn triggers, `reference` rows, and
  cross-account linking with the target owner's consent (today only the source
  owner decides) are not built. No manifest-declared `search_endpoint` either;
  the picker always uses `candidates`.
- **K-names.** Whether korner names must follow the K-alliteration (Kommons,
  Kalendar) or it's only a strong habit.

## History

Rewritten 2026-10-05 to describe what is built. The 2026-10-04 consolidation
had merged four documents into this one (the build walkthrough, Proposing a
korner, Anatomy, Korner attachments and the v0.5 framework spec), each with
its own status notes. The walkthrough's Klot example described models that no
longer exist, and it pointed at `dev/tbone`, a deleted branch. Earlier
designs, the attachment phasing table and the v0.5 token tables:
`git show 231cca937:docs/korners/adding_a_korner.md`.
