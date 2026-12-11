# Library (`library`)

**Manifest:** `config/korners/library.yaml` · **Mount:** `/hub/library` · `enforced: false` (not built yet)

## Purpose

The Library is where people say what they have read or listened to, and what
they made of it. Every book has **one page**, and on it are the **reflections**
of everyone who has read it, each at the reach its writer chose. A person who
has a copy they can spare says so, and anyone who can see their reflection can
**ask to borrow** it.

Answers from Tal's question round (2026-12-11), which this doc follows:

- The name is **Library**, at `/hub/library`.
- Posting a book that is already there adds to that book's page, not a second
  copy of it. The composer shows **matches as you type**. There is no outside
  catalogue lookup (ISBN, Open Library), so no search leaves Kronk.
- **Borrowing is just asking.** Kronk doesn't track loans: a button opens a
  chat with the lender, and the two people sort it out themselves.
- A book has **no shared description**. Its page is its title, author and
  photos, followed by the reflections.
- Both new books and reflections **post to the feed**, at their reach.
- There is no read / listened / format marker.
- **Ask to borrow** appears only on a reflection marked **I can lend my
  copy**.
- **Photos are optional**, on every post.
- **Author is required.**

From the second round (2026-12-11):

- **One reflection per person per book**, and you can edit it: on a re-read
  you add to the reflection you already have.
- **The title search forgives typos.** Close matches show while you type.
- Ask to borrow uses the existing **link card in Nudges** (a shared record
  drawn as a card in a chat).
- The icon is Material **Import contacts** (`import_contacts`), an open book.

## What a record is

Two records. A **book** is shared and holds nothing personal. A
**reflection** is one person's post about one book, and every audience rule
applies to it.

### Book

- **Title**: required, up to 240 chars.
- **Author**: required, up to 240 chars.
- **Match key**: the title and author lowercased, with spaces and punctuation
  collapsed, and unique. This is how two people posting _The Dispossessed_ /
  _Ursula K. Le Guin_ land on the same page.
- **No owner and no audience of its own**, the same as a Kronikles Series
  ([`kronikles.md`](kronikles.md), Series). A viewer sees a book only when they can
  see at least one of its reflections. A book with no reflection they can see
  is a 404 for them, and it doesn't appear in the matches or the directory.
  Otherwise one person's private post would tell everyone else what they are
  reading.
- **Gone when its last reflection is deleted.**

### Reflection

- **Book**: required.
- **Text**: optional, plain text, up to 10,000 chars. Someone can just say
  "read this", with a photo.
- **Photos**: zero or more, ordered by `position` (Karporn's shape: a
  media attachment per row).
- **I can lend my copy**: boolean, off by default. The writer can switch it
  on or off at any time (when the book is lent out, for example).
- **Visibility**: the usual reach ladder, `public / orbit / mates /
self_only`, plus Krews (`krew_ids`, `Kronk::KrewAudience`) and people by
  name on a gated tier (`audience_grant_ids` / `audience_exclude_ids`,
  `Kronk::PeopleAudience`), as Karporn and Kronikles have.
- **One reflection per person per book**, edited rather than added to
  (Tal, 2026-12-11: "someone can add to their read as they read it again").
  Adding a book you already have a reflection on opens that reflection for
  editing. An edit doesn't post to the feed again: the reflection's one feed
  card shows the text as it is now.

The first person to post a book makes it. They don't own it: anyone else's
post on it is a reflection with the same standing as theirs.

## Where you see it

- **`/hub/library` directory**: a grid of the books you can see. Each shows a
  cover (the newest photo you can see on it, or a plain title card if there is
  none), title, author, and how many reflections you can see. Rotator faces
  are **All books / Mine / Mates'**.
- **`/hub/library/:id` book page**: title and author, then a strip of the
  photos you can see. Then the reflections you can see, newest first: the
  writer, the date, the text, their photos and their reach. A lendable one
  carries **Ask to borrow** (not shown to its own writer). Counts only ever
  count what you can see.
- **Home feed**: one card per reflection, the first one included (see Feed
  projection).

## Composer

Ж → **Add a book**, or `/hub/library/composer`. Opened from a book's page
(Ж → **Add your reflection**), it starts with that book picked.

1. **Title**: as you type, books you can see that match show underneath,
   with their authors, close matches included, so a misspelling still finds
   the book (see Search). Picking one fills the author field and locks both
   fields; **Clear** undoes the pick.
2. **Author**: required.
3. **Your reflection**: textarea, optional.
4. **Add photos**: optional, multiple, `image/*`, the same as Karporn.
5. **I can lend my copy**: switch.
6. **Reach**: `<ReachDropdown>` in the header slot.

When the title and author match a book the person can't see, it is quietly
joined to that book. The server matches on the key, so this makes no
duplicate, and the person learns nothing they couldn't see before.

### Search

The matches come from **Kronk Search** (Meilisearch, `lib/kronk/search`),
which already forgives typos: _Dispossesed_ finds _The Dispossessed_. Books
are `Searchable` (`searchable_as :library_books`, title and author). As with
every type there, the index holds every book and
`Kronk::Search::PolicyFilter` drops each hit the viewer can't see: here, a
book with no reflection they can see. So the same search finds books in
Kronk's universal search, under the same rule. The composer asks
`GET /api/v1/library/books?q=` and the request is debounced while typing.

Exact matches on the key catch the rest (a book only someone else can see),
quietly, as above.

Submit: `POST /api/v1/library/reflections` with either `book_id` or
`title` + `author` (the server finds or makes the book), then
`POST /api/v1/media` → `POST /api/v1/library/reflections/:id/photos` for each
photo.

Editing a reflection (Ж → **Edit reflection** on the book page) changes its
text, photos and lend switch. **Delete reflection** sits at the foot of
that form. As in Karporn, its reach is locked after posting.

## Ask to borrow

Shown on a reflection with **I can lend my copy** on, to anyone who can see
that reflection, apart from its writer. It opens the chat with the writer
in Nudges (`/nudges/with/:accountId`) with the book attached, the way the
Nudge button attaches a post ([`nudges.md`](nudges.md), 4. Composer): the
book's link sits above the text box as a card, and goes as the message's
last line. In the chat it shows as the book's `<KronkLinkCard>`, which
`Kronk::LinkPreview` draws for any korner record shown at
`/hub/<slug>/<id>`, only to people who can see it. The asker writes their
own words. After that, Kronk tracks nothing: no loan state, no due date,
no "lent out" badge. The lender switches **I can lend my copy** off while it's
away, if they like.

**Non-Mates.** Normally only Mates can start a chat
([`nudges.md`](nudges.md), Concept). **I can lend my copy** is an invitation
the writer gives, so it is a third exception, beside a Wachuneed shop that
takes enquiries and a musician open to collab in the Booth: anyone who can
see a lendable reflection can write to its writer about it. The reach the
writer chose still limits who sees it, and so who can ask. Switching it off
withdraws the invitation for new chats.

## Feed projection

- `Library::PublishReflection` makes one Status per reflection when it is
  created, at the reflection's reach, stamped `source_korner='library'`.
- The card shows the first photo if there is one, the title, the author, and
  the start of the reflection text. Tapping it opens the book page.
- `StatusSerializer` gets `has_one :library_reflection` with a visibility
  gate, as Karporn's `kar` has.

## Data

- `library_books`: `title / author / match_key (unique) / timestamps`.
- `library_reflections`: `library_book_id / account_id / body / lendable
(bool, default false) / visibility / status_id / timestamps`, unique on
  `(library_book_id, account_id)`.
- `library_reflection_photos`: `library_reflection_id / media_attachment_id
/ position / timestamps`.

`db_namespace: library_`.

## Notifications

None. Asking to borrow is a chat message, which notifies as one already.

## Connections

- Attaching is on by default: a book can be Konnected to anything that takes
  links (a Kalendar book club, a Krew).
- Konnect noun: **book**.

## Nodes

- `library.index`: `/hub/library`, `lifecycle: soon`, SPA.

## Open

- **A typo that gets past the search still makes a second book**, if
  someone ignores the matches. Nobody can correct a book's title (it has no
  owner). If it happens in practice: let moderators merge two books, or let
  the person who made a book fix it while it has only their reflection.
- **The non-Mate exception** above is a change to Nudges
  (`POST /api/v1/nudges/conversations`), in its own PR.
- **Who can see a book, for previews and Konnect**: `Kronk::KornerRecords`
  needs the book's rule (at least one reflection the viewer can see), or a
  shared book link draws only the korner's card.
- **A "Can borrow" face**: books with a lendable reflection you can see.
  Not asked for, so it isn't in the first build.

## Related

- [`../korners/adding_a_korner.md`](../korners/adding_a_korner.md): the recipe.
- [`karporn.md`](karporn.md): the photos and feed card shape.
- [`kronikles.md`](kronikles.md): Series, the "no audience of its own" rule the
  book follows.
- [`nudges.md`](nudges.md): where Ask to borrow's message goes.
