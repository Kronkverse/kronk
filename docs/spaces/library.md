# Library (`library`)

**Manifest:** `config/korners/library.yaml` · **Mount:** `/hub/library` · `enforced: false`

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
- Both new books and reflections **post to the feed**, at their reach. A
  **Me** reflection is quiet (Tal, 2026-12-13, adding twenty books at
  once): in no feed, but the book and reflection show to whoever can see
  the writer's profile, as a Me post does ([`feed.md`](feed.md), The reach
  ladder).
- There is no read / listened / format marker.
- **Ask to borrow** appears only on a reflection marked **I can lend my
  copy**.
- **Photos are optional**, and they are the book's: added with the book,
  they become its cover, not pictures of the reflection (Tal, 2026-12-13,
  see Photos).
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
  "read this".
- No photos of its own. See Photos.
- **I can lend my copy**: boolean, off by default. The writer can switch it
  on or off at any time (when the book is lent out, for example).
- **Visibility**: the usual reach ladder, `public / orbit / mates /
self_only`, plus Krews (`krew_ids`) and people by name on a gated tier
  (`audience_grant_ids` / `audience_exclude_ids`). They all go onto the
  reflection's **feed post**, which is its audience, as a Kalendar event's
  is: `LibraryReflection#visible_to?` asks `StatusPolicy` about that post.
  (The `record_krews` / `record_people` tables other korners use name a
  record by korner and id, which here would be the book, not the
  reflection.) Reach is fixed once posted. If the feed post is deleted on
  its own, only the writer sees the reflection.
- **One reflection per person per book**, edited rather than added to
  (Tal, 2026-12-11: "someone can add to their read as they read it again").
  Adding a book you already have a reflection on opens that reflection for
  editing. An edit doesn't post to the feed again: the reflection's one feed
  card shows the text as it is now.

The first person to post a book makes it. They don't own it: anyone else's
post on it is a reflection with the same standing as theirs.

### Photos

Tal (2026-12-13): "a reflection probably doesn't need an image, and when I
posted this book, I added a photo and a comment, the photo landed as both
the book cover image, as well as the reflection image, don't need both."

- **Photos are the book's.** Whoever adds a book can add photos with it; they
  become its cover (the first) and its other pictures, shown under the cover
  on the book's page and on the book card in the feed. A reflection shows
  none.
- **Only with a book being added.** Reflecting on a book already here, from
  its page or a match picked in the composer, and editing your reflection,
  offer no photos. The API doesn't refuse them, because a book someone keeps
  private is quietly joined (see Composer) and a refusal would tell you it
  exists; such photos are the book's like any other.
- **Who sees them.** A book has no audience of its own, so its photos are
  kept with the reflection they were added with
  (`library_reflection_photos`, zero or more, ordered by `position`) and are
  seen by whoever can see that reflection. Someone who sees the book only
  through another person's reflection sees a title card.
- **Before this** (#2742 to #2779) a reflection carried its own photos,
  shown under it. Nothing was deleted: those photos are now shown as the
  book's, so a book whose photos came from a later reflection keeps them as
  its cover. They can no longer be taken off from the edit form; the
  `DELETE /api/v1/library/photos/:id` route still removes one.

## Where you see it

- **`/hub/library` directory** (`features/library/index.tsx`, `<KornerShell>`
  - `<SpaceGrid>`): a grid of the books you can see. Each shows a
    cover (the newest photo you can see on it, or a plain title card if there is
    none), title, author, and the faces of who reflected, of those you can
    see (`<PeopleRow>`, three then "+N", a name on hover; Tal, 2026-12-13:
    in place of the "1 reflection" chip). Rotator faces
    are **All books / Mine / Mates'**.
- **`/hub/library/:name` book page** (`features/library/book_page.tsx`, on
  `<Stage>` + `<KornerDetail>`): the newest photo you can see as its cover,
  the title, "by" the author, and the faces of who reflected that you can
  see (`<PeopleRow named>`, hover or tap for the name). Then
  those reflections, newest first: the writer (`<PersonRow>`), the date,
  whether they can lend their copy, and the text. Above them, under the
  cover, the book's other photos you can see (see Photos). A lendable
  one carries **Ask to borrow** (not shown to its own writer). The Ж menu
  offers **Add your reflection** in place of Add a book, or **Edit your
  reflection** once you have one. A book you can't see is not found. The
  book is what is named in the address (`/hub/library/the-dispossessed`,
  `Kronk::NamedLink`; an old number still opens it, and two books with the
  same title by different writers count up, `kindred-2`). A reflection has
  no page of its own: it is read on its book's.
- **Home feed**: one card per reflection, the first one included (see Feed
  projection).

## Composer

Ж → **Add a book**, or `/hub/library/composer`. Opened from a book's page
(Ж → **Add your reflection**), it starts with that book picked.

`features/library/reflection_composer.tsx`, in `<ComposeShell>`:

1. **Title**: as you type, books you can see that match show underneath
   ("Already in the Library"), with their authors, close matches included,
   so a misspelling still finds the book (see Search). Picking one puts it
   in the composer's subtitle and hides the title and author fields; **Not
   this one** undoes the pick.
2. **Author**: required.
3. **Your reflection**: textarea, optional.
4. **Photos of the book**, only when adding one (not when a match is picked,
   on a book's page, or when editing): drop them on the box or click it to
   choose (`<PhotoDropZone>`); optional, several, `image/*`, uploaded one by
   one after the reflection is saved. They become the book's (see Photos).
5. **I can lend my copy**: a check box.
6. **Reach**: `<ReachDropdown>` in the header slot, with Krews and people.

If you already have a reflection on the book, posting opens the book's page
with your reflection's editor instead.

When the title and author match a book the person can't see, it is quietly
joined to that book. The server matches on the key, so this makes no
duplicate, and the person learns nothing they couldn't see before.

### Search

The matches come from **Kronk Search** (Meilisearch, `lib/kronk/search`),
which already forgives typos: _Dispossesed_ finds _The Dispossessed_. Books
are `Searchable` (`searchable_as :library_books`, title and author only). The
index holds every book; `Api::V1::Library::BooksController` then drops each
hit the viewer can't see (a book with no reflection they can see). When
Kronk Search has nothing (a development box runs the null adapter, or
Meilisearch is down) it falls back to a plain match on part of the title or
author, which doesn't forgive typos. The composer asks
`GET /api/v1/library/books?q=`, debounced while typing.

Exact matches on the key catch the rest (a book only someone else can see),
quietly, as above.

Submit: `POST /api/v1/library/reflections` with either `book_id` (a book
the writer can see) or `book: { title, author }` (the server finds or makes
the book), `reflection: { body, lendable }`, and the reach control's
`visibility`, `krew_ids`, `audience_grant_ids`, `audience_exclude_ids`. A
second reflection on the same book is refused (422, `already_reflected`,
with the first one's `reflection_id`) so the composer can open that one
instead. Then `POST /api/v1/media` →
`POST /api/v1/library/reflections/:id/photos` (`photo: { media_id }`, the
writer's own uploads only) for each photo.

Editing a reflection (Ж → **Edit reflection** on the book page) changes its
text and lend switch. **Delete reflection** sits at the foot of
that form. Its reach is locked after posting. Deleting it removes its feed
post too, and the book with it if it was the last reflection.

## Ask to borrow

Shown on a reflection with **I can lend my copy** on, to anyone who can see
that reflection, apart from its writer. It opens the chat with the writer
in Nudges with "Hi, could I borrow your copy of _<title>_?" already in the
box, as Wachuneed's "Message the poster" does (`writeComposerDraft`); the
asker can change it before sending. The first message carries the book's
link, which shows in the chat as the book's `<KronkLinkCard>`
(`Kronk::LinkPreview`), only to people who can see it. After that, Kronk
tracks nothing: no loan state, no due date, no "lent out" badge. The lender switches **I can lend my copy** off while it's
away, if they like.

**Non-Mates.** Normally only Mates can start a chat
([`nudges.md`](nudges.md), Concept). **I can lend my copy** is an invitation
the writer gives, so it is a third exception, beside a Wachuneed shop that
takes enquiries and a musician open to collab in the Booth: anyone who can
see a lendable reflection can write to its writer about it. The reach the
writer chose still limits who sees it, and so who can ask. Switching it off
withdraws the invitation for new chats.

In the API this is `library_reflection_id`, sent both when opening the
chat (`POST /api/v1/nudges/conversations`) and with the first message,
as Wachuneed's `listing_id` is (`LibraryReflection.borrow_ask_from`). The
web carries it from the book page to the chat in history state
(`libraryReflectionId`, beside `wachuneedListingId`). It
opens a chat about that reflection only, not general messaging. The first
message carries the book's link, so the lender sees which book.

## Feed projection

- `Library::PublishReflection` makes one Status per reflection when it is
  created, at the reflection's reach, stamped `source_korner='library'`.
- `StatusLibraryCard` (`components/status_library_card.tsx`, on
  `<StatusKornerCard>`) shows the book's cover as the viewer sees it (the
  reflection's own photo when it added the book, else the photo of a
  reflection on the book they can see), the title,
  "by" the author, and the start of the reflection text. Tapping it opens
  the book page.
- `StatusSerializer` gets `has_one :library_reflection` with a visibility
  gate, as Karporn's `kar` has.

## Data

- `library_books`: `title / author / match_key (unique) / timestamps`.
- `library_reflections`: `library_book_id / account_id / body / lendable
(bool, default false) / status_id / timestamps`, unique on
  `(library_book_id, account_id)`. No visibility column: the feed post holds
  it.
- `library_reflection_photos`: `library_reflection_id / media_attachment_id
/ position / timestamps`.

`db_namespace: library_`. Migration `db/migrate/20261211100000_create_library.rb`.

API (`config/routes/api.rb`, `namespace :library`):

| Route                                            | What                                                           |
| ------------------------------------------------ | -------------------------------------------------------------- |
| `GET /api/v1/library/books?scope=all/mine/mates` | The directory: books with a reflection you can see             |
| `GET /api/v1/library/books?q=`                   | The composer's matches                                         |
| `GET /api/v1/library/books/:id`                  | A book and the reflections you can see; 404 if there are none  |
| `POST /api/v1/library/reflections`               | Add a book, or your reflection on one                          |
| `PATCH/DELETE /api/v1/library/reflections/:id`   | Edit (text, lending) or delete your reflection                 |
| `POST /api/v1/library/reflections/:id/photos`    | Add a photo of the book, with the reflection it was added with |
| `DELETE /api/v1/library/photos/:id`              | Remove one                                                     |

Each list checks the newest 200 reflections (or search hits) one by one
for the viewer, as `Kronk::KornerRecords.findable` does. Each book carries
`reflectors`, the first six who reflected of those the viewer can see,
newest first (`id`, `acct`, `display_name`, `avatar`), drawn from the same
reflections with their accounts already loaded; `reflection_count` is how
many in all. Spec: `spec/requests/api/v1/library/library_spec.rb`.

## Notifications

None. Asking to borrow is a chat message, which notifies as one already.

## Connections

- A shared link to a book draws its card (`Kronk::LinkPreview`) for whoever
  can see it (`LibraryBook#visible_to?`), in a post or a chat.
- **No Konnections** for now (Tal, 2026-12-11: "books in the library don't
  need to be konnected at this point"): the manifest says `no_attachments`,
  and a book's page has no Konnected block. If that changes, anyone who has
  reflected on a book would look after it (`Kronk::KornerRecords`,
  `LibraryBook`).

## Nodes

- `library.index`: `/hub/library`, `lifecycle: soon`, SPA.

## Open

- **A typo that gets past the search still makes a second book**, if
  someone ignores the matches. Nobody can correct a book's title (it has no
  owner). If it happens in practice: let moderators merge two books, or let
  the person who made a book fix it while it has only their reflection.
- **Universal search**: books are indexed, but Kronk's search page doesn't
  show them yet (`Kronk::Search::PolicyFilter` has no `library_books`).
- **Going live**: the korner is still `enforced: false` with its node at
  `lifecycle: soon`. The Hub shows it as any other tile (it has no "coming
  soon" since 2026-12-13) and `/hub/library` works for every member. Before `enforced: true` it needs a
  `/hub/library/settings` page (Standard L8) and a look in both themes.
- **A "Can borrow" face**: books with a lendable reflection you can see.
  Not asked for, so it isn't in the first build.

## Related

- [`../korners/adding_a_korner.md`](../korners/adding_a_korner.md): the recipe.
- [`karporn.md`](karporn.md): the photos and feed card shape.
- [`kronikles.md`](kronikles.md): Series, the "no audience of its own" rule the
  book follows.
- [`nudges.md`](nudges.md): where Ask to borrow's message goes.
