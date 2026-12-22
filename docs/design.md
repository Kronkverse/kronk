# Kronk design

The visual and layout reference for Kronk: tokens and aesthetic rules, the
Frame every page renders inside, the card standard, the Membrane navigation,
the index of shared platform primitives, signup, and the first-run
walkthrough. It describes what is built. Earlier designs are in git history
(see [History](#history)).

The rules you need day to day are summarised in `CLAUDE.md` under **Aesthetic —
the rules**. This file is the detail behind them.

---

## Aesthetic system

### 1. Identity in one paragraph

Kronk is **one platform, one palette**. Every space wears the same
**Kronk-purple** on a **dark-first** surface. Spaces differ by **icon, name and
content**, never by colour. The look is dark purple-tinted surfaces, an indigo
accent, generous rounding, and a layered purple **cover-glow** on the profile
cover. Titles use a serif display face over a sans body.

#### Principles

1. **Everything through tokens.** Colours, radii, elevation and motion come
   from CSS custom properties generated from `tokens.yaml`. Stylelint checks
   the Kronk-owned SCSS files listed in `stylelint.config.js` (see
   [§2.1](#21-the-pipeline) for what it actually blocks).
2. **Kronk-purple is platform-wide.** Use `var(--accent)`. Don't add a brand
   colour for a korner. There is no colour field in a manifest.
3. **Dark is the default; light is a mirror.** Every themed token has a `dark`
   and a `light` value. Build against the semantic aliases and both themes work.
   Never branch on theme in feature code. Light is switched off for now
   (`decisions.md`, 2026-11-26); keep both values so it can come back.
4. **No planet colours.** The pre-2.0 per-space `--space-color` and
   `planets.tsx` are gone from the code.
5. **Radius by role.** Small for controls, medium for cards, large for hero
   surfaces and sheets, round for pills and avatars.
6. **Semantic over literal.** Use `--accent`, `--surface-elevated`,
   `--decision-agree`, not the palette token behind them. That is also what
   makes Personal Appearance work ([§2.8](#28-the-per-user-layer--personal-appearance)).
7. **No emoji in Kronk's own interface** (Tal). Where a picture is wanted,
   use an icon: a space's glyph (`useKornerIcon`) or a Material Symbol. A card
   with no image shows its space's glyph (`.space-card__photo--placeholder`).
   Words, not pictographs, in labels, previews and push text. Plain
   typographic marks (✓, ♥, ✦) are type, not emoji. The one exception is
   Nudges reactions, which stay emoji (Tal). What people write in their own
   posts and messages is theirs.

---

### 2. Design tokens

#### 2.1 The pipeline

```
app/javascript/mastodon/tokens/tokens.yaml     ← the source (edit this)
        │  bin/generate-tokens
        ▼
app/javascript/styles/mastodon/_tokens.scss    ← GENERATED, never hand-edit
```

- Themed tokens are `{ dark: …, light: … }`. Theme-invariant ones (fonts,
  radius, elevation, motion) are a single value.
- The generator writes `--<section>-<token>` on `:root` (dark) with overrides
  under `:root[data-theme='light']`. The `semantic` section also gets short
  aliases (`--accent: var(--semantic-accent)` and so on). Feature SCSS uses the
  short names.
- Palette entries are OKLCH triples. The generator writes a hex fallback and
  an `@supports (color: oklch(…))` block with the native value.
- CI (`test-js.yml`) runs `bin/generate-tokens --check` and fails on drift.
  Always regenerate after editing `tokens.yaml`.

**What stylelint enforces** on the governed files: a bespoke back-link class
is an **error** and fails `lint` (see [§4.3](#43-navigation--chrome)). Raw hex
(`color-no-hex`) and pixel or rem `border-radius` values are **warnings**. They
show up in the lint output but do not fail the build. Files outside the
governed list aren't checked for either.

#### 2.2 Palette

The raw purple ramp, `--kronk-purple-{primary,bright,deep,muted,accent}`. All
five sit on one anchor hue, **285°** (violet), and differ in lightness and
chroma. The values are in `tokens.yaml`. Feature code should rarely use these
directly. The exceptions are glows and tints that want the palette itself (the
cover-glow, the Membrane focus ring).

#### 2.3 Semantic tokens (the contract)

Build against these. Values are in `tokens.yaml`; the table shows the dark
theme.

| Token                                                   | Dark                        | Use                                   |
| ------------------------------------------------------- | --------------------------- | ------------------------------------- |
| `--accent`                                              | `#4414cc`                   | CTAs, active states                   |
| `--accent-text`                                         | accent mixed toward text    | Accent as text: links, meta, labels   |
| `--text-on-accent`                                      | `#ffffff`                   | Text on the accent                    |
| `--surface-primary`                                     | `#191b22`                   | Page background                       |
| `--surface-elevated`                                    | `#292938`                   | Menus, raised panels                  |
| `--signal`                                              | `--kronk-purple-bright`     | A space's glyph and label, everywhere |
| `--surface-card` / `--surface-card-inset`               | `#1b1b1f` / `#25252b`       | Cards; the well a picture sits in     |
| `--surface-stage`                                       | `transparent`               | The page panel inside the Stage       |
| `--border-default`                                      | `#47368b`                   | Borders on interactive surfaces       |
| `--border-subtle`                                       | `#2a2740`                   | Hairlines, the Membrane wire          |
| `--text-primary` / `--text-secondary` / `--text-muted`  | `#ece9f5` / … / …           | Text, strongest to faintest           |
| `--warning-red`                                         | `#ef4444`                   | Alerts                                |
| `--destructive`                                         | `#c75d6e`                   | Delete / leave CTAs (a softer rose)   |
| `--success-green`                                       | `#4b9160`                   | Success                               |
| `--decision-agree` / `-abstain` / `-block` / `-pending` | green / slate / red / amber | Kommons votes and outcomes            |
| `--tile-glyph-on` / `--tile-glyph-off`                  | `#8c7dff` / `#4e4a72`       | Hub tile glyphs, tuned in / tuned out |
| `--tile-text`                                           | `#ece9f5` (both themes)     | A korner's name on its Hub tile       |

Kosmos has its own `--kosmos-*` tokens (the background canvas, see
[Frame](#frame)). They are theme-invariant on purpose.

#### 2.4 Typography

| Token            | Value                                                 |
| ---------------- | ----------------------------------------------------- |
| `--font-display` | `'Liberation Serif', Georgia, serif`                  |
| `--font-body`    | `mastodon-font-sans-serif, sans-serif`                |
| `--font-mono`    | `'Roboto Mono', 'Fira Mono', ui-monospace, monospace` |

**Three roles, one each** (Tal, 2026-11-28):

- **Display serif names things**: a page's title, section headings, the name
  of a thing on a tile, card or wheel, and the label style. Never bold.
- **Body sans is what you read or press**: descriptions, meta lines,
  buttons, pills, form fields and their labels.
- **Mono is for numbers and times** where digits should line up. Not for
  labels.

A member's own display and body fonts (§2.8) swap the family inside a role;
the roles stay put.

**The type scale.** Every `font-size` in Kronk's SCSS is one of these
(`tokens.yaml` `type`, in rem so UI scale reaches it):

| Token            | Size | Use                                        |
| ---------------- | ---- | ------------------------------------------ |
| `--type-display` | 38px | A page's title                             |
| `--type-xl`      | 30px | Sub-page titles                            |
| `--type-lg`      | 22px | Section headings                           |
| `--type-md`      | 18px | The name of a thing on a tile, card, wheel |
| `--type-base`    | 15px | Body text, buttons, pills, fields          |
| `--type-sm`      | 13px | Meta, captions, help text, the label style |
| `--type-xs`      | 11px | Badges, counts                             |

**Two weights**: `--weight-regular` (400) and `--weight-strong` (600).

**The label style** is small capitals over a group of things ("SIGNED UP
TO"): `@include kronk-label` (`_mixins.scss`), the serif at `--type-sm`
with one letter-spacing (Tal, 2026-11-29: at 11px it read too faint). A form field's label is sentence case at
`--type-sm` in the sans, not this.

The `/styleguide` page shows each step in its role.

**Lint holds it.** Every stylesheet, by default, fails `lint` on a
`font-size`, `font-weight` or `font-family` that isn't a token (`em`, `%` and
`inherit` are fine), so a new page can't pick its own type. A real exception,
such as an icon or glyph sized by `font-size` or the wordmark, carries
`// stylelint-disable-next-line declaration-property-value-allowed-list --
type: <why>`. Upstream Mastodon stylesheets (`components.scss`, `forms`,
`admin`…) are listed off the rule in `stylelint.config.js` and come off that
list as they move. A size that has to change with the screen steps between
tokens at a breakpoint rather than using `clamp()`.

#### 2.5 Radius

Everything rounds. If a surface can't take a radius, it becomes a hairline
divider, not a box.

| Token             | Value   | Use                                                    |
| ----------------- | ------- | ------------------------------------------------------ |
| `--radius-small`  | `6px`   | Chips, small icon buttons, focus rings, dropdown items |
| `--radius-medium` | `10px`  | Cards, panels, dropdowns, sidebar tiles, menu items    |
| `--radius-large`  | `16px`  | Hero surfaces, the sidebar, hub cards, menus, modals   |
| `--radius-round`  | `999px` | Pills, tags, badges, capsule buttons, avatars, toggles |

Primary CTAs are round pills. Secondary buttons are small or medium. Borders on
interactive surfaces are 1–1.5px in `--border-default` or an accent tint.

#### 2.6 Elevation

`--elevation-subtle`, `--elevation-card`, `--elevation-floating`,
`--elevation-menu`. Pick the level by role; don't compose shadows by hand.

#### 2.7 Motion

| Token           | Value                               | Use                         |
| --------------- | ----------------------------------- | --------------------------- |
| `--dur-fast`    | `120ms`                             | Hovers, small state changes |
| `--dur-medium`  | `200ms`                             | Most transitions            |
| `--dur-slow`    | `400ms`                             | Sheets, large reveals       |
| `--ease-out`    | `cubic-bezier(0.16, 1, 0.3, 1)`     | Enter transitions           |
| `--ease-in-out` | `cubic-bezier(0.65, 0, 0.35, 1)`    | Move and resize             |
| `--ease-spring` | `cubic-bezier(0.34, 1.56, 0.64, 1)` | Emphasis                    |

The section in `tokens.yaml` is `motion`, but the generated names are
`--dur-*` and `--ease-*`. There are no `--motion-*` properties.

#### 2.8 The per-user layer — Personal Appearance

Members can tune a slice of the look (Settings → Appearance). The client
applies it in `utils/personal_appearance.ts` by setting properties on `:root`,
over the generated defaults:

- **Purple hue** (`web.personal_purple_hue`): rotates all five
  `--kronk-purple-*` tokens and `--accent` around a new hue, clamped to
  260–350° so it stays purple.
- **Accent** (`web.personal_accent`): a hex override for `--accent`. The server
  rejects anything outside the purple band (`purple_accent?` in
  `Api::V1::Settings::AppearanceController`).
- **Display and body font**, from fixed lists.
- **UI scale** (small / default / large / xl), applied as `zoom` on `<html>`.
- **Theme** and **reduce motion**, which are the Mastodon settings.

**Why this matters for everything you build:** a component that hard-codes a
hex, or reaches past a semantic alias to a raw value, silently opts the member
out of their chosen accent, theme or scale.

---

### 3. Signature treatments

#### 3.1 The cover-glow

The layered radial purple glow on the profile cover, as a mixin in
`_mixins.scss`:

```scss
@include kronk-cover-glow($radius: 24px);
```

The bright layer is tokenised to `--kronk-purple-bright`. The deep and base
layers (`rgb(86 58 204 / 40%)`, `#241a44`, `#0d0a1c`) are the glow's own
gradient and the one sanctioned set of raw values. Today only the profile
(`_kprofile.scss`) uses it. Reach for it before writing a new header gradient.

#### 3.2 color-mix for tints

Translucent variants (hover states, chip fills, selection) are
`color-mix(in srgb | oklab, var(--token) N%, transparent)`, never a parallel
hard-coded rgba. The tint then follows the token, including a member's own
accent.

---

### 4. The component kit

Reuse these before building anything new. The full index is
[Platform primitives](#platform-primitives).

#### 4.1 Settings widgets (`features/settings/setting_widgets.tsx`)

Every settings control is a `SettingRow` (label, hint, control) wrapping a typed
widget: `BooleanWidget`, `EnumWidget`, `MultiEnumWidget`, `DurationWidget`, and
the appearance-only `AccentWidget` and `HueWidget`. Classes are
`korner-settings__*`. Personal settings and each korner's settings space use
them.

#### 4.2 List manager (`features/settings/list_manager.tsx`)

`ListManager<T>` fetches a collection and renders each entry as a row with a
remove button (optimistic, restored on failure). Callers pass accessors and a
`removeItem` callback. Used for mutes, blocks and domain blocks (privacy
settings) and in feed settings. Classes are `settings-list-manager__*`.

#### 4.3 Navigation & chrome

- **`HubSwitcher`** (`features/ui/components/hub_switcher.tsx`): the platform
  nav. The top variant is the Membrane (see
  [Membrane navigation](#membrane-navigation)). The bottom variant is the
  phone tab-bar.
- **`KronkMenu`** (`features/ui/components/kronk_menu.tsx`): the floating Ж
  button. See [Frame](#frame) (OVERLAY).
- **Settings navigation** (`features/settings/nav.tsx`). The profile entry
  goes to `/@:acct/shelves`. Editing a profile is Arrange mode on the shelves;
  the old `/@:acct/edit` composer is gone.
- **Server-rendered settings and admin** (`/settings/*`, `/admin/*`,
  `/filters`) have a left sidebar (`shared/_kronk_settings_nav.html.haml`):
  every item in `config/navigation.rb`, each section's pages nested under
  it. Moderation and Administration are headings that always show their
  pages; a section that is itself a page shows its pages while you're in it.
  Below 900px it folds behind a menu toggle above the content.
  These pages wear the app's dress (2026-11-23,
  `styles/mastodon/_kronk_rails_pages.scss`): the page sits in a Stage
  panel (`--surface-stage`, pale in light, transparent on the starfield
  in dark), the top-left back pill is the app's `.space-badge`
  (`shared/_kronk_back_badge`: "Settings" on the member pages, "Kronk" in
  admin, so the sidebar has no "Back to Kronk" item), and the title is the
  space header title. Mastodon's colour variables (`--background-color`
  and the rest) are mapped onto the semantic tokens inside them, so its
  tables, cards and fields follow both themes; forms, buttons (the rose
  `--destructive` pill), tabs, list filters and notices are restyled to
  the kit. The static chrome (`shared/_kronk_static_chrome`) draws the
  app's five pillars, avatar and all, and the phone tab bar.
- **Theme on Rails pages.** Every page stamps `data-theme` (`applyThemeVariant`
  from `mastodon/common`), not only the app, so the light tokens turn on
  there too. A page that sits straight on the starfield with no Stage panel
  (sign-in and the other Devise flows, sign-up, the signed-out landing)
  pins the dark skin with `content_for :page_theme, 'default'`
  (`ApplicationHelper#page_theme`): the starfield is dark in every theme.

**Back navigation: one pattern.** Two primitives cover it:

1. **`SpaceBadge`** (automatic). Every `/hub/<slug>` page gets the top-left
   `← <name>` pill from the Frame. It steps one level up the URL: a korner root
   or one of its views goes to `/hub`, and a deeper page goes to the korner
   root (`auto_space_badge.tsx`). On settings pages `SettingsBadge` takes the
   slot and returns to the space you came from. A deeper page opened from
   another page of the same korner goes back to that page when the link
   carries `state: { backTo }` (2026-10-12): a Kommons proposal opened from
   the Open face returns to the Open face. A page whose layers the URL
   doesn't show says its own parent with `useSpaceBack({ href, label })`
   (`components/space_back.ts`, 2026-10-19), and the badge goes one layer up,
   named for it: a FreeTheDream fractal backs up to its gang, a gang to its
   emergence. Such a page draws no back chip of its own. And a page that
   shows things from other korners says so with `useComeBackHere({ href,
label })` (2026-11-11). While it's open, the router stamps any link into
   another korner with `backTo` and `backLabel`, and a deeper page there
   backs up to it, named for it: a Krew's event in Kalendar, or its musik in
   Booth, returns to the Krew. A korner root reached that way (from the rail,
   say) still backs out to `/hub`. A composer opened that way from a record
   (`?konnect=`, or a Krew's `?krew=`) passes the way back on to what it
   makes (2026-11-21): an album made from a Krew backs up to the Krew, not
   to Albutts (`konnectedFrom` in `components/router.tsx`).
2. **`<BackToKorner>`** (explicit), for a detail page that needs a chip to a
   specific parent. Renders `.kronk-back-chip`. Only where the Frame shows
   no space badge (a profile's pages, say): a page never has two back
   buttons. `<KornerDetail back>` enforces it (2026-11-23): on a korner page
   it sets where the badge goes (`useSpaceBack`) instead of drawing a chip,
   so the one badge reads "All brands" and goes there.

A hand-rolled "← Back" link or button is banned. On the governed files,
stylelint fails any class matching `__back`, `__back-link`, `__back-button`,
`__back-chip` or `__back-to-*` (`selector-disallowed-list`). Words like
`__back-btn` (Kommons "back a proposal") and `__backdrop` are deliberately not
matched. A real step-back inside a flow (a wizard, a form's cancel) uses
`<KornerPill>`; the ban is on the shape, not the flow. Breadcrumbs (`__crumb`)
are a different pattern and aren't banned.

**The Ж menu owns the platform verbs.** Post (or New chat in Nudges), Search,
Settings and Edit live on the Ж menu on every signed-in page. Don't add a
page-level `+`, `New X`, `Settings`, `Edit` or gear chip.

**Which moons where** (Tal, 2026-10-15 and 2026-10-17). In this order, as
the fan opens:

| Moon         | Where                                                                                                                                                                                                                                                                                                                                                                                                                                                  | From                                                        |
| ------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------- |
| **+**        | Only where something can be added. A korner's own views (its landing and the `views:` in its manifest) when it declares `compose:`; Home; Nudges (New chat); a Mate's profile you can post on; an album open to you (Add photos); your own shop (Add an item); a Kommons space or node page (a proposal about it); a Krew you're in (a post, album or event for it, following the open space). Never on a single item, a proposal or your own profile. | `usePostTarget` + `isKornerView`, or a page's `post` action |
| **Edit**     | Only on a single thing you can edit (see below).                                                                                                                                                                                                                                                                                                                                                                                                       | the page's `edit` action                                    |
| **Share**    | Every page, Settings and Nudges included: the page's own address.                                                                                                                                                                                                                                                                                                                                                                                      | built in                                                    |
| **i**        | Every page a space owns (see About this space).                                                                                                                                                                                                                                                                                                                                                                                                        | built in                                                    |
| **Propose**  | Every page with a node, except a Kommons space or node page, where the + is the proposal.                                                                                                                                                                                                                                                                                                                                                              | built in                                                    |
| **Search**   | Every page.                                                                                                                                                                                                                                                                                                                                                                                                                                            | built in                                                    |
| **Settings** | Every page: the settings of the space you're in, else the settings hub.                                                                                                                                                                                                                                                                                                                                                                                | built in                                                    |

Anything else a page adds (Send a rose) sits with Edit. There is
no Invite.

- **Search** is also a bar at the top right of a wide screen
  (`features/ui/components/top_search.tsx`; below the rail's breakpoint it
  is only in the Ж menu). Either way in carries the space you were in
  (`?in=<slug>`), and the search page lists that space's results first,
  under its name, with the rest of Kronk after
  (`features/kronk_search/order.ts`).
- **Post** (the +) comes from the manifest's `compose:` block, on the
  korner's own views only (see the table above). On Home it is the plain
  status composer.
- **Settings** is context-aware: it opens the settings for the space you're in
  (a korner, a Krew, a chat, feed, profile, Hub).
- **About this space** (the i moon, Tal, 2026-10-16) is on every page a
  space owns: korners, Home, profiles, Nudges, the Hub, Settings. It opens
  `<SpaceInfoDialog>`, a centred box with the space's icon, name and tagline,
  then **What it is**, **Why it's here** and **How it works**, all read from
  the manifest's `about:` block (`what`, `why`, `how` as a list). Filling a
  space in is a manifest edit. A section with nothing written is left out;
  without `about.why` the manifest's `purpose` stands in. Which space a page
  belongs to is `spaceSlugForPath` in `kronk_menu.tsx`; the search page and
  `/kronk` pages have none, so no i moon. It is the one place a space
  explains itself: no first-visit banners or "how it works" strips on the
  page itself (Tal, 2026-10-26). What one would say goes in `about.how`.
- **Share** is a built-in moon on every page, Settings and Nudges included
  (Tal, 2026-10-13; everywhere since 2026-10-17: "someone might want to
  share where a settings option is"). `kronk_menu.tsx` opens
  `<ShareSheet>` for the page's address, titled with the space's name.
  Someone without an account who follows the link is asked to sign in. **There is
  no Invite** (Tal, 2026-10-17: "there should be no invite anywhere, only
  share"). The Ж Invite moon and its `POST /api/v1/space_invites` are gone,
  and no space gets an Invite button of its own. Joining Kronk from `/me`
  and inviting people into a Krew are different things and stay.
- **Edit lives in the Ж menu** (Tal, 2026-10-09). It appears when you're on a
  single item you can edit: your post, event, Wachuneed listing, Booth set,
  proposal (until it's actioned), album, a Moment's caption in the viewer,
  or an album photo in the lightbox (its caption, and for the album's
  owner the cover). The page registers it with
  `useRegisterPageAction` (or `<PageActionRegistrar>` from a class component),
  key `edit`, owner only, and it runs the page's existing edit flow. **There
  is no inline Edit button on a detail page**: the moon is the one way in.
  Modals and full-screen viewers register theirs with `overlay: true`; the
  menu then lifts itself above that layer (and out of `inert`), and closing
  the overlay hands the page's own Edit back (registrations stack per key).
  The one exception is lists: an item in a feed or grid (a post's action bar,
  a Booth card's menu) keeps its own Edit, because the Ж menu can't know which
  item in the list you mean. A reactions bar shown inside an item's own view
  passes `hideEdit` to `<StatusEngagement>`.
- **A post's action bar is Reply · Froth · Nudge · Repost** (Edit where
  Nudge is, on your own posts). There is no … menu (2026-11-08): deleting a
  post, pinning it and who can see it live inside Edit, at the top of the
  composer (`features/compose/components/edit_indicator.jsx`). The froth
  count opens who frothed it at `/@<acct>/<id>/froths` (`/favourites`
  still works for old links). **A comment under a post is Reply · Froth**,
  and your own comment adds a **⋯** at the end of its row with **Edit**
  (the comment becomes a box in place, Save or Cancel; it then shows
  "edited" after its time) and **Delete** (after asking). A comment
  nobody has replied to is deleted; one with replies stays in its place
  as "This comment has been removed", its words gone, so the replies keep
  their thread (`DELETE /api/v1/statuses/:id/comment`,
  `statuses.comment_removed_at`; `components/status/comment_menu.tsx`;
  Kommons "Edit comment", Tal 2026-12-21). A comment has no page of its
  own, so it can't use the Ж menu's Edit.
- **A person's row shows no follower or Mate count** (Tal, 2026-11-12,
  Kommons "Froths": how many Mates someone has isn't something to show).
  The shared `<Account>` row keeps its second line for a verified link or
  a mute's time left. The hover card over a name and a new-Mate
  notification show no count either; the hover card keeps who you both
  know, or that you're Mates.
- **The moons always open on screen.** The Ж can sit anywhere along either
  side and a page can add moons, so the fan isn't fixed per corner:
  `layoutMoons` (`kronk_menu_layout.ts`) measures where the Ж is when the
  menu opens (and on resize while open), keeps the corner's usual direction
  and 50° spacing when they fit, and otherwise turns the fan toward the free
  space, tightens the spacing (never so far that moons touch) and reaches a
  little further out. When there are more moons than one arc can hold
  where it's parked (a corner takes about five), **the Ж steps in from the
  wall** while open, and from the top or bottom edge if it must, as far as
  it takes for one arc to fit, and goes back on close (Tal, 2026-10-15). A
  viewport too small even for that gets each moon clamped inside it. Its
  tests cover corners, mid-edges, top and bottom edges, a 360×640 phone and
  3 to 10 moons, and check that no moon covers another.

Controls that act on the page itself (edit a description, save a form, toggle a
mode) are fine. The rule is only about duplicating the platform verbs.

#### 4.4 Kommons cards

`_status_kommons_card.scss` and `_kommons.scss` draw proposals and decisions
with the `--decision-*` tokens and `color-mix()` tints. Use them as the
reference for any voting UI.

#### 4.5 The live styleguide

`/styleguide` (`features/styleguide/index.tsx`, `_styleguide.scss`) renders the
tokens and primitives live. Check it before proposing a new component.

---

### 5. The korner framework

Korners are declared by a manifest, `config/korners/<slug>.yaml`, mounted at
`/hub/<slug>`, and held to `docs/korners/korner_standard.md`. The field
reference and the build walkthrough are in `docs/korners/adding_a_korner.md`.
The visual points:

- **No colour field.** Identity is name and icon.
- **Feed projection.** `feed_projection.card` names the korner's feed card
  (for example `kommons_card`, rendered by `StatusKommonsCard`). Every feed card
  sits on `<StatusKornerCard>` and the [Card standard](#card-standard). A
  korner's post is the person's own words, or the record's title when they
  wrote none, linked to the record (its `status_id`, stamped
  `source_korner`). The card is the link: the post never carries generated
  copy ("Live now in the Booth: …") or the record's URL in its text
  (decisions.md, 2026-10-26).
- **Settings.** `/hub/<slug>/settings`, built from the widget kit (§4.1).
- **Header.** The Frame draws the badge, title, tagline and view switch from the
  manifest (`views:`, `header:`). See [Frame](#frame).
- **Theming.** `var(--accent)` and the semantic tokens. Nothing else.

---

### 6. Building a korner to spec — checklist

- [ ] **Manifest first.** Slug not in `config/korners/reserved_slugs.yaml`.
- [ ] **No new colours.** Accent is `var(--accent)`; no manifest colour, no raw
      hex.
- [ ] **Tokens only.** Colour, radius, elevation and motion are tokens. Add the
      korner's SCSS files to the governed list in `stylelint.config.js`.
- [ ] **Both themes.** Semantic aliases only, no theme branching.
- [ ] **Radius by role.**
- [ ] **Reuse the kit.** `<KornerShell>`, the settings widgets, `ListManager`,
      the primitives index. Check `/styleguide` first.
- [ ] **Let the Frame draw the chrome.** No own badge, `<h1>`, tagline or tab
      row.
- [ ] **Feed projection** declared if the korner's items reach feeds.
- [ ] **Doctor clean.** `bin/tootctl korners doctor`.
- [ ] **Regenerate tokens** if `tokens.yaml` changed.

---

### 7. Quick reference — files

| Concern             | File                                                                       |
| ------------------- | -------------------------------------------------------------------------- |
| Token source        | `app/javascript/mastodon/tokens/tokens.yaml`                               |
| Token generator     | `bin/generate-tokens` (`--check` in CI)                                    |
| Generated tokens    | `app/javascript/styles/mastodon/_tokens.scss` (don't edit)                 |
| Lint rules          | `stylelint.config.js` (governed file list + rules)                         |
| Personal Appearance | `utils/personal_appearance.ts`, `api/v1/settings/appearance_controller.rb` |
| Cover-glow mixin    | `styles/mastodon/_mixins.scss`                                             |
| Settings widgets    | `features/settings/setting_widgets.tsx`                                    |
| List manager        | `features/settings/list_manager.tsx`                                       |
| Hub switcher        | `features/ui/components/hub_switcher.tsx`, `_kronk_chrome.scss`            |
| Ж menu              | `features/ui/components/kronk_menu.tsx`                                    |
| Live styleguide     | `features/styleguide/index.tsx`, `_styleguide.scss`                        |
| Korner manifests    | `config/korners/*.yaml`                                                    |
| Korner registry     | `config/initializers/kronk_korner_registry.rb`                             |
| Korner doctor       | `bin/tootctl korners doctor`                                               |

---

## Frame

The **Frame** is the layout every Kronk page renders inside: a CSS grid that
owns the shape of the viewport, the same on every route. It mounts in
`features/ui/index.jsx`.

### The five slots + one overlay

```
Desktop (≥ 890px)
┌────────────────────────────────────────────────────────────────┐
│                          TopBand                               │
│              (wordmark + Membrane HubSwitcher)                 │
├─────────────────────────────────────────────────────┬──────────┤
│  [← Space]       Title / tagline         [views]    │          │
│                                                     │RightBand │
│              Stage (per-korner content)             │ (korner  │
│                                                     │  tiles)  │
└─────────────────────────────────────────────────────┴──────────┘

                    OVERLAY: Ж menu (fixed, draggable)
                    Background: Kosmos canvas

Phone (≤ 889px)
┌────────────────────────────────────────────────────────────────┐
│                     TopBand (wordmark)                         │
├────────────────────────────────────────────────────────────────┤
│  [← Space]  Title  [views]   (stacked)                         │
│                       Stage                                    │
├────────────────────────────────────────────────────────────────┤
│                       BottomBand                               │
│           (tab-bar: Me / Home / AWAWB / Hub / Nudges)          │
└────────────────────────────────────────────────────────────────┘
```

#### TopBand

- **Contents:** `<KronkWordmark>` and, for signed-in desktop users,
  `<HubSwitcher variant="top">`. Signed out, the switcher is hidden and the
  wordmark centres.
- **Background:** none of its own; see the L-shaped chrome.
- **Phone:** wordmark only. Below 630px the top rail is hidden entirely.
- **It is fixed, so it covers what scrolls under it.** Wherever it shows (630px
  and up) the Stage starts 4.25rem down and the page has
  `scroll-padding-top: 4.25rem`, so anything scrolled into view (an opened
  post, a section jumped to) stops below the band. Don't add your own top
  offset for it.

#### The L-shaped chrome

The top rail and right rail are one surface: a single fixed element,
`.kronk-frame__chrome` (`inset: 0`, `pointer-events: none`), paints the top fade,
the right fade and the curved corner between them. TopBand and RightBand are
transparent zones that only position their children. The korner rail starts
`4.75rem` down, below the corner.

#### SpaceNav

- **Contents:** `<SpaceHeaderRow>`, rendered as Stage's first child, so it
  scrolls with the page. The `KronkFrame.SpaceNav` grid cell is still emitted
  but is empty.
- **Layout:** a grid of `[left auto] [centre 1fr] [right auto]`:
  - **Left:** `<AutoSpaceBadge>` (`← <name>`, steps one level up), or
    `<AutoSettingsBadge>` on settings pages.
  - **Centre:** `<AutoSpaceHeader>`: the space's `<h1>` and tagline from the
    manifest.
  - **Right:** `<AutoSpaceViewPicker>`.
- **Switching views.** Views come from the manifest's `views:` list. The first
  is the bare `/hub/<slug>`; the rest are `/hub/<slug>/<key>`. There are three
  shapes:
  - **The rotator** (`header.rotator: true`, most korners). The title itself
    is the switch (`<ScopeTitle>`): chevrons either side, a tap on the left or
    right half steps back or forward, and a position strip under it marks the
    current face. The view picker then renders nothing. `/home` uses the same
    rotator for Mates / Orbit / Kronkverse, with `<FeedDrum>` turning the
    content.
  - **Swiping the rotator** (touch). A sideways swipe anywhere on the space
    (the Stage, or Home's column: the empty space below a short page counts)
    turns the drum under the finger. Let go past a third of the width, or
    flick, and it finishes the turn to the next face; less, and it springs
    back. It decides sideways or not after 10px, so a slanted thumb still
    counts. It never starts on something that takes sideways drags itself
    (anything that scrolls sideways, anything with `touch-action: none` like
    the Kalendar spiral, the map), on anything you type in, a form, a menu or
    a pop-up, or inside `data-no-swipe` (an open Nudges chat). There the
    title band is the swipe: it steps the rotator too. A swipe started
    mid-turn finishes that turn and takes over. It listens to touch events
    and cancels the first sideways move, because pointer events lose the
    drag inside a box that scrolls on its own. A swipe in from the screen's
    very edge is the phone's back gesture and never reaches the page.
  - **Pills** (default): a segmented row, one button per view, the active one
    `aria-pressed`.
  - **Menu** (`header.picker: menu`): a dropdown.
- **Phone:** the row collapses to one column.

#### SpaceHeader override

A route that needs its own title in the centre slot (Art, every settings page)
calls `useSpaceHeaderOverride(node)` (`components/space_header_override.tsx`)
instead of rendering a header in its body. The provider lives on `<Stage>`. When
the route unmounts, the slot falls back to the manifest title.

#### Stage

- **Contents:** everything the korner renders.
- **Owns:** its scrollbar (`overflow-y: auto`, `overflow-x: hidden`).
- **Shapes:** `.stage-fill`, `.stage-column` and `.stage-grid` are the three
  shared archetypes for a Stage child (`_kronk_stage.scss`; decisions.md,
  2026-08-13).
- Wide multi-column layouts are the korner's decision, not the Frame's.
- **Background:** `--surface-stage`. It is transparent in dark, so the starfield
  shows through. In light it is a pale panel tinted from `--accent`, because
  the Kosmos is dark in every theme and the light theme's dark text would
  vanish on it.

#### RightBand

`<KornerSidebar>`, the vertical rail of korner tiles, for signed-in users.
Hidden below 890px. The space you last opened moves to the top; Appearance
settings can turn that off (`web.reorder_spaces`), and the rail is then
alphabetical, so every space keeps its place.

#### BottomBand

Phone only. `<HubSwitcher variant="bottom">`, the tab-bar, fixed to the bottom
of the viewport.

#### OVERLAY (not a grid cell)

- **Contents:** `<KronkMenu>`, the Ж button and its moons (see Which moons
  where).
- **Position:** `fixed`, outside the grid. The member can drag it anywhere; the
  position is saved in `localStorage` and snaps to the nearest edge. Default
  park is bottom-left on desktop and bottom-right on phones, above the tab-bar.
- **Why outside the grid:** it belongs to the viewport, not a cell. Modals,
  toasts and the walkthrough also sit here.

#### Kosmos (background canvas)

- **Contents:** `<KronkKosmos>`, a faint night sky behind everything. Each star
  is a real Mates connection crossing the current depth of the community orb,
  turning once about every ten minutes. It should never visibly move. The
  Kommunity orb idles at the same rate and in the same direction
  (`ROTATION_RATE` in `features/kosmos/renderer.ts`), so the two read as one
  object.
- **Data:** the live orb from `GET /api/v1/kommunity/orb` (`use_mates_orb.ts`),
  the same data the Kommunity orb draws.
- **Position:** one canvas, `position: fixed; inset: 0; z-index: 0;
pointer-events: none`, with its own vignette so text always wins. This is the
  one deliberate exception to "chrome lives in the grid"; Standard L11 and the
  doctor allow it.
- **Brightness:** a single knob in `features/kosmos/brightness.ts`, default 0.
  `useKosmosPresence()` lifts it on `/me`, `/settings` and `/kronk`; the Inflow
  veil animates it.
- **Reduced motion:** freezes on the middle of the orb, fully lit.
- **Files:** `features/kosmos/`, `styles/mastodon/_kronk_kosmos.scss`, the
  `--kosmos-*` tokens.

### Responsive strategy

The Frame spans the viewport, so rules that switch on its width are plain
`@media` queries. **No element that holds fixed chrome may be a query
container** (`container-type`): older iPhone Safari gives a query container
layout containment, which makes it the containing block for `position: fixed`
descendants, so the tab bar, the top band and the rails scrolled with the page
(2026-11-20). The Frame used to be the `frame` container for exactly that
reason it broke. The Stage cell (`.kronk-frame__stage`) is the query container
for page content instead; it holds no fixed chrome.

- **≤ 889px** is the phone shape: BottomBand shows, RightBand hides, the header
  row stacks. Everything uses the same `@media (width <= 889px)`, so the grid
  tracks, the RightBand, the chrome's right fade and the Stage cell's column
  switch together.
- **≤ 629px** also hides the top rail.

Wider breakpoints are the korner's business.

### Reserved-slot contract

| Slot         | Class                   | Owned by                              |
| ------------ | ----------------------- | ------------------------------------- |
| Space badge  | `.space-badge`          | `<SpaceBadge>` via `<AutoSpaceBadge>` |
| View picker  | `.space-view-picker`    | `<SpaceViewPicker>`                   |
| Stage        | `.kronk-stage`          | `<Stage>`                             |
| Sidebar tile | `.korner-sidebar__tile` | `<KornerSidebar>`                     |
| Ж menu       | `.kronk-menu`           | `<KronkMenu>`                         |

The grid cells are `.kronk-frame__{top-band,space-nav,stage,right-band,bottom-band}`.
A korner never reimplements the badge or the view switch. In development,
`<Stage>` logs a "Frame parasite" warning when a korner draws its own, and the
doctor checks for it (Standard L11).

### Rules

1. **The Frame is the same on every page.** Wordmark, switcher, rail and Ж menu
   don't vary per space. A new persistent affordance is a Frame change, not a
   per-space add-on.
2. **Chrome should be a grid child, not a fixed overlay.** The inner chrome
   (wordmark, switcher, sidebar) lays out in its slot. The slot strips, the
   chrome surface and the BottomBand are still `position: fixed`, because many
   pages still render through Mastodon's classic `<Column>` and
   `.columns-area` (see [Open](#open)). Don't add a new fixed overlay.
3. **Stage owns its content, not its geometry.** The Frame gives Stage a
   rectangle; the korner fills it.
4. **No korner-level breadcrumb pill.** `<SpaceBadge>` is the way back. The old
   `KornerSubBar` and SubBand are gone.
5. **The title and tagline belong to the Frame.** `<AutoSpaceHeader>` renders
   the `<h1>` and tagline. A korner must not emit its own `<h1>` or repeat the
   tagline. Other lede copy is content and is fine.
6. **Pop-ups keep their gutter** (Tal: "a hard rule for pop up boxes").
   Nothing inside a pop-up, sheet or dialog touches its edge: content sits
   inside the pop-up's padding, and a full-width field counts its own padding
   inside its width. Pop-ups render outside the Stage, so the Stage's
   border-box rule doesn't reach them; `_kronk_stage.scss` gives every pop-up
   root's fields the same, and a new kind of pop-up is added to that list.
7. **Nothing floats under the rail.** Anything pinned to the window (the
   floating video player is the one there is) keeps to the Stage: clear of the
   right band on a wide screen, above the bottom tab bar where there is one,
   and over the Stage's content (`.picture-in-picture` in `_kronk_frame.scss`).

### Related files

- `features/ui/index.jsx`: where the Frame mounts.
- `components/kronk_frame.tsx`: the Frame.
- `components/stage.tsx`: `<Stage>`.
- `components/space_header_row.tsx` and the `auto_space_*` components.
- `styles/mastodon/_kronk_frame.scss` (grid), `_kronk_chrome.scss` (chrome),
  `_kronk_stage.scss` (Stage).

---

## Card standard

**Primitive:** `<StandardCard>`, `components/standard_card.tsx`, styled in
`_standard_card.scss`.

### What a card is for

> "What I want from this is basically a wrapper for content from all sorts of
> spaces to fit a mould so they can slip into other spaces… rather than
> building the infrastructure of each page to show specialty and different
> content, I want to be able to build them to take the standard card, then any
> content fits within the card and the navigation and layout can become
> familiar across spaces to a user." — Tal, 2026-09-12

A card is the **unit of content that travels**. An album belongs to Albutts but
can appear in a feed, on a profile shelf or in a grid. A space builds against
the card, not the content. A korner describes its content once and it can show
up anywhere.

### The contract: six slots

Every card is made of the same six slots: `CardBadge`, `CardMedia`,
`CardTitle`, `CardMeta`, `CardBody` and `CardActions`. A korner fills the ones
it has; the arrangement decides which are drawn and how large.

| Slot      | What it holds                          | Example (Albutts)           |
| --------- | -------------------------------------- | --------------------------- |
| `media`   | the visual: image, map glimpse, avatar | the album cover             |
| `badge`   | which korner this came from            | `ALBUM`                     |
| `title`   | one line, the name of the thing        | "27th Birthday"             |
| `meta`    | a short run of facts                   | "14 photos · 1 contributor" |
| `body`    | prose, clamped                         | the album description       |
| `actions` | what you can do without opening it     | contributor avatars, froth  |

1. **A slot is optional, never re-purposed.** No image means `media` stays
   empty; the title doesn't move into it.
2. **The arrangement decides size, the content never does.**

`meta` may appear twice where a card has two runs of facts around a divider
(Booth's feed card). The others appear at most once.

**Slot styles are defaults.** They are written through `:where()`, which adds
no specificity, so any korner rule beats them. Arrangement rules are not, since
what a grid tile draws is a decision.

**Prose** (`body`) is two lines, `0.875rem`, secondary colour, everywhere.

### The look: the Quiet card

Tal picked it on 2026-11-08 from five designs ("the purple is all wrong, and
i don't love the layout"). A card is a warm neutral (`--surface-card`), not
purple-grey, with no border. The picture sits inset in its own rounded well
(`--surface-card-inset`). A thing with no picture shows its space's glyph in
that well. The title is the display serif at regular weight, left-aligned
over a secondary-colour meta line. **Colour on a card is a signal only:**
the badge (the korner's glyph and name, small caps, `--signal`, the same
purple as the space tiles and the Konnect picker), a glyph, or progress. The feed card's badge is the same label across its top,
no longer a solid accent bar. Hover lifts the card and lightens it slightly
instead of drawing an accent border.

### Three arrangements

The same card three ways (`variant`):

- **`flow`** (feed): badge, media, title, meta, body, actions. Height follows
  the content. `<StatusKornerCard>` and every feed card, and Kommons proposal
  cards, use it.
- **`portrait`**: fixed 9:19.5, media dominant, sized so it can never exceed
  the viewport. For content that is uniform and seen one at a time. Today:
  `<ProfileCard>` in the Kommunity deck.
- **`grid`**: media and title, at most one meta line. Two across on a phone,
  four from 720px (`<SpaceGrid>` / `<SpaceCard>` in `space_grid.tsx`). Used by
  Albutts, Booth, Kalendar events and Wachuneed. `<SpaceGrid layout='row'>`
  is one line of the same tiles scrolling sideways, for a shelf among
  others down a page (the Booth's By artist / By kind). A row of one
  korner's things on a Krew or projekt (`<SpaceShelf>`, its Projekts and
  Kuestions) is headed by `<KornerRowTitle>` inside its one
  `.korner-section-heading`: the korner's glyph and name, with how many are
  here quiet beside it, the whole heading linking to the korner, so rows
  from different korners tell apart (2026-11-23; it replaced a purple card
  at the head of the row, which read as one of the row's things). `<SpaceGrid wide>`
  makes the tiles half as wide again with a landscape image (two columns in
  the grid), for things that hold other things; with it a `<SpaceCard>` can
  take `images` (up to three, one large and two stacked), an `avatar` in the
  image's corner, and `tone='accent'` for a Kronk purple fill: Wachuneed's
  shops among its listings. `tone='past'` greys a card out for something
  that is over (a finished projekt). `<SpaceGrid layout='masonry'>`
  is the same cards with each image in its own shape, stacked down columns
  (two on a phone, three from 720px), for a collection whose images are the
  work itself and a square crop would cut it: an Art portfolio (@mangobee,
  2026-10-23). A tile without an image keeps the square placeholder.

### Decisions, and why

**The home feed stays flow, not portrait.** Horizontal swipe on the feed
already steps the scope (Mates / Orbit / Kronkverse), and portrait would need
the same gesture for next-item. The feed is also a scanning surface, and its
content varies too much in length for one-per-screen.

**The badge is a pill everywhere except the feed.** On a single-korner board
the badge is a quiet label. In the home feed, consecutive cards come from
different korners and the badge tells them apart, so it is a full-width bar
across the top (an override in `_status_korner_card.scss`). If you want the bar
somewhere else, that surface is mixing korners and should say so.

**No separate wide-screen card.** Wider screens get more grid columns, not a
second card.

**The korner describes its content once.** `feed_projection.card` fills slots;
it does not draw a card. Adding a korner should never mean editing a space that
shows it.

**Type goes on the class, not in `:where()`.** The kit keeps its defaults in
`:where()` so any korner can override them, but the reset gives almost every
element `font: inherit`, which beats a zero-specificity rule. A font size,
weight or line height inside `:where()` is silently dropped. Until 2026-11-17
the slots took whatever size the card inherited, and titles came out smaller
than the meta under them. Say type with the slot's class, as
`_standard_card.scss` does; colour and layout can stay in `:where()`. This
applies to any kit component with the same pattern.

### What deliberately stays bespoke

- **The Kuestions deck card.** A deck: stacked, drag-to-skip, sized by the
  deck. A Kuestion that travels uses the feed card.
- **The Map pin card.** A dialog anchored to a pin, never in a collection.
- **The Explore suggestions card.** Upstream Mastodon, and an account rather
  than korner content; changing it would cost every upstream merge.

---

## Membrane navigation

The **Membrane** is the platform nav in the TopBand on desktop
(`HubSwitcher variant="top"`, styled as `.hub-switcher--top` in
`_kronk_chrome.scss`).

### Anatomy

```
   [Me]   [Home]   [AWAWB]   [Hub]   [Nudges•]
  ─────────────────────────────────────────────  ← the wire
```

- **Pillars:** five, in order: **Me** (`/me`), **Home** (`/home`), **AWAWB**
  (`/awawb`, an Aboriginal-flag glyph), **Hub** (`/hub`), **Nudges**
  (`/nudges`). AWAWB is a still page: the flag between "Always was." and "Always
  will be.", after Kronk's Acknowledgement of Country (in the body sans), which
  fades in, holds and fades out first each time it opens (about 8 seconds; a tap
  goes straight on; with reduced motion it changes over without fading). Kommons
  "Update the flag screen", @mangobee, 2026-10-30. It is a `role="tablist"`;
  each pillar is a `role="tab"` with `aria-selected`.
- **Icons, not words.** Each pillar shows the icon from its manifest
  (`profile`, `feed`, `hub`, `nudges`); Me shows your avatar. The text label is
  visually hidden but still announced.
- **Selection** is the active pillar itself: a tinted tile (`--kronk-purple-accent`
  mixed at 28%, inset ring). It's the same treatment as the active korner in the
  sidebar, so both navs speak one language. Resting pillars are `--text-muted`,
  hovered ones `--text-secondary`. Focus is a 3px `--kronk-purple-bright`
  outline.
- **Nudges** carries the unread count badge.
- **The wire** is a hairline in `--border-subtle` along the bottom.

### The wire carries arrivals

When the unread Nudges count goes up, a glint travels along the wire towards
Nudges (`.is-arriving`, about 0.9s). It fires only on a real increase, never on
a timer. With `prefers-reduced-motion`, the glint is off; the badge still
updates.

### What changed from the original design

The first design had a pool of light gliding along the wire under the active
pillar, flat text labels, and the same idiom on every in-korner sub-nav. As
built:

- The top bar marks selection with the tile, not a pool (Tal, 2026-08-13).
- The pool survives in one place: the position strip under the rotating title
  (`.scope-title__progress`), which uses the same wire and glow.
- In-korner navigation is the Frame's view switch (rotator, pills or menu, see
  [Frame](#frame) SpaceNav), not a Membrane row.

### Phones

The phone tab-bar (`HubSwitcher variant="bottom"`) has the same five pillars as
icon tabs. It has no wire and no arrival glint.

**Text fields are at least 16px on a touch screen.** iOS Safari zooms the page
into a field under 16px when it takes focus, and stays zoomed. One rule in
`styles/kronk/_form.scss` (No zoom on focus) holds every `input`, `textarea`
and `select` to 16px under `(pointer: coarse)`, so no field sets this itself.
A field drawn bigger on purpose (`.compose-title`) sets `--field-font-size` to
its size and keeps it. User zoom stays on: never set `maximum-scale` or
`user-scalable=no`. Spec: `spec/system/touch_input_zoom_spec.rb`.

**Nothing crosses its container's edge on a phone.** A card stays inside
its panel and a panel stays inside the screen. Only a row whose container
scrolls sideways may run past (Card standard), along with anything positioned
on purpose (badges, menus, toasts). Three things caused every crossing found
(2026-11-24):

- **A page centred with `margin: 0 auto` sizes to its content**, because the
  Stage is a flex column and auto margins switch off stretching. One long
  unbreakable line then held the whole page wider than the screen, and on
  desktop each settings page came out a different width. `.kronk-stage > *`
  now takes the full width up to the page's own `max-width`.
- **A text field won't shrink below about 20 characters** unless it has
  `min-width: 0`. In a row beside other things, give it that.
- **A row of label and control** has to wrap (`flex-wrap: wrap`) so a wide
  control drops below its label. `.settings-page__row` does.

`spec/system/phone_crossovers_spec.rb` opens every page in the route table and
every korner at 390px, and fails on any element sticking past its parent. A
new page is covered without being added. Pages that need an id (one post, one
event) aren't covered, so check those by eye.

---

## Platform primitives

The index to `git grep` before you write something new. Shared pieces are
spread by kind (`components/`, `hooks/`, `config/`), which keeps upstream
merges tractable but means there's no single folder to browse. **Index only**:
read the file for how it works.

**When you add a shared primitive, add a row. When a row is wrong, fix it in
the same PR.** Paths are under `app/javascript/mastodon/` unless they start
with `app/`, `config/` or `styles/`.

### Layout & Chrome

| Primitive                                                                               | What it does                                                                                                            | Where                                                                                   |
| --------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------- |
| `<KronkFrame>`                                                                          | The grid every route mounts inside. See [Frame](#frame).                                                                | `components/kronk_frame.tsx`, `styles/mastodon/_kronk_frame.scss`, `_kronk_chrome.scss` |
| `<Stage>`                                                                               | The rectangle every korner paints into. Owns scroll; hosts the header override.                                         | `components/stage.tsx`, `styles/mastodon/_kronk_stage.scss`                             |
| `.stage-fill` / `.stage-column` / `.stage-grid`                                         | The three shared shapes for a Stage child. The page scrolls vertically only; a row inside it may scroll sideways.       | `styles/mastodon/_kronk_stage.scss`. decisions.md, 2026-08-13 and 2026-10-29            |
| `<KornerShell>`                                                                         | The wrapper a korner's root renders: owns `<Stage>` and URL-to-view routing from a `views` map. Use it for new korners. | `components/korner_shell.tsx`; template in `docs/korners/template/`                     |
| `<SpaceHeaderRow>` + `<AutoSpaceBadge>` + `<AutoSpaceHeader>` + `<AutoSpaceViewPicker>` | The header row: back badge, title and tagline, view switch. Manifest-driven.                                            | `components/space_header_row.tsx`, `auto_space_*.tsx`, `space_badge.tsx`                |
| `useSpaceHeaderOverride`                                                                | Put a route's own title in the header slot.                                                                             | `components/space_header_override.tsx`                                                  |
| `<ScopeTitle>`                                                                          | The rotating title (chevrons, tap halves, position strip) for `header.rotator: true` and `/home`.                       | `components/scope_title.tsx`                                                            |
| `<FeedDrum>`                                                                            | The quarter-turn when the rotator changes face, and the swipe that turns it under the finger (home and most korners).   | `components/feed_drum.tsx`                                                              |
| `<SettingsSpaceHeader>`                                                                 | A settings page's title, pushed into the header slot.                                                                   | `features/settings/space_header.tsx`                                                    |
| `<StandardCard>` + slot components                                                      | The card shell: six slots, three arrangements. See [Card standard](#card-standard).                                     | `components/standard_card.tsx`                                                          |
| `<SpaceGrid>` + `<SpaceCard>`                                                           | The grid arrangement as a ready-made tile grid. `href` opens an outside address instead; `after` adds one small link.   | `components/space_grid.tsx`                                                             |
| `<KronkStarfield>`                                                                      | Ambient starfield backdrop for individual surfaces.                                                                     | `components/kronk_starfield.tsx`, `styles/mastodon/_stars.scss`                         |

### Compose + confirmation

| Primitive                                | What it does                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           | Where                                                                                                |
| ---------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------- |
| `<ComposeShell>`                         | The floating composer overlay every korner's composer renders inside: portal, dim backdrop, korner-icon header, Cancel + Submit footer. `draft={useDraft()}` adds the drafts line; `konnect={useKonnect()}` adds the Konnect row above it, and when the composer was opened for a record (`?konnect=`), an **Add existing** strip under the header. `footerStart` puts one action at the start of the footer, before Cancel: a destructive `<KornerPill>` such as a Kuestion's Delete.                                                                                                                                                                                                                                                                                                                                                                 | `components/compose_shell.tsx`, `styles/mastodon/_compose_shell.scss`. decisions.md, 2026-08-12      |
| Composer field kit                       | `<ComposeTitle>`, `<ComposeBody>`, `<ComposeField>` with `<ComposeInput>` / `<ComposeTextarea>` / `<ComposeSelect>`, `<ComposeCheck>`, `<ComposeRow>`, `<ComposeSection>`, `<ComposeHint>`: every composer's fields, one look (title in the serif, the rest in the body sans). Korner Standard L13.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    | `components/compose_fields.tsx`, `styles/mastodon/_compose_fields.scss`                              |
| `useKonnect()` + `<KonnectRow>`          | A composer's Konnections: `?konnect=<slug>:<id>` arrives as the first, the row's Konnect tile picks more, `commit(slug, id)` links them once the record is made. See Konnect, below.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   | `hooks/useKonnect.ts`, `components/konnect_row.tsx`. decisions.md, 2026-10-23                        |
| `<PhotoDropZone>`                        | A box you drop photos on or click to choose them, for a place with no picker of its own; filters to `accept` and marks the drop handled so the main post box doesn't also take it.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     | `components/media/photo_drop_zone.tsx`, `styles/mastodon/_media_capture.scss`                        |
| `<PhotoDropTarget>`                      | **Every file upload takes a drop.** Wrap a field whose file input already has its own look and a file dropped anywhere on it goes into the first input inside that takes it, as if picked. `<ComposeShell>` is one, so a drop anywhere on a composer lands; a drop on the dimmed page beside it goes nowhere. `__tests__/file_drop_guard.test.ts` fails a file input that takes no drop.                                                                                                                                                                                                                                                                                                                                                                                                                                                               | `components/media/photo_drop_target.tsx`                                                             |
| `usePhotoDrop()`                         | The drop itself, for an element that takes the file straight off it (a profile's cover and photo): `dropProps` to spread, `dragging` for `.photo-drop-over`. Its `data-photo-drop` keeps the page-wide drop-to-post overlay out of the way.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            | `hooks/usePhotoDrop.ts`, `styles/mastodon/_media_capture.scss`                                       |
| Upload path (`api.ts`)                   | Every `POST /api/v2/media` holds the screen awake (`utils/wake_lock`) and, for a video over 20 MB, first shrinks it on the device to ≤1280px at ~2.5 Mbit/s (`utils/compress_video`, mediabunny over WebCodecs, loaded on demand). Best effort: anything it can't do sends the original. A file of 10 MB or more then goes to the browser to finish where it can (`utils/background_upload`, Background Fetch, Chrome on Android): it keeps going when the member leaves the app, the phone shows its progress in a notification, and the service worker (`service_worker/background_upload.js`) leaves the server's answer for the page, which carries on as if axios had returned it. Elsewhere (iPhone, Firefox) it is a page request, sent again once the page is back if the connection dropped. Upload through `api()` and all of it comes free. | `api.ts`                                                                                             |
| `<KronkMenu>` (the Ж button)             | The one entry point for composing. Reads `compose:` from the current korner's manifest; no per-page FABs.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              | `features/ui/components/kronk_menu.tsx`                                                              |
| `<ArrangeList>`                          | A list put in order with Move up / Move down on each row; `onChange` gets the keys in their new order. A Krew's Page order.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            | `components/arrange_list.tsx`, `styles/mastodon/_settings_kit.scss`                                  |
| `<ConfirmDialog>` + `useConfirmDialog()` | The "are you sure?" modal, with a destructive variant. The hook returns `[dialog, confirm]`; `confirm(opts)` is a Promise.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             | `components/confirm_dialog.tsx`, `hooks/useConfirmDialog.tsx`, `styles/mastodon/_kronk_confirm.scss` |
| `<SpaceInfoDialog>`                      | The i moon's pop-up: a space's What it is / Why it's here / How it works, from the manifest's `about:`.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                | `components/space_info_dialog.tsx`, `styles/mastodon/_space_info.scss`                               |

#### Drafts

Every composer saves what is being written as it goes (decisions.md,
2026-10-19). One table, `drafts` (`app/models/draft.rb`), one API,
`/api/v1/drafts` (`Api::V1::DraftsController`):

- A draft belongs to a composer: **korner** (a manifest slug), **kind** (which
  composer in it: `post`, `event`, `album`…) and, optionally, **context**,
  what it hangs off (`reply:<status id>`, `krew:<id>`, `profile:<account id>`).
- **params** is the composer's fields as it chose to save them, with a
  **version** so it can read an older shape. Uploads go by id in
  `media_attachment_ids`; only your own resolve, and the nightly media cleanup
  keeps any upload a draft lists.
- Up to 50 per composer (and context). A draft stays until it is posted or
  discarded.

**In a composer:** `useDraft()` (`hooks/useDraft.ts`). The composer gives it
its korner, kind and context, a `snapshot` (`params`, plus finished uploads by
id), `hasContent`, `apply(draft | null)` to put a draft into its fields (null
blanks them), and `describe(draft)` for the chip's label. The hook:

- lists this composer's drafts on open and applies the newest if it was
  touched in the last half hour (`RESUME_WINDOW`); older, the composer opens
  clean and the draft waits in the line. `resume()` can decline it too, as
  the post composer does when opened holding a mention; `resumed` says one
  was applied;
- saves on the device straight away and to the server after a pause; opening
  again, a device copy newer than the server's wins and is sent up;
- saves on the way out, so closing never loses anything; a draft emptied by
  hand is deleted, so what was deleted doesn't come back;
- `switchTo` another draft or `startNew` (both keep the current one), `discard`,
  and `finish` after posting. `paused` while posting; `active: false` when the
  composer edits something already posted.

Pass its result to `<ComposeShell draft={…}>`, which draws `<DraftBar>`
(`components/draft_bar.tsx`) at the bottom of the body, above the submit.
**Drafts are quiet** (decisions.md, 2026-10-22): saving says nothing. A
composer closed less than half an hour ago opens on its draft, with the
line _Picked up where you left off · Start fresh · Discard_ (Start fresh
keeps the draft and blanks the box; Discard asks first), plus _Other drafts
(N)_ when there are more, which opens them as chips to switch to. Opened
later, it opens clean and the line is just _Drafts (N)_, to pick one up. No
drafts, no line. A composer never draws its own.

**Every composer** saves drafts this way (2026-10-19). Korner and kind:
`feed`/`post` (only a plain new post, never a reply or an edit; opened to
post to a Krew, context `krew:<id>`; the post composer isn't in the shell, so
it draws `<DraftBar>` itself, under the box),
`kalendar`/`event` (a Krew's: context `krew:<id>`), `albutts`/`album`,
`albutts`/`contribute` (context `album:<id>`), `wachuneed`/`item`,
`kronikles`/`chronicle`, `art`/`piece`, `cinema`/`film`, `karporn`/`kar`,
`kommons`/`proposal` and `korner_proposal` (context `node:` or `space:`),
`krew`/`krew`, `huddle`/`room` (opened from a Krew, context `krew:<id>`),
`map`/`trek` and `place` (context `konnect:<slug>-<id>` when opened from a
Konnect), `freethedream`/`asset`, `item` (context `need:`
or `project:`) and `project`, `booth`/`upload`, `kuestions`/`kuestion`.

What a draft can't keep yet: files a composer only uploads when you post. The
photos of a kar or an art piece, a film's video, a Booth set's audio and
cover, and a Kronikle's Konnected korners or an event's are kept as text only;
a trek keeps its route only while under 200,000 characters. Moments, the
Kommons tree composer and Wachuneed's New listing page keep nothing yet
(Moments uploads on Share; the tree composer and `new_listing.tsx` aren't in
the shell). Each needs its uploads moved to when the file is
picked, as albums do.

Nudges keep a per-device draft per conversation instead
(`hooks/useComposerDraft.ts`): a message box, not a composer of things.

#### Konnect

A record Konnects where the Konnect grid allows (decisions.md,
2026-11-08; docs/korners/adding_a_korner.md §2.6), and every composer that
makes a record offers it: `konnect` is a required prop of
`<ComposeShell>`, so a composer can't leave it out by forgetting. `useKonnect(korner)` (`hooks/useKonnect.ts`) holds what
the new record will be Konnected to: the record it was opened from
(`?konnect=<slug>:<id>`, which the Konnect picker's **New …** sends) and any
the person adds. Pass it to `<ComposeShell konnect={…}>`: the shell draws the
**Konnect row** at the foot of the body, above the drafts line, in the same
space tiles as a page's Konnected block (`.space-tiles`, one tile per record
with a × to drop it, then a dashed Konnect tile that opens the picker in its
pick-don't-save mode). Tiles reflow; nothing scrolls sideways. The picker
never offers what is Konnected already: the row's records in a composer,
everything Konnected either way on a record's page. After the
create succeeds the composer calls `konnect.commit(<its slug>, <new id>)`;
a link that fails never fails the create, and `commit` names it in an alert
itself ("Couldn't Konnect the Ember event"), so the composer needn't. Keep
`konnect.saved` in the draft (`konnections`) and `restore` it in `apply`.
`saved` never holds the record the composer was opened from: that comes
from the URL each time, so a draft picked up later without `?konnect=`
isn't Konnected to it or following its audience. Cancel from a composer
opened from a record goes back to it (`useKonnectReturn()` in the korner's
close handler: a step back, or the record's page on a cold load), not to
the space's directory. A composer that makes nothing
new to Konnect passes `konnect={null}`: editing a record (Konnect it from its
page), adding to one that exists (photos to an album, a hand-over), a record
that isn't its korner's linkable one (a trek, a FreeTheDream item), or a
korner that opts out (`no_attachments:`, Moments). Location and a Krew come
through Konnect too, not fields of their own (Korner Standard L13): where a
thing is, is a Konnection to a Map Place. In a composer's picker, Map opens
the map straight away (`components/konnect_map.tsx`): existing Places listed
above the search results, or a pin plus a name and an address you can type,
which makes the Place and picks it without leaving the composer (whatever
fails is said in the map's own panel); whatever
reads a location falls back to the Konnected Place (`Kronk::RecordPlace`,
decisions.md, 2026-10-23, "Location fields become Konnect → Map"). The
korner's manifest then says
`konnect: { make: true }` so the picker offers its composer
(docs/korners/adding_a_korner.md, Korner attachments §2.6 and §4.4).

**Same as** (decisions.md, 2026-10-25): a record Konnected to another can
take its audience and follow it. What the server gives a tile or composer:

- Each Konnection row (`GET /api/v1/attachments`) has `audience_follows`
  (`'target'`, `'source'` or `null`: the end that leads) and, on both
  previews, `audience: { tier, krews: [{ id, name, slug }], hidden_krews,
followable }`.
- A supported record's own JSON (album, film, kar, kronikle, art piece,
  listing detail) has `audience_follows: { slug, id, title, url } | null`,
  the leader (`hidden: true` and no id or title when the viewer can't see
  it). Its audience is its `visibility` plus `krews` (albums, events, and
  since 2026-10-25 films, kars, kronikles, art pieces and listing details;
  each composer sends its Krews as top-level `krew_ids`, as the album
  composer does).
- Before the record exists, `GET /api/v1/attachments/audience?korner=&id=&for=<own korner>`
  says whether "Same as <title>" can be offered (`followable`, else
  `reason`). Offer it, and default to it, when the Konnected record is
  Everyone or Krews; never for Mates or Orbit. Booth sets have no audience
  control.
- **Mismatch notes.** With both ends' audiences in hand, a tile on record
  A says when people who see the other end, B, can't open A. If A is
  `public`, they all can. Otherwise each of B's Krews that is not among A's
  can't ("Growers can't open your album"), and if B is `public`, not
  everyone who sees B can. Mates and Orbit can't be compared across owners,
  so they never make a note.

What the person sees (`hooks/useSameAs.ts`, `components/audience_marker.tsx`):

- **Who sees this.** In the album, film, kar, kronikle, art piece and
  listing composers, the reach control (`<ReachDropdown sameAs>`) opens on
  a "Same as <title>" row for each Konnect-row record the server says it
  can follow, naming that record's audience ("Growers", "Growers and
  Climbers", "Everyone"). It is on by default when the composer opened from
  the record (`?konnect=`), or when the first such record is added before
  reach was touched; the button then reads "Same as <title>". Choosing it
  copies the leader's tier and Krews into the composer's own (so the record
  is right the moment it's made, and the tiers and Krews below show the
  copy); choosing any tier or Krew turns it off. One leads at most. On
  create the record is sent with that reach, and its link with
  `metadata: { audience: 'same' }`. Not offered while editing, for a Krew
  album, or by composers without a reach control (Booth).
- **Every Konnected tile** (a composer's Konnect row and a page's Konnected
  block) says who sees its record, quietly under the title: "Everyone",
  "Mates", "Orbit", "Just me", "Invited" (an invite-only event), "Growers",
  "Growers + Climbers", "Growers + 2 Krews" for Krews you can't see. The
  one this record follows has an accent border and a "Same as" line.
- **On a record's page**, whoever looks after a record that can follow
  gets a link button beside a tile's ×: "Make audience the same as …" where
  it could follow that record, "Stop following …" where it does, each
  confirmed with what changes (`PATCH`, `audience_follows`).
- **Notes**, under the grid, for the same person on the same pages: one
  line per Konnected record whose people can't open this one, with "Make
  it Same as <title>" where following it would mend it. An event's page
  (events lead, never follow) and a Krew's show the markers only.

Every pop-up (the compose shell, bottom sheets, pickers, the confirm dialog)
sizes its boxes by their border box, from one rule at the top of
`_compose_shell.scss`, so a full-width field's padding stays inside the
pop-up. A new pop-up adds its root class to that rule.

### Audience / Reach

| Primitive                  | What it does                                                                                                                                                                            | Where                                                                          |
| -------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------ |
| `<ReachDropdown>`          | "Who sees this?" Values `self_only` / `mates` / `orbit` / `public`, plus krews and people (`people` + `onPeopleChange`). The one picker for every composer. Same vocabulary everywhere. | `components/reach_dropdown.tsx`. Spec: [`docs/spaces/feed.md`](spaces/feed.md) |
| `<ScopeMark>`              | The reach-ring glyph on feed cards and composers.                                                                                                                                       | `components/scope_mark.tsx`                                                    |
| `useAvailableKrews`        | Loads your Krews for the krew axis on composers.                                                                                                                                        | `hooks/useAvailableKrews.ts`                                                   |
| `<KornerVisibilityPicker>` | Korner-scoped audience control.                                                                                                                                                         | `components/korner_visibility_picker.tsx`                                      |

### Feed & status projection

| Primitive                                                                                               | What it does                                                                                                                                                                                                                                                                                                                 | Where                                                                           |
| ------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------- |
| `<StatusKornerCard>`                                                                                    | The shared feed card frame on `<StandardCard variant='flow'>`: container, badge bar, whole-card click-through, keyboard handling.                                                                                                                                                                                            | `components/status_korner_card.tsx`, `styles/mastodon/_status_korner_card.scss` |
| `Status{Albutts,Art,Booth,Cinema,Event,Karporn,Kommons,Kronikles,Kuestions,Library,Trek,Wachuneed}Card` | Per-korner card bodies. All twelve wrap `<StatusKornerCard>`.                                                                                                                                                                                                                                                                | `components/status_*_card.tsx`                                                  |
| `<KornerCards>`, `<StatusSpaceBar>`, `<StatusKrewBadge>`                                                | Sub-parts of status and feed chrome.                                                                                                                                                                                                                                                                                         | `components/korner_cards.tsx`, `status_space_bar.tsx`, `status_krew_badge.tsx`  |
| `<KronkLinkCard>`, `<KronkLinkCards>`                                                                   | A link to something on Kronk, as a compact `<StandardCard>`: korner badge, picture, title, date, a line. Looked up as the viewer (`GET /api/v1/link_previews`, `Kronk::LinkPreview`), so private things preview only for who can see them; otherwise the korner's own card. In posts, Nudges messages and FreeTheDream Talk. | `components/kronk_link_card.tsx`, `styles/mastodon/_kronk_link_card.scss`       |
| `<StatusEngagement>` + `<StatusReplies>`                                                                | The reactions bar under anything with a backing Status, and the feed's comment box with its replies. A detail page puts the replies under the bar (Kronikles reader) or turns `showThread` on.                                                                                                                               | `components/status_engagement.tsx`, `components/status_replies.jsx`             |
| `<LinkifiedText>`                                                                                       | **Every plain-text description, about or bio on a detail page.** Its http(s) URLs become links: Kronk links open in place, others in a new tab. Not for card summaries, where the whole card is the link.                                                                                                                    | `components/linkified_text.tsx`                                                 |

### Korner framework

| Primitive                                 | What it does                                                                                                                         | Where                                                                                                                      |
| ----------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------- |
| Korner registry                           | Loads every manifest at boot, warns on drift, powers `Kronk::Korner.for(slug)`.                                                      | `config/initializers/kronk_korner_registry.rb`. Reference: [`docs/korners/adding_a_korner.md`](korners/adding_a_korner.md) |
| Korner manifests                          | One file per korner: identity, resources, security, feed projection, settings, views, header, compose.                               | `config/korners/*.yaml`                                                                                                    |
| Reserved slugs                            | Slugs a korner can't claim.                                                                                                          | `config/korners/reserved_slugs.yaml`                                                                                       |
| `useKorner(slug)` + `useKornerIcon(slug)` | Read manifest data (name, icon, tagline, views) in React.                                                                            | `hooks/useKorner.ts`, `hooks/useKornerIcon.tsx`                                                                            |
| The Korner Standard                       | The conformance spec every korner meets. Read it before touching a manifest.                                                         | [`docs/korners/korner_standard.md`](korners/korner_standard.md)                                                            |
| `bin/tootctl korners doctor`              | Checks manifests against the Standard.                                                                                               | `lib/mastodon/cli/korners.rb`, `.github/workflows/korners-doctor.yml` (non-blocking, `continue-on-error: true`)            |
| `<KornerGlyph>`                           | Thin line-art glyph per korner for Hub tiles; the manifest's `icon.glyph_path` wins. Not the korner's icon: that is `useKornerIcon`. | `components/korner_glyph.tsx`                                                                                              |

### Design tokens & aesthetic system

| Primitive                      | What it does                                                                       | Where                                                                 |
| ------------------------------ | ---------------------------------------------------------------------------------- | --------------------------------------------------------------------- |
| `tokens.yaml` → `_tokens.scss` | The design-token source, generated into SCSS. Never hand-edit the SCSS.            | `app/javascript/mastodon/tokens/tokens.yaml`, `bin/generate-tokens`   |
| Stylelint rules                | Back-link ban (error); raw hex and pixel radius (warnings), on the governed files. | `stylelint.config.js`. See [Aesthetic system](#aesthetic-system) §2.1 |
| ESLint kit rule                | Fails a feature page that draws its own `<h1>` or page-title heading.              | `eslint.config.mjs` (`kitBurnDown` lists the exceptions)              |

### Krew primitive (the audience axis)

| Primitive                        | What it does                                          | Where                                                                                 |
| -------------------------------- | ----------------------------------------------------- | ------------------------------------------------------------------------------------- |
| `Krew` model + `KrewKorner` join | The user-facing group primitive, separate from reach. | `app/models/krew.rb`, `krew_korner.rb`. Spec: [`docs/spaces/krew.md`](spaces/krew.md) |
| `useAvailableKrews`              | Composer-side hook (see Audience above).              | `hooks/useAvailableKrews.ts`                                                          |

### Detail pages

**A page for one thing (a shop, an event, a project, an album) is built on
`<KornerDetail>`.** This is a rule, not a suggestion: the shell is what makes
a detail page read as a Kronk page (centred display title, facts line, pill
actions, the reading column). Pages built without it have each had to be
redone: FreeTheDream's (#2101, redone in #2114) and Wachuneed's shop page
(redone in #2117). `lint` fails a feature file that draws its own `<h1>` or a
`…-page__title` / `…-detail__title` heading; the pages that predate the rule
are listed as `kitBurnDown` in `eslint.config.mjs` and come off it as they
move.

| Primitive                      | What it does                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        | Where                                                                |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------- |
| `<KornerDetail>`               | The shell for a korner's detail page. Slots: `hero`, `banner`, `title` + `titleIcon`, `subtitle`, `partOf`, `description`, `faces`, `meta`, `konnected` (the Konnected squares, under the meta and faces), `actions`, `children`, and `attached` (the record: its Konnected squares in the `konnected` place, and its cards under the body). **Its header is a Krew page's** (Tal, 2026-12-22): the title in the display serif in the primary text colour with its type icon quiet, the sub-line, **Part of** (the Krews and projekts it's Konnected to, `<PartOf>`, from `attached`'s Konnections or passed in), the description, the faces (an event's people going, a projekt's), the facts line, then the squares, all centred. Pages put their description in `description`, not the body. On `.stage-column`. | `components/korner_detail.tsx`, `styles/mastodon/_kronk_detail.scss` |
| `<KornerMeta>`                 | The middle-dot facts line under a title. Falsy items drop out, so conditionals can be inline.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       | `components/korner_meta.tsx`, `styles/mastodon/_kronk_meta.scss`     |
| `<PeopleRow>`                  | Who's in a space at a glance: round pictures overlapping, then "+N" past the first five. Each opens that person. Used on a Komponent's page and for a Krew's faces, where the row sits inside the button that opens People (`linked={false}`, `total`). `named`: hover or tap a face for the name instead (tagged people under a photo).                                                                                                                                                                                                                                                                                                                                                                                                                                                                            | `components/people_row.tsx`, `styles/mastodon/_people_row.scss`      |
| `<Dashboard>`                  | A space's own page as a dashboard (Tal, 2026-12-15: one recognisable layout across Kronk): `top` (a row of small squares or icons), then `left` box, `centre` (a `<KronkWheel>` round the space's picture) and `right` box, then a wide `bottom` box. Each box is a `<DashboardBox>` of `<DashboardRow>`s that open the thing in its own space, with a quiet line when empty; the space picks what fills each slot. Below 56rem the wheel takes its own row with the side boxes under it; on a phone they show pictures only. Used by Me and the Krew page.                                                                                                                                                                                                                                                         | `components/dashboard.tsx`, `styles/kronk/_space_dashboard.scss`     |
| `<PersonRow>` / `<PersonList>` | Who's in a space, one row each: picture, name and handle, opening that person. The full list behind a `<PeopleRow>`: a Krew's People, a group chat's Members.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       | `components/person_row.tsx`, `styles/mastodon/_person_row.scss`      |
| `<BackToKorner>`               | An explicit back chip to a named parent (`.kronk-back-chip`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       | `components/back_to_korner.tsx`                                      |

### Actions

| Primitive           | What it does                                                                                                    | Where                                                                        |
| ------------------- | --------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| `<KornerActionBar>` | The row of pill actions under content. Wraps on narrow phones. `align`: `start` / `end` / `center` / `between`. | `components/korner_action_bar.tsx`, `styles/mastodon/_kronk_action_bar.scss` |
| `<KornerPill>`      | Rounded pill button: icon, label, `default` / `primary` / `destructive`, and an `active` state.                 | `components/korner_pill.tsx`                                                 |

### State indicators

| Primitive                            | What it does                                                                                                                                                                          | Where                                                                         |
| ------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| `<EmptyState>`                       | The "nothing here yet" pattern: muted title, optional body, optional CTA. No icon (the badge has it).                                                                                 | `components/empty_state.tsx`, `styles/mastodon/_kronk_states.scss`            |
| `<LoadingState>`                     | Mastodon's `<LoadingIndicator>` in Kronk layout, with an optional label, inline.                                                                                                      | `components/loading_state.tsx`, `styles/mastodon/_kronk_states.scss`          |
| `<SilentErrorBoundary>`              | Renders nothing in place of a child that throws, so one self-contained piece (a feed card) can't take down the app.                                                                   | `components/silent_error_boundary.tsx`                                        |
| `<MapNeedsWebGL>`, `supportsWebGL()` | What a map shows without WebGL, and the check every MapLibre map makes first (docs/spaces/map.md, Without WebGL).                                                                     | `components/map_needs_webgl.tsx`, `features/map_v2/basemap.ts`                |
| Alerts (toasts), `showAlertForError` | The toast stack. One error at a time: a new error replaces the one showing, an identical alert collapses into the one already up; 5xx with no body reads as words, not a status code. | `actions/alerts.ts`, `reducers/alerts.ts`, `components/alerts_controller.tsx` |

### Inter-korner communication

| Primitive                          | What it does                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         | Where                                                                                                         |
| ---------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| `emits:` / `listens:` in manifests | Declared signals between korners, loaded by the registry.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            | `config/initializers/kronk_korner_registry.rb`. Contract: `docs/korners/adding_a_korner.md`                   |
| Nudges pipeline                    | The notification path every korner sends alerts through.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             | `features/nudges_messenger/`, `app/models/notification.rb`. Spec: [`docs/spaces/nudges.md`](spaces/nudges.md) |
| `useAttachments(slug, id)`         | Read, create and remove cross-korner attachments (`spawn` / `link` / `reference`) for a record.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      | `hooks/useAttachments.ts`, `api/attachments.ts`                                                               |
| `<AttachmentSection>`              | The Konnected block on a detail page: Konnections both ways as space tiles, or as cards (`<KonnectedCard>`) for records with something to show (a Place's map, an album's photos, an event's date), a Konnect tile and × for whoever looks after the record; silent when empty. `leading` puts a page's own tiles in the same grid (the Krew page's Spaces). `squares` draws it under a page's title instead, in `<KornerDetail konnected>`: a row of small soft-cornered squares, each the Konnected space's icon, + to Konnect, and a pencil that shows × and Same as (Tal, 2026-11-26; on every detail page since 2026-12-15, `JumpSquare` for a page's own spaces and sections). `cardsOnly` is a second instance in the body that keeps just the card sections. | `components/attachment_section.tsx`, `components/konnected_card.tsx`, `styles/mastodon/_space_tiles.scss`     |
| Space tiles, section heading       | `.space-tiles` / `.space-tile` (icon over name, `--action` dashed, `--open`, `__remove` ×) and `.korner-section-heading`, the one heading for a detail page's sections (Spaces, Konnected, People, Going).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           | `styles/mastodon/_space_tiles.scss`                                                                           |
| `<AttachmentPicker>`               | Modal to attach: target korner (from the manifest's `attaches:`), search of `/api/v1/attachments/candidates`, one click. New … opens a `konnect.make` korner's composer with `?konnect=`; `onPick` returns the record instead (composers), where Map opens the map to pick a Place or make one.                                                                                                                                                                                                                                                                                                                                                                                                                                                                      | `components/attachment_picker.tsx`                                                                            |
| `konnect:` in manifests            | A korner's Konnections: `make` (the picker offers its composer) and `effects` (what a Konnection with a space does, matching `Kronk::AttachmentEffects`). Checked by `korners doctor`.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               | `config/korners/*.yaml`, `app/lib/kronk/korner_konnect.rb`                                                    |
| `<EventSearch>`                    | A form field that picks one Kalendar event: the same candidates search, upcoming first with a "Show past events" toggle, the pick as a chip (title and date) with Change. Krew requirements use it.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  | `components/event_search.tsx`                                                                                 |

### Calls

| Primitive           | What it does                                                                                                                                                                                                                                                                                                                        | Where                                                                                                  |
| ------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| `mastodon/jitsi.ts` | Kronk's Jitsi calls: the checked host and its script (loaded once), `getCallPass(kind, id)` for a pass, and `createCall({ parentNode, pass, displayName, … })`, one embed config with Jitsi's toolbar hidden, returning a `Call` that holds the call's state.                                                                       | `jitsi.ts`, `hooks/useCallState.ts`. docs/spaces/huddle.md, The Jitsi server                           |
| `<CallControls>`    | The control bar under every call: mic, camera, screen, hand, tile view, leave, Record for a moderator, and the "Recording" marker. `compact` for the Huddle's mini window, `listenOnly` for a Booth listener, `inputPicker` for Sound input (`<CallInputPanel>`: the input and its level). A live set's host also gets Music sound. | `components/call_controls.tsx`, `components/call_input_picker.tsx`, `styles/mastodon/_kronk_call.scss` |
| `<CallRecordings>`  | A call's recordings with Play, Download and Delete; silent when there are none. `useCallRecordings` and `<CallRecordingList>` for a page that shows them its own way.                                                                                                                                                               | `components/call_recordings.tsx`                                                                       |

### Where the spread bites

1. **Header pieces are split.** `<KronkFrame>` and the space-header pieces are
   in `components/`; the switcher and Ж menu are in `features/ui/components/`.
2. **Compose SCSS is split.** `_compose_shell.scss` holds the shell; each
   composer body's styles live in that korner's partial.
3. **Docs.** Cross-cutting design is here; korner rules are in
   `docs/korners/korner_standard.md`.

None of these is worth reorganising the tree over (upstream-merge cost), which
is why this index exists.

## Signup and the thresholds

How someone becomes a member. Rails-served under the `kronk_void` layout
(starfield, vignette, content) at `/auth/sign_up` and `/invite/:code`.
Existing members re-cross at `/auth/thresholds`. The first-run walkthrough
below picks up where this ends.

The thresholds are three vows, the membership statement. They are not a
terms-of-service click-through.

**The flow.** One form, two sections (`auth/registrations/new.html.haml`,
driven by `entrypoints/signup.ts`):

1. **Account.** Optional avatar, username, email, password. There's no
   password confirmation; agreement is implicit (hidden input). The username
   is checked live against `GET /auth/username_available`, which is
   throttled to 20 per minute per IP and is only a courtesy: the model
   decides on submit. **Continue** moves to the ceremony; it doesn't submit.
2. **The thresholds.** Three rings around Ж, crossed in order. Each has one
   vow, a checkbox and _Tell me more_. Crossing is one-way once begun.
   **Enter** on the arrival panel submits everything in one POST, with
   `user[thresholds][ownership|custodianship|trajectory]` set by the
   ceremony.

`Auth::RegistrationsController#create` refuses the whole signup (422, no
user created) unless all three vows are present. On success it records the
crossing in the same transaction as the account, turns on follower approval
for the new account, and lands the member on `/setup`. Email confirmation
is a reminder nudge, not a gate (`decisions.md`, 2026-08-16).

**Setup** (`features/setup`, `decisions.md` 2026-10-22). One page in the
SPA, a short section per choice, each saved as it is picked; whatever is left
alone waits for Settings: _How Kronk looks_ (the shade slider; the theme
choice is gone while Kronk is dark only, `decisions.md` 2026-11-26), _About you_ (the profile's bio field, `<ProfileBioField>`),
_Who sees your posts_ (the default reach, widest first), _Your spaces_ (every
live space on the Hub with its icon, name and its `about.what` line, and the
tune-in switch from Settings → Korners; it shows where the member already
stands, the few korners a new member starts tuned in to listed first, so
leaving it alone changes nothing), _A few people_ (up
to eight suggestions with a mate button) and _Notifications_ (the
`<PushPrompt>` from Settings → Notifications: turn on, or what this device
can't do). They write through `/api/v1/settings/appearance`,
`/api/v1/settings/posting` and `update_credentials`, the same as Settings
and the profile. One **Continue** at the foot loads `/home` in full, where
the walkthrough starts; the walkthrough never starts over `/setup`. Only a fresh signup is sent there.

**Existing members.** Anyone whose `thresholds_version` is nil or below the
current version is redirected to `/auth/thresholds` on any signed-in HTML
request (`ApplicationController#require_crossed_thresholds!`). That page is
the same ceremony, standalone. API and OAuth paths are not gated, so clients
keep working.

**The vows.** The copy lives only in `config/locales/en.yml` under
`kronk.thresholds` (`vow.<key>.vow` and `vow.<key>.more`). The version is
`Kronk::Thresholds::CURRENT_VERSION` (currently 3). **Bump it when a vow
line changes materially**, and everyone below it re-crosses on their next
visit. Edits to _Tell me more_ don't bump it.

**The record** is two columns on `users`: `thresholds_agreed_at` and
`thresholds_version`. That's all on purpose. There's no per-vow row, no
audit trail, no IP or user agent, and no record of whether anyone opened
_Tell me more_. The password meter and avatar preview never leave the
browser.

## First-run walkthrough

A short tour of the platform shape: Home, Me, Hub, Nudges and the Ж menu. It
fires for any signed-in member who hasn't dismissed it, so it picks up where
[signup](#signup-and-the-thresholds) ends.

### The steps

Seven bubbles, defined in `components/walkthrough/steps.tsx` (`INTRO_STEPS`).
Each names a `route` (the runner navigates there first), an `anchor` (or none,
for a centred bubble) and its copy.

| #   | id              | Route     | Anchor                    | Title                |
| --- | --------------- | --------- | ------------------------- | -------------------- |
| 1   | `intro/welcome` | `/home`   | none (centred, rose mark) | Welcome Home!        |
| 2   | `intro/home`    | `/home`   | `nav-home`                | Your feed, your home |
| 3   | `intro/profile` | `/me`     | `nav-me`                  | You and your Kronk   |
| 4   | `intro/hub`     | `/hub`    | `nav-hub`                 | Hub                  |
| 5   | `intro/nudges`  | `/nudges` | `nav-nudges`              | Nudges               |
| 6   | `intro/zh`      | `/home`   | `zh-menu`                 | Ж                    |
| 7   | `intro/done`    | `/home`   | none (centred)            | Kronk is all yours!  |

Anchors are `data-walkthrough-anchor` attributes: one per pillar on both
`HubSwitcher` variants (`nav-<key>`), and `zh-menu` on the Ж button. On step 6
the runner forces the Ж menu open (`openZhMenu`, read by `kronk_menu.tsx`
through `selectWalkthroughForceZhOpen`) and parks it mid-screen so the bubble
and the open ring don't overlap.

### The bubble

`<WalkthroughStep>` (`components/walkthrough/step.tsx`), styled in
`_walkthrough.scss`:

- Title, close (×), body, progress dots with `n / total`, **Back** and **Next**
  (**Finish** on the last step), and a **Don't show this again** checkbox on
  every step.
- `role="dialog"`, `aria-live="polite"`, with an `aria-label` naming the step.
  Focus moves to Next on each step. Keys: → next, ← back, Esc close.
- **Anchored steps** get a spotlight: a purple ring around the target and the
  rest of the screen dimmed. The anchor is scrolled into view and measured;
  on desktop the bubble goes on the side with the most room, with an arrow
  (`use_anchor_position.ts`). Below 768px the bubble docks to the bottom as a
  sheet with no arrow.
- **Centred steps** blur and lightly wash the whole page.
- The backdrop takes all pointer input, so the app can't be used behind an
  open bubble.
- Reduced motion turns off the fade and rise animations.
- If an anchor isn't on the page, the bubble shows centred with no spotlight.

The chrome labels are translated (`walkthrough.*` in the locale files). The
step titles and bodies are English strings in `steps.tsx`.

### When it fires, and how it stops

- **Auto-start.** `<WalkthroughRunner>` (`components/walkthrough/runner.tsx`)
  mounts in `features/ui/index.jsx` for signed-in users. Unless the account has
  dismissed the tour, it starts once per page load, half a second after first
  paint.
- **Close (×), or Finish without the box ticked**, ends this run only. The
  tour comes back on the next full page load.
- **Don't show this again**, then Close or Finish, dismisses it for the
  account: the runner sends `PUT /api/v1/settings/walkthrough` with
  `{ dismissed: true }`.
- **Restart.** The settings hub (`/settings`) has a **Restart the walkthrough
  tour** button. It clears the flag on the server and in the client and goes to
  `/home`, where the tour starts again.

### Where state lives

- **Server (authoritative, per account):** the user setting
  `web.walkthrough_dismissed` (`UserSettings`, default false). It reaches the
  client as `initial_state.walkthrough_dismissed`, and
  `Api::V1::Settings::WalkthroughController` reads and writes it
  (`GET` / `PUT /api/v1/settings/walkthrough`, `{ dismissed: bool }`). Dismissing
  on one device dismisses it everywhere.
- **Browser (per device):** the Redux slice `walkthrough`
  (`reducers/walkthrough.ts`) keeps the current step, the checkbox and the
  steps seen in `localStorage["kronk.walkthrough.seen.v1"]`, so a reload
  mid-tour resumes. When signed in, the server flag always wins over the stored
  one, so switching accounts in one browser doesn't leak a dismissal.

## Open

- **Raw hex isn't blocked.** `color-no-hex` and the radius rule are warnings,
  so they don't fail CI. The repo `CLAUDE.md` says stylelint fails the build,
  and also names `--motion-*` tokens, which don't exist (they're `--dur-*` and
  `--ease-*`). Decide whether to make the warnings errors or change the wording.
- **Chrome still uses fixed positioning.** Many pages still render through
  Mastodon's `<Column>` and `.columns-area`. Among them are home, profile,
  `/me`, status pages, Nudges threads and the org pages. Until they move to
  `<Stage>`, the slot strips stay `position: fixed`.
- **The cover-glow is used in one place.** The aesthetic calls it the korner
  header treatment, but only the profile uses it.
- **`<KornerShell>` adoption.** The Standard and `CLAUDE.md` say every korner
  uses it. Six do (Booth, Kollection, Kommunity, Moments, Rose, Wachuneed); the rest render
  `<Stage>` directly.
- **The badge differs by surface.** A bar in the feed, a pill elsewhere. The
  reasoning holds, but revisit when there are more grid surfaces.
- **No `<KornerTile>` / `<KornerListRow>`.** Hub tiles, Krew cards, Mate rows
  and Kalendar list rows are each their own rectangle. A shared tile was
  deferred because Hub's tile carries too much of its own chrome. Shipped
  korners that still write their own `-empty` / `-loading` / `-meta` /
  `-detail` blocks can move to the primitives one per PR.
- **`--destructive` and `--warning-red`** are two reds. Decide whether they
  merge.
- **Walkthrough:**
  - The step copy isn't translatable yet; it lives in `steps.tsx`.
  - There are no per-korner introductions. The original design had a
    just-in-time bubble on each korner's first visit and a delta tour by
    version; neither is built.
  - Auto-advance when the member does the thing the bubble describes: not
    built, and the leaning was never to.
  - The header comment in `WalkthroughController` still calls restart "a
    future PR"; it shipped.
- **Signup:** see the review questions on PR #1975 (API-created accounts never
  cross the thresholds; no `decisions.md` entries yet).

## History

Rewritten 2026-10-05 to describe what is built. Until 2026-10-04 this file was
six separate docs: the aesthetic system, the Frame, the card standard, the
Membrane nav spec, the platform primitives index and the walkthrough design.
Their earlier designs, migration status and build orders are in git:
`git show 231cca937:docs/design.md`.
