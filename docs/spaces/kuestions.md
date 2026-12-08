# Kuestions (`kuestions`)

**Manifest:** `config/korners/kuestions.yaml` · **Mount:** `/hub/kuestions` · `enforced: true`

## Purpose

Kuestions is where the community **asks each other questions and answers
prompts**. It came from people asking for "prompts to respond to". It has
two loosely coupled modes:

- **Ask mode.** You post a Kuestion for the community. Others answer it
  in a swipe deck. **You can't see the answers until you answer.**
- **Prompt mode.** Kronk sets one prompt a day, the same for everyone. It
  shows on the **Today** view.

## Ask mode

### The deck

`/hub/kuestions` shows one Kuestion at a time. You answer or skip.
`Question.deck_for(account)` returns active Kuestions you haven't answered
or skipped, **newest first**. No personalisation, no Kategory filter. Your
own asks stay in your deck until you answer or skip them, so you can weigh
in on your own question.

When you're caught up, the deck shows a short "All caught up" and your
Answered list underneath (the same rows as the Answered view), so it is
never an empty box.

Views (manifest `views:`, cycled by the header rotator): **Deck**,
**Today** (the daily prompt), **Answered** and **Profile** (see Profile
Kuestions below). The composer opens as the
shared compose-shell overlay at `/hub/kuestions/composer` (`/ask` is a
legacy alias). Settings live at `/hub/kuestions/settings`.

**Answered** lists what you answered and what you asked
(`GET /api/v2/kuestions?filter=involved`), newest first, each row showing
your own answer (`my_answer`). Your asks read "You asked"; one you haven't
answered gets **Answer your own**. A new ask lands here. Tapping a row opens
the reveal sheet. A row carries a count in its top-right corner of the
answers that came in since you last opened it (`new_answers_count`): only
answers from others that you may see, counted from when you last opened
it, or from your answer or your ask if you never have. Opening a row
calls `POST /api/v2/kuestions/:id/seen`, which keeps one
`question_seen_markers` row per person and Kuestion. Yours, a separate view of your asks, merged into Answered
on 2026-10-12 to make room for a Profile view; `/hub/kuestions/yours` still
opens Answered.

### Answer formats

A community Kuestion uses one of `Question::COMMUNITY_FORMATS`: `text`,
`mc` (2–4 options) and `yn` (options filled in as Yes/No).
`Question::ANSWER_FORMATS` adds the profile-only formats `longtext`, `list`,
`link` and `date` (see Profile Kuestions below).

### The answer gate

`Kuestions::VisibilityGate` (`app/services/kuestions/visibility_gate.rb`):

- A **locked** Kuestion shows a viewer only their own answer until they
  answer. Then they see every answer. Kuestions are created locked.
- An unlocked Kuestion's answers are open to anyone.
- **The asker is exempt.** They see every answer without answering
  (their question, their answers). If they do answer, it counts like any
  other.
- The gate is the only access control on the answer list. An answer's own
  `visibility_scope` governs how it shows elsewhere, not who sees it
  inside the Kuestion.

The settings page offers `unlock_confirmation` ("Confirm before
answering"), but nothing reads it yet (see Open).

### After the gate

Both sheets (answering, and the reveal) share `features/questions/sheet_frame.tsx`.
It renders into `<body>`, because a fixed box inside the Frame's turning drum
is positioned against the drum and not the screen; the sheet scrolls on its
own without moving the page behind, and dragging it down from its top closes
it. The page has no star field of its own: the Kosmos behind every page shows
through (2026-10-12).

The reveal sheet adapts to the format:

- **Multiple choice / yes-no** — a bar per option with the avatars of who
  picked it.
- **Free text** — the answers as a list.

### Edits

The rule: answers may be edited, editing never re-locks anything, and
every prior version stays visible to anyone who can see the answer. You
can change your mind, but the trail is public. The model side is built:
`Answer` pushes the old body or choice onto `answers.edit_history` before
a change, and the reveal sheet shows that history. There is no edit
endpoint yet (see Open).

### Kuestions in a Krew

A Kuestion asked in a Krew or a projekt is its own, not the community's
(Tal's proposal "Kuestions", decisions.md 2026-11-08). It keeps its home in
`questions.krew_id` or `questions.freethedream_project_id`.

- **Who sees it:** a Krew's members, or whoever can see the projekt
  (`Question#visible_to?`, `Question.reachable_by`). For anyone else it
  doesn't exist: show, answer, skip and seen 404, and no list or Konnect
  search returns it. **It has no answer gate** (Tal, 2026-11-09: "all
  people in the krew should be able to see answers, whether they've
  answered it themselves or not"): whoever can see it sees every answer
  (`Kuestions::VisibilityGate`, `Question#homed?`), locked or not.
- **In the feed, for its people only** (Tal, 2026-11-15: "everyone who's in
  it will see it pop up in their timeline and be able to answer it"): asking
  makes a feed post like an everyone's Kuestion, but it reaches only the
  Krew's members (`self_only` plus the Krew), or only the people who have
  joined the projekt when it is asked (`self_only` plus each of them added
  by name; a Krew's members are in its projekts), not everyone who can see
  the projekt (`Kuestions::PublishQuestion`).
  The card says where it was asked ("In <name>") and opens the answer sheet.
- **Kuestions is a space a Krew turns on** (decisions.md, 2026-11-08, "Kuestions
  is a Krew space"): a `kuestions` row in `krew_korners`. On the Krew page,
  Konnect → Kuestions turns it on (manifest `konnect.space: true`; the
  picker calls the page's `onTurnOnSpace` instead of listing Kuestions to
  link); Krew settings, Spaces, adds and removes it. Off, the Krew page has
  no Kuestions section or tile; the Kuestions themselves are kept. A
  projekt's section follows its Krew (`krew.kuestions` in the projekt's
  API).
- **Where it shows:** with the space on, on its Krew's or projekt's page
  (`features/questions/home_kuestions.tsx`), a row of cards with Ask first,
  on the left (Kommons "Ask Question", 2026-11-22; Ask alone when there
  are none yet), from `GET /api/v2/kuestions?krew_id=`
  or `?project_id=`. Not in the Deck. It is on
  your Answered list once you've answered or asked it, while you can see it.
- **Opening one** (Tal, 2026-11-09): a card opens the standard pop-up over
  the page (`home_kuestion_dialog.tsx`, the compose shell), not the
  Kuestions korner's sheet from the bottom. It shows the question, a box to
  answer it while you haven't (words, or the choices to tap), the asker
  included, and everyone's answers. Nothing to Konnect. The button at its
  foot is **Answer** while you are writing one, then **Next kuestion**,
  which steps through the row's Kuestions in turn (**Done** when there is
  only one). The asker gets **Delete** (Delete Kuestion), a red pill at the
  start of that bottom bar, beside Cancel (Tal, 2026-11-23; ComposeShell's
  `footerStart`).
- **One after the next** (Kommons "Kuestions", 2026-11-22: "If a kuestion
  is opened, someone should be able to hit the 'next' button (left or
  right arrow probably)"): with more than one in the row, ‹ and › either
  side of "2 of 5" at the top of the pop-up step back and on at any time,
  answered or not, round from the last to the first. So do the ← and →
  keys (not while typing an answer) and a swipe sideways on a phone. In
  the Kuestions korner, **Next kuestion** on a Kuestion opened from
  Answered opens the next one in that list (its answers, or the answer
  sheet if you haven't answered it); tapping outside closes it.
- **Asking:** Ask opens a small composer of its own over the page
  (`home_kuestion_composer.tsx`): the question, how it's answered (words,
  choices, yes or no) and a line saying who sees it. No deck or profile
  choice, no drafts, no Konnect row. It sends `krew_id` or `project_id` with
  the create. A Krew's members ask in it while it is active; a projekt's
  members ask in it. The Kuestions composer still asks in a home when opened
  with `?konnect=krew:<id>` or `freethedream:<id>`, but nothing opens it
  that way any more.
- **Kuestions Konnected before 2026-11-08** one at a time to a Krew are
  ordinary public Kuestions with a link, and stay tiles under Spaces.
- **It goes with its home:** deleting the Krew or projekt deletes it.

### Lifetime

Kuestions never close. There is no result moment, timer or age-out; the
answer count is a running total.

**Deleting one** (Tal, 2026-11-08): whoever asked a community Kuestion can
delete it. Opening your own (from Answered, or a Krew's or projekt's row)
shows **Delete Kuestion** (under the answers in the Kuestions korner; a
red pill in the bottom bar of a Krew's or projekt's pop-up); it asks first, then the
Kuestion goes with its answers, its Konnections and its post in the feed
(`DELETE /api/v2/kuestions/:id`, `Question#deletable_by?`). Nobody else can
delete it, and a profile Kuestion can't be deleted this way, since its
answers sit on other people's profiles.

### Feed projection

One card per **ask**, not per answer, so deck activity doesn't flood the
feed. Posting a Kuestion runs `Kuestions::PublishQuestion`, which writes a
companion Status with `source_korner='kuestions'`. It renders as
`StatusKuestionsCard`
(`app/javascript/mastodon/components/status_kuestions_card.tsx`): title,
prompt, answer count, recent-answerer avatars and a link that says what it
does, **Answer** or, once you have, **See answers** (Tal, 2026-11-12: an
answer had landed in the post's replies).

**A Kuestion is answered, not commented on** (Tal's proposal "Kuestions",
2026-11-18: people were commenting answers rather than answering). Its post
has no comment section, and in the action bar **Answer** (the Kuestions
icon, with the answer count) takes Reply's place: it opens the Kuestion, to
answer it or, once you have, to see the answers. The `r` shortcut does
nothing on it. The server refuses a reply to the post, or to anything in
its thread (`PostStatusService#validate_reply_target!`), so no client can
add one. A post counts as a Kuestion's by its card (`isKuestionPost`,
`source_korner: kuestions`), Krew and projekt Kuestions included.

Comments left before then were moved into answers
(`MoveKuestionCommentsToAnswers`, a migration): each person's first comment
straight on the post became their answer, with its words (the @mentions in
front taken off) and its time, and its reach as the answer's own. Left
alone: replies to comments, the asker's own comments, a person who had
already answered, Kuestions answered by a choice or yes or no, and comments
with no words. The comment posts themselves were kept, unshown on the
Kuestion; no nudges were sent for the moved answers.

### A Kuestion's own address

`/hub/kuestions/<id>` (the feed card's link, and the 1.x `/questions/<id>`)
opens that Kuestion over Answered (`?k=<id>`). Someone who hasn't answered
and didn't ask it gets the answer sheet first; the asker, and anyone who
has answered, gets the reveal. Both sheets carry **Share** on the "asked
by" line (`kuestion_share.tsx`), the Kronk share sheet with that address.

### Nudges

Each answer publishes `kuestions.question.answered`
(`app/models/answer.rb`). Nudges listens for it
(`config/korners/nudges.yaml`) and routes it into the asker's Mate chat
with the answerer. Like every nudge, it only lands if the two are Mates.
A froth on the Kuestion's Status publishes `kuestions.question.frothed`
(`app/models/favourite.rb`), which Nudges routes the same way.

### Kategories

Kuestions don't take part in the Kategory taxonomy.

## Profile Kuestions

Kuestions people answer and pin to their profile, to say who they are.
They replace profile Fields (Tal, 2026-10-12); how the profile shows them,
and the move of existing Fields, is in `docs/spaces/profile.md` ("About
you").

The **Profile** view (`/hub/kuestions/profile`) is a grid of every profile
Kuestion under its group heading, Kronk's first and members' last under
"From members". A tile shows your answer, or the question if you haven't
answered; pinned tiles are outlined, unpinned ones say so. Tapping one opens
a sheet to answer, edit, change reach, take it off your profile or remove
the answer. The input follows the format (a date picker, a link field, a
paragraph box). In the composer, **Where does it go?** picks the deck or
**For profiles**; a profile Kuestion takes the profile formats and lands in
this view.

- **Kind.** `questions.kind` is `community` (everything above) or
  `profile`. Profile Kuestions are unlocked, stay out of the Deck and the
  Answered and asked lists, make no feed post (`PublishQuestion` skips them)
  and send no answer nudge. Anyone can ask one (`POST /api/v2/kuestions`
  with `kind: profile`).
- **Kronk-written ones.** `config/kuestions_profile_seeds.yml` started
  with 28, one per old profile Field and keyed the same (`seed_key`). Since
  2026-10-15 only three are offered: "When's your birthday?", "What's your
  art?" and "What are three things you think about most?", shown as asked
  by @tal (`author:`). Tal: the full set was overwhelming, and profile
  Kuestions are for the community to ask. The rest are `retired: true`:
  still in the file so answers already given keep their label, group and
  layout, and offered only to someone who answered them, to edit or remove
  (`KuestionsController#without_unanswered_retired`).
  `Kuestions::ProfileSeeds.sync!` loads them (migrations run it; safe to
  re-run). A profile Kuestion its asker (@tal) already wrote in the same
  words is adopted rather than doubled; a member's own Kuestion is never
  taken over, so it keeps its asker and format.
- **Formats.** On top of `text`, `mc` and `yn`, profile Kuestions take
  `longtext`, `list`, `link` and `date`. A date answer is `YYYY-MM-DD`; a
  link has no spaces; a list is comma-separated text.
- **Answering pins.** Answering a profile Kuestion pins it to your profile
  (`answers.pinned_at`, order in `pin_position`, tile size in
  `settings.size`). Reach defaults to Kronkverse, like the rest of a
  profile. Profile answers keep no edit trail. Answering returns the
  Kuestion with your `my_answer`.
- **Who sees a pinned answer.** Its author always; anyone else needs the
  profile itself to be visible to them, then the answer's own reach on the
  same ladder as profile cards (`Answer#visible_on_profile_to?`,
  `ProfileVisibility.reach_allows?`). The reveal sheet for a profile
  Kuestion lists answers by the same rule.

API:

- `GET /api/v2/kuestions?filter=profile`: every profile Kuestion, Kronk's
  in file order then members' newest first, with your `my_answer` (body,
  pinned, reach, size).
- `PATCH /api/v2/kuestions/:id/answer`: edit your answer (`body` or
  `choice_index`), its `visibility_scope`, and for profile Kuestions
  `pinned` and `size`. `DELETE` removes a profile answer; a community answer
  stays, because answering is what unlocked the others.
- `GET /api/v2/kuestions/pinned?account_id=`: what you may see of that
  person's pins, in their order. `PATCH /api/v2/kuestions/pinned` with
  `question_ids[]` reorders your own.

## Prompt source

The daily prompt comes from `config/kuestions_daily_prompts.yml`, a
Kronk-authored seed pack (10 prompts today), separate from community asks.
`Kuestions::DailyPrompt` (`app/lib/kuestions/daily_prompt.rb`) picks one
per calendar day by hashing the date, so everyone sees the same prompt and
no per-user state is stored. Answering makes a normal Status: no Kuestion
object, no answer count, no aggregate.

The prompt shows on the **Today** view (`today_panel.tsx`) and in the
post box's top bar, between who's posting and the reach picker, as just
the Kuestions icon (`compose_daily_prompt.tsx`), so a long prompt is never
cut off. Tapping it opens the prompt in a popup, with **Answer** and
**Close**. Answer makes the prompt the post box's heading, where "What is
on your mind?" was, with the caret under it; the x beside it makes it an
ordinary post again. The post goes out with the prompt as its first line
and `post_type: daily_kuestion`, and shows in the feed like any post, with
"answered the daily Kuestion" by the name and the prompt line in bold (Tal,
2026-12-08). The icon shows only on a fresh post (not a comment or an
edit), only while you're tuned in to Kuestions, and only with **Daily
prompt in my post box** on (Tal, 2026-10-22).

## Code

- **Models** — `Question`, `Answer`, `QuestionSkip`. A `Question` links to
  its feed Status via `status_id`.
- **API** — `/api/v2/kuestions` (`index`, `show`, `create`, `destroy`), nested
  `answers` (`create`), `skip` (`create`, `destroy`), and
  `kuestions/prompt/today` (`config/routes/api.rb`).
- **Frontend** — `app/javascript/mastodon/features/questions/`.
- **Redirects** — `/questions` and `/questions/*` 301 to `/hub/kuestions`.

## Open

- **The answer nudge's link.** It goes to `/hub/kuestions/q/<id>`, which
  ends in the id and so opens the Kuestion like `/hub/kuestions/<id>`.
- **Prompt pack.** How the seed pool grows past 10, and who curates it
  (YAML in the repo, admin UI, community submissions), is undecided.
- **Deleted accounts.** Answers cascade-delete with the account. Whether
  they should instead stay, attributed to a deleted user, to keep the
  aggregate intact, is undecided.
- **Editing answers.** `PATCH /api/v2/kuestions/:id/answer` exists, but
  nothing in the Deck or Answered calls it yet.
- **Settings nothing reads.** `unlock_confirmation` and
  `hide_answered_questions` are saved from the settings page, but no code
  reads them: answering never asks first, and the deck already leaves out
  what you answered.
- **Stale comments.** `app/controllers/api/v2/kuestions_controller.rb`
  and `config/routes/api.rb` still say `/api/v1/questions` is kept for the
  transition; that route is gone.

## History

Rewritten 2026-10-05 to describe what is built. Earlier designs and notes:
`git show 231cca937:docs/spaces/kuestions.md`.
