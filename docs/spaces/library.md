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
- **One reflection per person per book.** A second post on the same book
  edits your reflection rather than adding a new one. _(Assumed; see Open.)_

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
   with their authors. Picking one fills the author field and locks both
   fields; **Clear** undoes the pick.
2. **Author**: required.
3. **Your reflection**: textarea, optional.
4. **Add photos**: optional, multiple, `image/*`, the same as Karporn.
5. **I can lend my copy**: switch.
6. **Reach**: `<ReachDropdown>` in the header slot.

When the title and author match a book the person can't see, it is quietly
joined to that book. The server matches on the key, so this makes no
duplicate, and the person learns nothing they couldn't see before.

Submit: `POST /api/v1/library/reflections` with either `book_id` or
`title` + `author` (the server finds or makes the book), then
`POST /api/v1/media` → `POST /api/v1/library/reflections/:id/photos` for each
photo.

Editing a reflection (Ж → **Edit reflection** on the book page) changes its
text, photos and lend switch. **Delete reflection** sits at the foot of
that form. As in Karporn, its reach is locked after posting.

## Ask to borrow

Shown on a reflection with **I can lend my copy** on, to anyone who can see
that reflection, apart from its writer. It opens the direct chat with the
writer in Nudges (`/nudges/with/:accountId`), with "Hi, could I borrow your
copy of _<title>_ by <author>?" already in the box for the asker to edit
before sending. After that, Kronk tracks nothing: no loan state, no due date,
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

- **One reflection per person per book**: assumed above so a book page
  doesn't fill up with one person's posts. The alternative is to let someone
  post again on a re-read.
- **Typos make a second book.** The match key forgives case and punctuation,
  not spelling. With no shared description and no owner, nobody can
  correct a book's title. Options include letting moderators merge two books,
  or letting the person who made a book fix it while it has only their
  reflection.
- **Prefilled chat**: `/nudges/with/:accountId` opens the chat but can't put
  text in the box yet. That, and the non-Mate exception above, are changes
  to Nudges, each in its own PR.
- **Icon**: no free book icon in `material-icons/400-24px` (Kronikles has
  `menu_book`). The manifest keeps the template's `extension` until one is
  added.
- **A "Can borrow" face**: books with a lendable reflection you can see.
  Not asked for, so it isn't in the first build.

## Related

- [`../korners/adding_a_korner.md`](../korners/adding_a_korner.md): the recipe.
- [`karporn.md`](karporn.md): the photos and feed card shape.
- [`kronikles.md`](kronikles.md): Series, the "no audience of its own" rule the
  book follows.
- [`nudges.md`](nudges.md): where Ask to borrow's message goes.
