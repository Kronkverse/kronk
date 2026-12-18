# FreeTheDream (`freethedream`)

**Manifest:** `config/korners/freethedream.yaml` · **Mount:** `/hub/freethedream` (a projekt at `/hub/freethedream/p/<projekt>`) ·
`enforced: true` (native; live since 2026-10-13, no feed card yet) ·
on the Hub again since 2026-12-09 as a list of every projekt you can see
(off it 2026-10-30 to 2026-12-09, while emergences were reached only from
a Krew's page)

**Called Projekts on screen** since 2026-10-30 (Tal): the space is
**Projekts** and one of its records a **projekt** (`konnect.noun`), in
the manifest and every string. FreeTheDream, emergence and `Project` stay
the names in code, routes and the database, and in this doc. The Konnect
picker offers projekts only, not their gangs and fractals
(`Freethedream::Project.attachment_candidates`); a gang already Konnected
still opens by its id.

## Purpose

FreeTheDream is **a self-organising system for bringing things to life
together.** People **seed emergences**, and the people who join them
organise the work from the bottom up: anyone in an emergence can coalesce a
gang, say what needs bringing, offer what they have and bring an idea to
life. Nobody approves from above.

**Any kind of shared effort** (Tal, 2026-10-30). A projekt is not only an
in-person event: it can be a gathering, a creative work, a tool being built
(the Mainframe Krew with gangs for the app and for shadow) or an
organisation taking shape (gangs for its constitution and its
incorporation). Nothing in the mechanism assumes a date or a place, so the
words don't either. A date is **When (optional)** in Edit, for a day it
happens or is due, **What it needs** asks for things, skills, time, money
or space (the item categories), and an event is an offer on the Overview
(**Getting together for it?**), not a given. Write new copy the same way:
no example or label that only fits a party.

**The words** (Tal, 2026-10-15). The nucleus is the people creating
something, not the thing itself, so the words name the people:

| Say                                                            | Not                      | In the code                          |
| -------------------------------------------------------------- | ------------------------ | ------------------------------------ |
| **emergence**; you **seed** one                                | project; start a project | a top-level `Freethedream::Project`  |
| **gang**; you **coalesce** one                                 | working group, section   | a `Project` with a `parent`          |
| **element** (a piece of a Komponent; fractal until 2026-11-26) | section                  | a `Project` under a gang (a fractal) |
| **Thing Bringing** (gear and supplies)                         | Gear & supplies, needs   | `Item` kind `need`                   |
| **Actualise** (bring an idea to life)                          | Jobs, Ideas              | `Item` kind `job`, `Claim`           |
| **actualiser**; you **jump on board**                          | claim a slot             | `Claim`                              |
| **On offer**                                                   |                          | `Item` kind `offer`                  |
| **Krew** (the emergence's people)                              | Dreamers                 | the `Krew` it lives in (`krew_id`)   |

It is built on a syntropic framework: collaboration is contributor-driven,
and **Mycelium** (Syntropic World's synergistic audit, Tal 2026-10-19) is
where people list what they have and where it meets what emergences need.

The working model is an **in-person mini doof**. Someone seeds _Mini Doof_.
Someone else wants a live stage, so they coalesce the _Live Stage_ gang,
list what needs bringing (a PA, lighting, a generator) and add to Actualise
what they'd love to see (a fire twirler at sunset), which puts them on it.
Others join, say they'll bring their generator, and jump on board the fire
twirler.

The same mechanism has to carry very different projects: releasing an album,
buying a property for communal living, starting a not-for-profit, fitting out
a warehouse for community use.

The idea at its heart, in Kashka's words: people should be rewarded for
following their passions and for making the world a better place (heART).

## The mechanism

Decided by Tal, 2026-10-12 (`docs/decisions.md`). Clean and clear like the
rest of Kronk: no busy pages, straight to the point.

### The five areas

Everything in the mechanism belongs to one of five areas. Keep new work
inside one of them, and name which (Tal, 2026-10-13: "group the different
areas and functionalities in a way that can help keep track").

| Area       | What it answers                  | Holds                                                                                  | Tables                                                            |
| ---------- | -------------------------------- | -------------------------------------------------------------------------------------- | ----------------------------------------------------------------- |
| **Spaces** | Where does this live?            | An emergence and its gangs; cover; what depends on what                                | `freethedream_projects`, `_dependencies`                          |
| **People** | Who's in, and what are they on?  | Joining, asking to join, handing over; the emergence's Krew                            | `freethedream_memberships`, `krews` (`krew_id`)                   |
| **Work**   | What's needed, and who has it?   | Thing Bringing, Actualise, On offer; bringing and jumping on board; Mycelium           | `freethedream_items`, `_placements`, `_claims`, `_mycelium_items` |
| **Talk**   | What's been said and done?       | Threads on a space or an item; Updates; what's new to you                              | `freethedream_comments`, `_activities`, `_reads`                  |
| **Links**  | What does Kronk already do here? | The Kalendar event (date, place, RSVP), the Map pin, Nudges for mentions; nothing kept | `korner_attachments`, the `freethedream.comment.mentioned` event  |

Your dashboard on an emergence's page is not a sixth area: it reads the other
five for one person
(`Freethedream::View#mine`). The same goes for Still needed.

### Emergences, gangs and fractals

- An **emergence** holds **gangs** (Kitchen, Sound, Wash station), and a
  gang holds **fractals**: the pieces of the pie that make up the gang as
  a whole (Kitchen → Cooking, Cleaning, Storage, Logistics; Tal,
  2026-10-15). A fractal holds nothing; the server refuses anything
  inside one. The code calls all three projects (`Freethedream::Project`,
  `#gang?`, `#fractal?`; the shape's `level`).
- Gangs and fractals share their emergence's membership; they have no join
  setting of their own. **Nobody leads a gang**: who's in it is whoever has
  a hand in it (coalesced it, or added, brings or is actualising anything
  in it).
- An emergence can have an **end** (a date, or a done moment: the doof happens,
  the album is released), or keep going (a communal house). Whoever owns it
  marks it done.
- For an **in-person event**, the project links a **Kalendar event**, which
  holds the date, the place (a map pin) and the RSVPs. The link is a korner
  attachment from the event (`kalendar → freethedream`), and only an event
  made by someone in the project counts. A gang can link its own. The event
  shows on the emergence's Krew too, and unlinking it from either takes it
  off both (`Kronk::EventLinks`, docs/spaces/krew.md, Linking).
- An **emergence** can have a **cover photo** (its owner sets it in Edit).
  Gangs and fractals have none of their own and their pages show no hero.
  Without a cover, the emergence's page and its tile in the list show the
  linked Kalendar event's image instead (`Freethedream::View#image_url`,
  only when the viewer can see that event).
- **Meals.** A meal (Dahl for 40) is something in the Kitchen gang's
  Actualise, and its ingredients go in Thing Bringing ("5 kg lentils"), so
  people bring them without doubling up.

### The Krew

**An emergence lives in a Krew, and a Krew can hold several** (Tal,
2026-10-30, the proposals "More interconnectedness with krew space" and
"Access of a FTD space"). The Krew is the home: its page shows its
emergences in their own Projekts section, whose **New projekt** card (or
**Konnect → New projekt**) opens the composer with `?konnect=krew:<id>`
(docs/spaces/krew.md, The surfaces). The composer asks which of your
Krews it lives in (`krew_id`, required for a new emergence; only an active
Krew you're in), and the server Konnects the two
(`Project#join_krew_members!`, `Kronk::AttachmentEffects.link!`). That link
can't be taken off (`Kronk::ProjektLinks`), as a Krew album's can't.

**A projekt is its own thing, in its own korner** (Tal, 2026-12-12:
"projekts can be associated with a krew, but i think we should move back
to them being their own thing"). Its pages are `/hub/freethedream/p/<projekt>`
(a gang's and a fractal's too, `…/p/<projekt>/<list>` for a list of its
work) and `/hub/freethedream/i/<item>`, so opening one leaves you in
Projekts, not Krews. It still belongs to its Krew: an **In <Krew>** link under its title goes there (the badge goes back to Projekts). There is no settings page: `/hub/freethedream/settings` goes to your
Krews. The composer is `/hub/freethedream/composer` (the manifest's
`compose.route`), over the list; the Krew page's New projekt and the
Konnect picker's **Seed a projekt** open it with `?konnect=krew:<id>`,
which is the Krew it lives in, and Cancel goes back there.

From 2026-10-30 to 2026-12-12 a projekt's pages sat under its Krew
(`/hub/krew/<krew>/p/<projekt>`, `/i/<item>`, the composer at
`/hub/krew/composer/projekt` over the Krews page), which put you in the
Krew korner on the way to one. Those addresses forward here, query and
all (`features/freethedream/index.tsx`).

**The Hub lists them too** (Tal, 2026-12-09, Kommons "Projekts in Hub").
`/hub/freethedream` is back on the Hub and the rail: **All projekts**
(every projekt you can see: those in listed Krews, and any you're in) and
**Mine** (the ones you're in), the manifest's two views, as a grid of cards
(`components/projekt_list.tsx`, `projects#index` with `scope`). Each card
opens the projekt. Seeding stays in the Krew: the list has
no New projekt card. A finished projekt (marked done, or past its end
date) is greyed out where it stands (Kommons "Projekts finished", Tal
2026-12-18: "just grey them out for now").

Until 2026-10-30 it was the other way round: seeding an emergence made a
Krew of its own, named after it (`Project#ensure_krew!`, still there for an
emergence that somehow has none). Those Krews stay, each holding the
emergence it was made with, and `20261030180000_konnect_projekts_to_their_krews`
Konnected each pair so their Krew pages show them.

**The Krew's people are the emergence's people.** Everyone in the Krew is
in each of its emergences: a new emergence starts with all of them, and
joining the Krew, from its page, an invite or its link, joins every
emergence in it (`KrewMembership#join_emergence`). Joining from an
emergence's page joins the Krew (`Freethedream::Membership#join_krew`).
Leaving is the Krew's: an emergence page has no Leave, and leaving the
Krew leaves every emergence in it, taking you off what you were
actualising and out of what you shared from your Mycelium. Removing an
emergence leaves its Krew as it is. The landing page's **Krew** row links
to the Krew's page (**Open the Krew**), and the Krew's page leads back
through the emergence's tile in its Spaces (Tal's proposal "'Open the
Krew' Button", 2026-10-30).

**Who sees it follows the Krew** (Tal, 2026-10-30). An emergence in a
listed Krew (open, Ask to join, or with requirements) can be looked at by
anyone signed in, and only its people act in it; one in an invite-only Krew
is as if it weren't there to anyone outside (`Project#visible_to?`; 404 on
its page, its items and Join, and left out of All emergences). The way in
is the Krew's too (`Project#joining_via_krew`, the `joining` field): **Join
{Krew}** for an open Krew, **Ask to join {Krew}** for an Ask-to-join one,
and **Open the Krew** for the rest, which are joined from the Krew's page.

**One list of requests** (Tal, 2026-10-19: err syntropic). Asking to join an
emergence in an Ask-to-join Krew is a request to that Krew (`Project#ask_to_join!`),
whether asked on the emergence's page or the Krew's, and everyone in hears.
Anyone in can let them in or say not now, from either page; the
emergence's **Asking to join** panel is the Krew's list. Requests made on
the emergence page before then moved over in
`20261019200000_move_freethedream_requests_to_krews`.

### Crossover

Pieces of a project overlap, and the model holds that both ways:

- **Shared items.** Something to bring, to actualise or on offer can sit in
  several gangs at once. _Generator_ is one thing to bring, shown under
  Live Stage and Kitchen; one offer covers both.
- **Dependencies.** A gang can depend on another gang. _Power_ is its own
  gang, and Live Stage and Kitchen depend on it.

### Kinds

A projekt's **kind** is picked first when it's seeded, one large choice
each with a line under it (`kind_chooser.tsx`, as Wachuneed's What are you
offering?), and changed in Edit (decisions.md, 2026-11-10). The eight:
Gathering, Creation, Build, Organisation, Governance, Mutual aid,
Learning, Campaign (`Project::KINDS`, `kinds.ts`). Older projekts have
none. **+ Add a Komponent** offers names the kind suggests, to tap
(Gathering: Site, Kitchen, Sound, On the day; Build: Materials, Stages,
Tools; …). A Komponent's page reads its projekt's kind.

### The threshold

Tomas's proposal "Threshold Meter" (2026-10-30; built 2026-11-17): "projects
that need foundational items, people, money, etc, can add a threshold meter
that once it hits the project begins."

- A projekt can set, in Edit, **Begins when (optional)**: **People in it**
  (at least that many members) and **Things sorted** (at least that many
  things on its checklists sorted, the same count as a Komponent's bar:
  Brings covered and To dos ticked off). Either or both; an empty box isn't
  counted (`threshold_people`, `threshold_things`). Only the projekt has
  one, not its Komponents.
- **No money measure.** Money moves outside Kronk; chipping in towards
  something is a Bring ("$400 for permits") and counts as a thing once
  covered.
- Its page shows a **meter** under the wheel, above your dashboard
  (`threshold_meter.tsx`): a bar for each measure with "7 of 10", one bar
  each rather than one combined so it's clear which is short, drawn in
  segments (one per person or thing) up to 20 and as a smooth fill past
  that. A projekt without a threshold shows nothing.
- It **begins** the first time every measure it uses is reached
  (`Project#check_begun!`, `begun_at`), checked when someone joins, adds,
  brings or ticks something off, or its owner changes the threshold. The
  meter becomes **Begun {date}**. It stays begun if someone leaves later;
  taking the threshold off clears it. Everyone in the projekt but whoever
  tipped it over gets a Nudge, "A projekt you're in has begun"
  (`freethedream.projekt.begun`).

### The checklist

A Komponent's page (and a fractal's) leads with its **checklist**
(`checklist.tsx`; Tal, 2026-11-10). One list, what's not done first, each
entry a kind with its own action. **Only Do and Bring are added** (Tal,
2026-11-26: "reduce the checklist options to two"); the add menu and an
entry's kind offer just those. Entries added before as Pay, Book or Decide
keep their kind and work as below.

- **Do** (a `job` item; To do until 2026-11-26): a tick anyone in the
  projekt can tick or untick to mark it **Finished** (`POST
/items/:id/done`, `/undone`, `done_at`), and **I'm on it** for whoever is
  doing it (a claim), their pictures beside it. Adding one doesn't put you
  on it. It counts as sorted once ticked.
- **Bring** (a `need`): **Bring** (`BringControl`), with the pictures of
  whoever is bringing it beside it. For one thing, one tap; once someone
  is bringing it, the tap reads **Bring another** for everyone else: a
  second, in case it's needed (Tal, 2026-11-26; called Back up until
  2026-12-10). It is the same offer as bringing
  (no new data): offers are in the order they were made, the first brings
  it and the rest are backing them up (**Bringing another ✓**), so if the first
  takes theirs back the next one up is bringing it. For more than one,
  Bring opens the how-many stepper (below).
- **Pay** and **Book** (decisions.md, 2026-11-11; not added since
  2026-11-26): To dos of their own kind
  (`items.task`: `todo`, `pay`, `book`), ticked and claimed the same way
  but saying so: "I'll pay it" and Paid, "I'll book it" and Booked. A Pay
  can have an amount in dollars, kept as the item's quantity with unit `$`
  ("$200 hall deposit", or 200 in the How much box), and the list says
  what there is to pay and how much of it is paid. Money still moves
  outside Kronk. Paying is one person settling a bill; chipping in towards
  something is still a Bring of "$400 for permits".
- **Decide** (decisions.md, 2026-11-11; not added since 2026-11-26): a To do (`task` `decide`) settled
  by a quick Kuestion asked in the Komponent (`items.question_id`), so it
  is in the Komponent's Kuestions too. Its choices go in the Choices box
  ("Sat, Sun", two to four), or none for Yes or No. Everyone in the
  projekt picks one, or changes their pick, right on the entry, which
  shows how many picked each. Anyone ticks it once it's decided, and it
  reads "Decided: Sun" for the choice most picked. Taking the entry off
  takes its Kuestion with it.

Entries go in one line at a time under the list, with Do or Bring picked
from a dropdown beside the box (`QuickAdd`), each kind with its icon,
which its entries show too. Beside it, **Tag** picks people in the
projekt to tag in what's being added (Tal, 2026-11-26), the same as Tag
someone… on an entry once it's there; it reads **Tag 2** with two picked,
and empties once the entry is added. No pills: Tal, 2026-11-11,
"i really really dont like the pill situation".

**Changing an entry's kind** (Kommons "Checklist", 2026-11-18): whoever
added an entry taps its kind and picks another from the same menu
(`PUT /items/:id` with `kind` and `task`; `Item#retype!`). What still
fits is kept: the title and notes, who is on a To do and its tick
between To do, Pay and Book, and a Pay's dollars when it becomes a Bring
of that much (and back). The rest goes: a plain To do, Book or Decide has
no amount; something to Bring has nobody on it and no tick; a new Decide
asks a Yes or No Kuestion and starts undecided, and one that stops being
a Decide takes its Kuestion with it. Something people are already
bringing stays a Bring, so nobody's offer is left against a To do.

**An entry's ⋯ menu** reads **Tag someone…**, **Move to…** (when the
page has fractals, below) and **Delete**, in red, for whoever added it.

**Taking an entry off** (Kommons "Checklist", 2026-11-22: "easily delete
checklist items if added by mistake"): whoever added an entry has
**Delete** in its ⋯ menu. One tap takes it off (`DELETE /items/:id`, a Decide's
Kuestion with it); once someone else is on it, bringing some or has
picked a choice, it asks first.

**Tagging someone** (Kommons "Tagging people on a checklist item",
2026-11-22: "If i know someone has a generator, i would suggest them";
called Suggest someone until Tal, 2026-11-26, and still a suggestion in
the code): anyone in the projekt picks **Tag someone…** on a Do or
something to Bring, then someone else in the projekt (`POST
/items/:id/suggest` with `account_id`; picking them again takes it back,
`unsuggest`), or tags them while adding it (Tag, above). They're told (a
Nudge, `freethedream.item.suggested`, "tagged you in something on a
checklist", linking to the entry), and the entry shows **Tagged** with
their faces; to them it reads "You're tagged in this" with **Not for me**
(`unsuggest` with no one given). It's a nudge, not a job: they take it on
the usual way, On it or Bring, which
ends the suggestion, and leaving the projekt ends it too. Only people in
the projekt can be suggested, as only they can take it on.

### The kinds of item

| List               | What it is                                                     | How people take part                                                                                                                                                                                                                                                  |
| ------------------ | -------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Thing Bringing** | Gear and supplies needed (a need)                              | People bring part or all of it. Money is just another thing to bring ("$400 for permits"): pledges are tracked here, and the money moves outside Kronk.                                                                                                               |
| **Actualise**      | An idea to bring to life (a job): a spit roast, a fire twirler | **Whoever adds it is on it**, its first actualiser. It's **open-ended**: anyone can **jump on board** and help organise it, however many are on it already, and step off again. With nobody on it, it shows in Still needed.                                          |
| **On offer**       | Something someone can bring (an offer)                         | What people have shared from their **Mycelium** (below): sharing is offering. Against a thing to bring, or on its own. It counts **at once** and shows who is bringing what (partly, too: $150 of $400). Offers past what's needed show as **spares**, never blocked. |

**There are no Ideas** (Tal, 2026-10-15): someone with an idea becomes its
actualiser by adding it to Actualise, and others jump on board. Ideas
nobody had taken on became Actualise items with their owner on them
(`20261015130100_turn_freethedream_ideas_into_actualise`); ideas already
taken on stay in the table as `idea` rows and don't show. Actualise items
have no headcount: "2 set-up crew" is just a title.

**Bringing: one tap for one thing, a number for many** (Tal, 2026-10-15,
refined 2026-10-17 to 19). A need for one thing (_Gas bottle_, _Pots_) is
one tap: **Bring** (I'll bring it until 2026-11-26), and **Bringing ✓**
takes it back; once someone is, it is **Bring another** (The checklist, above). A
need with an amount ("2 gas bottles", "5 kg rice") asks **Bring** (I'll
bring some until 2026-11-26) and opens a small − 8 + stepper, so the row can say "12
coming · Sam 8 · Jo 4". **More is welcome only where it is**: more is
better at an event as a general idea, not a rule ("we don't need 20 gas
bottles"), so whoever adds a need says. Once a line being typed has an
amount, a **+ More welcome** toggle shows beside it (quick add and the
needs boxes); it puts the + after the number or takes it out, so typing
`20+ plates` does the same. The item composer has a **More is welcome**
box. Either sets `more_welcome`, and the amount shows as **20+**;
otherwise it shows as typed. The thing counts as
**sorted once that many are coming** (`Item#sorted?`, `covered >= quantity`).

**One unless you say Many** (Kommons "Bringing multiples", Tal,
2026-11-26). Adding a need, the amount is **One** by default: the quick add
line has a small **Many** toggle that opens its **How many** box, and the
item and Mycelium composers have **One** / **Many** pills, where Many opens
the number (from 2) and the unit, and only a Many need asks More is welcome.
A gang's or fractal's needs boxes keep their How many box (2026-10-19).
_kg rice_ with 5 is 5 kg of rice; typing `2 gas bottles` straight in still
works without Many, and a filled box wins. Money always has an amount (the
How much box), so it has no One / Many. Editing a need with more than one,
or a unit, opens on Many. Sorted things sink to the bottom
of Thing Bringing, quieter, with a _Sorted_ tag; more is still welcome.
`POST /items/:id/bring` takes `quantity` (0 takes it back). A comment on
what you're bringing is for later.

### The page

Decided by Tal, 2026-10-13: simple, clean, and adding things has to be easy.
**An emergence is one page**, built phone first (Tal, 2026-10-15). It was split into Overview and Kontribute for
half a day; Tal the same day: "we can probably just do it all from the one
page". `/p/:id/kontribute` redirects to `/p/:id`.

**The landing page** (Tal, 2026-10-15) is for getting your bearings and
getting involved, not for doing the work itself:

- **Header**: the cover photo (or the event's image), the title, what it's
  about directly under it, then one quiet line: when and where, from the
  Kalendar event (the place linked to its pin on the Kronk Map,
  `/hub/map?event=<slug>`). No creator, no people count, no "By" date, no
  sorted bar.
- **A dashboard** (Tal, 2026-11-30, Kommons "Dashboard":
  "We want the home page to show a dashboard of the various activity in a
  project … The sidebar should mimic the sidebar of the korners"). The
  projekt's page leads with its wheel and + Add a Komponent, and its
  dashboard scrolls down from there (Tal, 2026-12-01: "make the komponents
  wheel the landing page, then scrolling down from there shows the
  dashboard"; for a day the wheel had a page of its own): the header (with its Krew as a
  `PeopleRow` under the title), **Activity** straight under the wheel
  (Kommons "Activity Section", 2026-12-10), its threshold, its **Chat** (the Nudges chat itself in a window,
  read and written there, with Open in Nudges: `KrewChat`, as on a Krew's
  page; Kommons "Recent Messages", 2026-12-11, replacing the last three
  messages) and its spaces'
  sections. **Yours** (below) sits beside those sections on a wide screen,
  and under them on a phone (Kommons "Wide screen", Tal, 2026-12-11:
  "spread things out horizontally … remove the sidebar of options, the
  only one we need to keep is the 'Me', which we'll add as a section of
  the page"; `.freethedream-layout__aside`). From 2026-11-30 to 12-11 a
  sidebar of pages ran up the left (Dashboard, Yours, To do, Krew, Chat);
  the `/p/:id/yours` and `/p/:id/chat` addresses now go to the page, as
  `/p/:id/komponents` does. A Komponent's page is one column. Still to come, in stages: Money (a cost counter of the Pay items,
  paid of total, and Receipts), then Contacts (the suppliers and venues it
  deals with) and Logistics (a blank page its people make their own); a
  done list beside To do is still to be designed. Yours led this page,
  under the wheel, until then.
- **The wheel** first (Tal, 2026-11-26: "an interactive wheel that shows
  the center (Projekt) with all the Komponents coming out like spokes";
  `wheel.tsx`): the projekt's name in an accent circle in the middle, and
  each Komponent a circle at the end of a spoke, its name inside. Tapping
  one opens its page. A spoke's ring fills in the accent as its checklist
  is sorted (the same count as before: Brings covered and Dos finished),
  a dot on it says there's talk you haven't seen there, and a done one is
  quieter. The ones you have a hand in come first round the wheel, from
  the top. Spokes shrink to fit as there are more. **+ Add a Komponent**
  is under the wheel, for members. It replaced the row of Komponent cards
  (2026-11-08 to 11-26), so a Komponent's description shows on its page,
  not on the projekt's. A Komponent is a gang in the code (Tal,
  2026-10-30). **Nobody leads a Komponent**, so no owner shows on a spoke
  or a Komponent's page (the owner still exists in the data, for who may
  edit it).
- **Your dashboard** (a member), scrolling down from the wheel (Tal,
  2026-11-26: "an overview of what they're signed up to, what they've
  been tagged in, which komponents they're a part of, and any other
  activity that involves them"; `Yours` in `overview.tsx`). Each part is
  compact: its first four rows, the last fading, then **See all 5** opens
  the rest in place (**Show less** folds it). A part with nothing in it
  isn't there. In order: **Signed up to**, what they're bringing and the
  Dos they're on; **Tagged in**, what they're tagged in and haven't taken
  on, still unsorted (`mine.tagged`); **Your Komponents**, those they have
  a hand in or joined, each with its progress and any new talk; **New
  talk**, the places with talk from other people they haven't looked at
  (opening one clears its count); **Around you**, what other people did in
  the last fortnight in their Komponents or to things they added, are on,
  are bringing or are tagged in (`mine.around`, Activity lines). It
  replaced What's yours (New talk and On you).
- **Spaces and Konnected** (Tal, 2026-11-09: "i really like how the krew
  setup now works"): a projekt's spaces work as a Krew's do. Since
  2026-11-26 they sit under the title, description and faces as small
  squares with soft corners, each its space's icon (Tal: "The Konnected
  elements … will sit under the title and description, as smaller soft
  edged squares with the icon of the konnected space. We'll remove the
  spaces section from the bottom of the page"; `AttachmentSection
squares`, docs/design.md): a square for each space it has, which
  scrolls to its section, then one for each thing it's Konnected to,
  which opens it, then **+** (Konnect) for anyone in the projekt, and a
  pencil that shows Diskonnect and Same as on each square: for its owner on
  every square, for anyone else in it Diskonnect only on what they
  Konnected themselves (the link's `mine`), never Same as. Each is named on hover and
  to screen readers. Until then they were tiles under **Spaces** at the
  foot of the page (2026-11-10). Something Konnected with a picture of its
  own (a Place's map) also keeps a section of its own in the body, headed
  with its space's name (`AttachmentSection cardsOnly`). Konnect → a
  space (the grid's `space` for a projekt: Kalendar, Albutts, Kronikles,
  Kuestions) turns it on (`POST /projects/:id/spaces`, `Project::SPACES`)
  and goes to its section; anything else is linked as before. **Konnect is
  everyone's in the projekt** (Tal, 2026-12-13: "yes open konnect to
  everyone in the projekt"): anyone in it Konnects things to it, turns its
  spaces on, and makes something new for it from the picker or a space's
  **New** and **Add existing** (`can.konnect`,
  `Project#konnectable_by?`). Its owner alone edits it (title,
  description, Page order, Chat) and sets its audience; people outside it
  get no **+**. Each space is a section of its own, in the order its owner set
  in Edit's **Page order** (`section_order`; a Komponent's Activity among
  them, a projekt's sits under its wheel):
  **Events**, **Albums** and **Kronikles** (a row of cards, New and Add
  existing; Albums and Kronikles below), **Kuestions**. A projekt from
  before keeps what it had: a space it already has something in (an event,
  an album or Kronikle Konnected, a Kuestion asked) shows without being
  turned on (`Project#shown_spaces`). Only the projekt turns spaces on; a
  Komponent's page shows what it has, and always its Events.
- **Kuestions**: the Kuestions asked in the projekt, as a row of cards
  with **Ask** last for its members (docs/spaces/kuestions.md, Kuestions in
  a Krew). Whoever can see the projekt answers them. A space of the
  projekt's own, turned on from Konnect (it used to follow its Krew's), on
  the projekt's own page only, not on its Komponents (Tal, 2026-11-08).
- No lists of work or joining on a projekt's own page (Tal,
  2026-10-30): it is part of its Krew, and a clearer view of what needs
  work is still to be designed. (No Krew row either until the dashboard,
  2026-11-30, put its people under the title.) The lists' own pages
  (`/p/:id/needed`, `/bring`, `/actualise`, `/offers`) stay; with the
  sidebar gone (2026-12-11) they are reached by their address and from
  what links to them.
  Done, Hand over and Remove are off the page too. A fractal can still be
  removed, by whoever made it, from the Ж menu beside Edit (Tal,
  2026-10-31). **A Komponent is anyone's to edit**: anyone in the projekt
  edits its name, description and the rest, looks after what it's
  Konnected to, and removes it from the Ж menu, as its maker can
  (`Project#editable_by?`, Kommons "Editable names of Komponents",
  2026-12-11). Removing still needs nothing inside it (a fractal, a thing
  on its lists) to be anyone else's, so no one's work goes with it.
- **Merging a Komponent** (Kommons "Editable names of Komponents", Tal,
  2026-12-10: "merge into another components (checklist and whatnot gets
  carried across)"): **Merge into…** on a Komponent's Ж menu, beside
  Remove, for whoever can edit both, picks another Komponent of the same
  projekt. Everything in it moves there: its checklist (placements), its
  elements, the people who joined it, its talk, its Activity, its
  dependencies (unless one would point at itself or loop), its
  Konnections (its events), its Kuestions and its Kuddle (if the other has
  none). The one chosen keeps its own name and description; the merged
  one goes, and its old address leads to the one chosen
  (`Project#merge_into!`, `POST /projects/:id/merge`).
- **Its own Kuddle** (Konnect → Kuddle, on a Komponent too; Tal,
  2026-11-10) is a call frame at the top of the work, not a tile: join the
  call in the page, and it floats with you when you leave. Members only
  (docs/spaces/huddle.md, A space's own Kuddle).
- **Joining a Komponent** (Tal, 2026-10-30: "the UX for joining should
  be simple and intuitive"): on a Komponent's page, anyone in the projekt
  has one pill at the top, **Join**, then **Joined** (which leaves), with a
  line saying what it does. **Whoever makes a Komponent is in it**, so they
  see Joined, not Join (Tal, 2026-11-08, "Join Button":
  `Project#join_gang_owner!`; the makers of Komponents from before were
  added by the `JoinKomponentMakers` migration). Joined people are in its
  people and its tile says Joined. Joining is how you hear about it: a Nudge when someone says
  something in its talk, a fractal's or a thing's on its lists
  (`freethedream.gang.talked`), or adds to it, brings something or takes
  a job on (`freethedream.gang.updated`; Activity lines). Not the person
  who did it, only people still in the projekt, and a burst collapses
  into one (10 minutes). A fractal is heard about through its Komponent
  (`freethedream_gang_members`, `Freethedream::GangNudges`,
  `POST /projects/:id/join_gang` and `leave_gang`).
  **Invite** (Tal, 2026-11-28, Kommons "Invite people") sits beside Join:
  anyone in the projekt picks someone else in it who hasn't joined, and
  they get a Nudge, "X asked you into a Komponent"
  (`freethedream.gang.invited`), that opens the Komponent's page. They
  join themselves, or don't; nobody is put in. Someone outside the Krew
  is invited to the Krew first (`gang_invite.tsx`, `can.invite_gang`,
  `gang_member_ids` on the shape, `POST /projects/:id/invite_gang` with
  `account_ids`, up to 40; anyone not in the projekt or already in the
  Komponent is skipped).
- **Events** (Tal, 2026-10-30, as Getting together; since 2026-11-09 the
  same section as a Krew's, so the same thing has one name and one look):
  the Kalendar events made for the projekt or any Komponent or fractal
  inside it that haven't ended, soonest first, as the standard row of
  cards (picture, title, when, and the Komponent it's for), then **New**,
  whose composer offers Add existing (`ProjectEvents` in `event_card.tsx`,
  `SpaceShelf`, `events` on the shape). Going is on the event's page. A Komponent's page lists its own and its
  fractals'. **Anyone in the projekt can make one** (`can.link_event`;
  nobody leads a Komponent, so owner-only left a Komponent with nobody to
  make one): a **+** beside the section's title opens Kalendar's composer
  with this page Konnected, so the event belongs to it and its Krew sees it
  (Kronk::EventLinks). On a projekt's page that is the whole projekt; a
  Komponent's event is made from the Komponent's own page. No picker (Tal,
  2026-11-08, "'Make and event' button"). With nothing planned it says so,
  in one quiet line. **On a Komponent, New schedules a call** (Tal,
  2026-11-11: "it just needs to be really really simple, with the spaces
  kuddle already set up"): what it's about (the Komponent's name and "call"
  to start), the day, the time and how long, nothing else
  (`schedule_call.tsx`). The event is Konnected to the Komponent and its
  call is in the Komponent's own Kuddle (`kuddle_space`); **More options**
  opens the full composer. **A projekt's or Komponent's event is for its
  members** (Tal, 2026-11-11): the call is the projekt's Krew only, and the
  full composer opened from a projekt starts with that Krew as its audience
  (`?audience=krew:<id>`), which its maker can widen.
- **Schedule** (Tal, 2026-11-18, Kommons "Schedule"): the schedule of
  each of its events, as the event's page shows it (a grid with a column
  for each day, the event's start and end marked), headed with the event's
  name and date. Since 2026-12-11 ("some projekts dont need a schedule")
  a projekt turns it on from Konnect, the **Schedule** tile (a Kalendar
  tool, `konnect.tools`), which turns Events on too; it is then a section
  of its own, arranged in Page order. With no event it is the projekt's
  own schedule (Tal, 2026-12-13: "should be able to create a schedule
  without needing to create/konnect an event first"): the quick row and
  **More options** add lines to the projekt itself, no event made
  (docs/spaces/kalendar.md, Schedule). When it later gets an event, its own
  lines stay as they are, first, and the event's schedule follows under
  the event's name; nothing moves between them. Someone who can't add
  lines sees "Konnect an event" while there is nothing. A projekt whose
  events (or itself) already had a schedule keeps it. A
  Komponent's schedules stay under its Events.
  Anyone in the projekt keeps it here, **Add a schedule** for an event
  with none; the lines are the event's own, so a change shows on the
  event straight away (docs/spaces/kalendar.md, Schedule;
  `project_schedules.tsx`). Nothing shows when no event has one and
  nobody here can start one.
- **Activity**: the latest four things that happened in the last
  fortnight (Tal, 2026-11-09: "only the latest 3 or 4, maybe only recent
  ones too"), with who did them
  ("Isabelle is bringing 2 speakers", "Tomas coalesced the gang
  Ceremony"). It keeps itself up to date while the page is open and in
  view (every 20 seconds, from `GET /projects/:id/activity`), and new
  lines fade in.
- **One column**, as a Krew's page is (Tal, 2026-11-09): Talk was the
  side column's, and is gone (see Chat). An event that already exists is linked with the page's
  Konnect (the old card's "Or link one of your events" went on
  2026-10-27). To bring someone in, **Share** the emergence from the
  Ж menu; there is no Invite (Tal 2026-10-17: "no invite anywhere, only
  share"). The server's invite (`POST /projects/:id/invite` and its nudge)
  went too (Tal 2026-10-19: "the share button is plenty"). Events is
  where linked events show, so the Konnected tiles leave them out
  (`AttachmentSection exclude`) rather than listing them twice.

**A list's page** (`/p/:id/actualise` and the like) is that list in full:
what's on the emergence itself, a one-line box to add to it (type "30
plates" in Thing Bringing or "a spit roast" in Actualise, press Enter, and
the box stays open for the next one), then what's in each gang, under its
name. Still needed is every thing to bring not yet covered and every
Actualise item with nobody on it, each saying which gang it's in, with one
tap to Bring or Jump on board.

**A gang's page** is its overview at a lower level (Tal, 2026-10-15), and
the place the work is done:

- **Who's in it** is a row of their pictures under its description,
  overlapping, then "+7" for the rest (`PeopleRow`, a kit primitive; Tal,
  2026-11-10: "a rough idea of which people, and how many"), whoever is on
  the most first. Each picture opens that person.
- **Its wheel** first (Tal, 2026-11-26): the Komponent in the middle and
  its elements as spokes, drawn as the projekt's is; tapping one scrolls
  down to its section on this page (`fractalSectionId`). No wheel until it
  has an element.
- **Elements** (fractals in the code, and in this doc; called elements on
  screen since Tal, 2026-11-26) under its checklist, on this same page (Kommons "Fractals",
  2026-11-22: "Fractals are not new pages, they're just displayed
  checklists lists on this same page. Compartmentalised sections of the
  overall task that can be assigned to team members"). Each is a panel
  (`fractals.tsx`): its name, what it's about, who it's **assigned** to
  (their pictures, or "Not assigned yet") and its own checklist, which
  works as the Komponent's does. Anyone in the projekt assigns it, to
  anyone in the projekt, from **Assign** (a menu of the projekt's people;
  picking someone assigned takes them off; `Freethedream::Assignment`,
  `POST /projects/:id/assign` and `/unassign` with `account_id`).
  Whoever made a fractal removes it from the bin on its panel, asked
  first. Members get **+ Add an element** last.
- **Moving an entry between checklists** (Kommons "drag and drop/move
  checklist items", 2026-11-22: "be able to move the check list items into
  fractals"): once a Komponent has fractals, anyone in the projekt can move
  an entry from its checklist into a fractal's, out again, or from one
  fractal to another. On a computer, drag it onto the other checklist
  (it's outlined, "Drop it here"); on a phone or from a keyboard, the ⋯
  in the entry's corner has **Move to…**, which opens a list of the other
  checklists (`POST /items/:id/move` with `from_project_id` and
  `to_project_id`, both in the same projekt). Who is on it, bringing it or
  has picked a choice stays as it was.
- Events, Activity and Talk. Kuestions are the projekt's, so a
  gang's page has none of its own.
- **Off the page for now** (Tal, 2026-11-08, "Sections": "We'll build up
  functionality as we need it"): **Thing Bringing**, **Actualise**, **On
  offer** and **Depends on**, and the "12 of 20 needs met" count under the
  title ("Tidy up"). The data, the API and the lists' own pages
  (`/p/:id/bring` and the like) are unchanged. On those pages the add line
  says just "Add what's needed" or "Add an idea to bring to life", with no
  examples ("Tidy up"), and a row has no "Nobody bringing yet" or "Nobody
  on it yet" line, no comments icon and no category pills under the add
  line ("Pills"): a need is Things and an idea is Skills.

**A fractal's page** is the same, without fractals of its own; its back
chip goes to its gang. Nothing on the Komponent's page links to it any
more; it is still where a fractal's talk and activity are, reached from
Activity and Nudges.

- **Lists roll up.** The emergence's list is everything in it: first **For
  all of Mini Doof**, what's placed on the emergence itself, which is
  where power, lighting and water go (what several or all of its gangs
  use); then each gang, under its name.
- **Adding a Komponent** (or a fractal) takes its name and what it's
  about, nothing more (Tal, 2026-10-31: "strip it back to those two and
  build from there"); no fractals, needs or Konnect in its composer. A
  Komponent has no date. After adding, you stay where you were, ready to
  add the next one. **Seeding a projekt** is as bare (Tal, 2026-10-31): a
  title (the box says only "Title"), what it's about and a cover. No Krew
  to pick, because it is seeded from its Krew's page and lives there; no
  date, Komponents or needs, which are added on its page (the date in
  Edit). Opened from anywhere else, the composer says to seed it from the
  Krew page and can't be sent.
- **Talk** (below).

Edit (including the cover) is on the Ж menu, owner only.

**Layout.** Emergence, gang and item pages use `<KornerDetail>`:
the cover (an emergence's) as its hero, the centred purple title, a `<KornerMeta>` line and
`<KornerPill>` actions. On a wide Stage (frame ≥ 1000px) an emergence page
widens to 72rem: what's yours and the gangs (a grid of tiles) across the
top, then a main column (on a projekt: Activity; on a Komponent: its
lists) and a side column (event and Talk; on a Komponent, Activity and
Talk). On a phone it is one column, main
first. The emergence list is the kit's `<SpaceGrid>` of `<SpaceCard>` tiles:
the cover (or the event's image), the title, one meta line (people, end
date, Done) and a Joined or Asked tag; what it's about and its progress
are on its page;
Mycelium a reading column.

### Chat

Tal, 2026-11-09: "'Talk' currently isnt a nudges chat, its some other
weird system which isn't necessary". A projekt's talk is its own **Nudges
group chat**, the same chat a Krew has (`Nudges::Conversation` kind
`projekt`, `freethedream_project_id`): everyone in the projekt is in it,
whoever joins is added and whoever leaves taken out (`Freethedream::
Membership`). It starts on (Tal, 2026-11-10, after finding no chat on a
projekt), projekts made before that included; its owner can turn it off and
on in **Edit** (**Chat**), as a Krew's is in Settings (`nudges` in
`spaces`). While on it is a **Chat** tile
and section on the projekt's page, read and written there (`KrewChat`,
`GET /projects/:id/chat`), and a chat in Nudges named after the projekt.
It can be muted; it can't be left on its own, as it follows the projekt.
A Komponent's page has no chat of its own. The threads below are off the
projekt's and Komponents' pages; their data stays, and an item's page still
has its own.

### Threads (an item's)

Every emergence, gang and item has its own **threads**. A thread has
replies under it, and replies can be answered in turn. Anyone in the
emergence can **resolve** a thread once it's settled; resolved threads fold away under
"3 resolved threads", and can be reopened.

**Talk about a thing on the list** (Tal, 2026-10-18). Each row in Thing
Bringing (and Still needed) has a speech-bubble button. It opens the talk
of the gang or fractal the thing is in (`?quote=<item id>`) with a new
thread quoting it: a card on the thread with its name, amount and how it's
going ("8 coming of 20+", _Sorted_). The card links to the item. Taking
the item off the list keeps the thread, without its card
(`freethedream_comments.quoted_item_id`, nullified).

**Tagging people** (Tal, 2026-10-18). Typing `@` in a talk box suggests
people in the emergence (`GET /comments/mentionable?project_id=&q=`);
picking one writes `@username`. Each person tagged who's in the emergence
gets a Nudge, "tagged you in an emergence's talk", linking to the page
(`freethedream.comment.mentioned`, directed). Tags show as links to the
person. Tagging someone outside the emergence does nothing.

Why threads that resolve, not messaging (Tal, 2026-10-13): people get
overwhelmed by the volume of messages and stop engaging, and once 300
messages have stacked up nobody can tell what's happening or what they've
missed. FreeTheDream is meant to take the weight off messaging: what's
needed lives in the lists, what's changed lives in Updates, and Talk holds
only what's still being worked out.

### Who can do what

- **Joining.** It's the Krew's way in: open, Ask to join, or through the
  Krew's page (see The Krew). An emergence no longer has its own choice.
- **Inside an emergence, anyone who has joined** coalesces gangs and adds
  to Thing Bringing, Actualise and On offer. Whoever adds something
  **owns** it. Nobody has a veto over anyone else's piece, the seeder
  included.
- **Ownership moves.** An owner can hand something to another member. If an
  owner leaves, what they made stays, and anyone in the emergence can take
  it over.

### Mycelium

**Hidden for now** (Tal, 2026-10-30): with FreeTheDream off the Hub there
is no clear home for it, so its view (`/hub/freethedream/mycelium` goes to
every emergence) and **From my Mycelium** (`MYCELIUM_SHOWN` in
`from_my_mycelium.tsx`) are off. Nothing is deleted; the API and what
people listed are untouched. What follows is how it works when shown.

Decided by Tal, 2026-10-19 (`docs/decisions.md`). Mycelium is the
synergistic audit, named for the network under a forest that moves what
some have to where others are growing. It is its own view in FreeTheDream
(`/hub/freethedream/mycelium`; `/inventory` redirects), and it connects
into each emergence.

- **Your Mycelium** is what you have, in six categories: **Skills,
  Things, Space, Time, Money, Connections**. Each thing is a name, how
  many, its category and a note; nothing more. It is **private**: only
  you see it (`Freethedream::MyceliumItem`, `freethedream_mycelium_items`).
- **Sharing is offering.** Share something with an emergence you're in and
  it is **on offer** there: an offer (`Item` kind `offer`) linked back to
  it (`mycelium_item_id`), seen by that emergence's members. Sharing again
  changes how many; unsharing takes the offer back. Offering something on
  its own from an emergence's page puts it in your Mycelium too, so every
  offer lives in someone's Mycelium.
- **Bringing from it.** Bringing a need with one of your Mycelium things
  is the same one offer per person per need as "I'll bring it", linked to
  the thing. Taking something out of your Mycelium takes back what it
  offers on its own; what you said you'd bring against a need stays,
  since someone may be counting on it. Leaving an emergence takes what
  you shared there out with you.
- **Every need and Actualise item has a category.** The quick-add line
  sets Things for a need and Skills for an idea (its chips went on
  2026-11-08); a thing's own page can change it.
  `$400` is Money whatever is picked. Needs with no category (added before
  this) match nothing.
- **Where they meet** (`Freethedream::MyceliumMatch`, one rule: same
  category, ranked by words in common, singular or plural):
  - **Suggestions when you share.** Sharing something shows what it could
    cover in that emergence (needs not yet sorted, and Actualise items,
    which are open-ended), with **Bring it** or **Jump on board**.
  - **From my Mycelium** on a need or Actualise row, and on its page, when
    you have something in its category: your things, closest first; one
    tap brings it (or jumps you on board).
  - **A nudge on a match.** When a need or Actualise item is added, whoever
    has **shared** something there that it fits (a word in common, not
    just the category) gets a Nudge, "{name} needs something you shared
    from your Mycelium" (`freethedream.mycelium.matched`, directed; muted
    like any nudge type). Only what's shared counts, never anything
    private.
- **Not yet:** an emergence-wide view of gaps and spares, category by
  category (the old audit page, retired with this). Kept for later.

### Not in the first build

- Nudges beyond talk mentions and Mycelium matches, and feed cards. The first build is the
  space itself; reach comes after. There is no invite, only Share.
- Moving money. Pledges are recorded; payment happens elsewhere.

### The build split

- **Kronk (this repo)** builds the mechanism as a **native korner**: project,
  part and item pages and Mycelium, on a new API, inside
  `<KornerShell>`.
- **Kashka** leads the **map and aesthetics**: the map becomes the overview,
  reading the same API.
- The open-map prototype's data is not carried over; the native build starts
  fresh.

## What is built

The mechanism above, first build (2026-10-12), so it can be tried on
shadow.

- **Data** (`db/migrate/20261012140000_create_freethedream_projects.rb`,
  `app/models/freethedream/`): `Project` (a project or part: `parent`,
  `root`, `joining`, `ends_on`, `done_at`), `Membership` (member or
  requested, on the root), `Dependency`, `Item` (`kind`, `category`,
  `quantity`, `need` for an offer, `asset` it brings, `source_idea`),
  `Placement` (item in a part), `Claim` (job slot), `Comment`
  (polymorphic), and the inventory, now `MyceliumItem` (see Mycelium).
  Owners are nullified when an account goes, so its work stays and is up
  for grabs.
- **API** (`Api::V1::Freethedream::*`, `/api/v1/freethedream/…`): projects
  (list, show, create, update, remove, join, leave, take over, hand over),
  requests (accept, decline), dependencies, items (show, create, update,
  remove, claim, unclaim, bring, take over, hand over), placements,
  comments and Mycelium (`/mycelium`: list, `?for_item=`, create, update,
  remove, offer, withdraw, suggestions). Every shape is
  built for its viewer by `Freethedream::View`, including a `can` block
  saying what they may do. Specs:
  `spec/requests/api/v1/freethedream/mechanism_spec.rb`.
- **Page** (`features/freethedream/`): the landing sits in `<KornerShell>`,
  and its title is the Frame's rotator (`header.rotator: true`), turning
  through **All emergences**, **Mine** and **Mycelium** (`mycelium.tsx`),
  each with its tagline from `views:`. FreeTheDream draws no badge, title
  or tab row of its own (Standard L11); until 2026-10-29 it sat in a bare
  `<Stage>` under a fixed title and a row of text pills, the one korner
  with taglined views that didn't rotate. Spec:
  `spec/system/freethedream_spec.rb`. Detail routes, each in a plain
  `<Stage>`, are
  for a project or section (`/p/:name`) and an item (`/i/:name`), by name
  (`Kronk::NamedLink`; an old number still opens it). From my
  Mycelium on rows is `from_my_mycelium.tsx`; the category chips are
  `CategoryChips` in `shared.tsx`.
  "Seed a projekt" is the manifest's compose route, opened from a Krew's
  page (no Ж menu offers it). Lists add
  through `QuickAdd` (one line, read by `parseLine`); Bring is
  `BringControl`; Talk is `talk.tsx`. Adding a section, editing, offering
  something not on a list and handing over use `<ComposeShell>`.
- **Coordination** (2026-10-13,
  `db/migrate/20261013130000_add_freethedream_coordination.rb`): `unit` on
  items; `starts_on` and `location` on projects; `parent_id`, `resolved_at`
  and `resolved_by_id` on comments; `Activity` for Updates. `POST
/items/:id/bring` sets your amount on a need; `POST
/comments/:id/resolve` and `/unresolve`. The project shape adds
  `progress`, `sections`, `still_needed` and `updates`, all worked out over
  the whole project in one load (`Freethedream::View::Tree`). Specs:
  `spec/requests/api/v1/freethedream/coordination_spec.rb`.
- **Overview** (2026-10-13,
  `db/migrate/20261013160000_add_cover_to_freethedream_projects.rb`):
  `cover_media_attachment_id` on projects (an image the person setting it
  uploaded); `Project#event_link` finds the linked Kalendar event, and the
  project shape adds `cover`, `event` (with your RSVP) and
  `can.link_event` (who sees Make the event). (An invite endpoint and its nudge,
  `freethedream.project.invited`, were removed 2026-10-19.) The
  manifest's primary resource is `freethedream/projects` so
  `KornerRegistry.model_for` finds `Freethedream::Project`, and it accepts
  links from any korner. `starts_on` and `location` are ignored on the model;
  drop them in a later migration. Page: `overview.tsx`, `event_card.tsx`;
  `/p/:id` is the project's one page (`/p/:id/kontribute` redirects to
  it), `:id` being its slug (`Kronk::NamedLink`; the number and old names
  still open it), and
  `/hub/freethedream/:id` (where attachments link) redirects to `/p/:id`.
  Specs: `spec/requests/api/v1/freethedream/overview_spec.rb`. The project
  shape's `people` (each member with `organiser`, `leads`, `jobs`,
  `bringing`) feed the page's People; each section row's `description`
  (to 200 characters) its Komponent cards (`groups.tsx`).
- **The dashboard** (2026-10-13,
  `db/migrate/20261013190000_create_freethedream_reads.rb`):
  `freethedream_reads` keeps when each person last looked at a space's talk
  (`POST /projects/:id/seen`, sent when its page opens). The project
  shape's `mine` (members, top level) carries `groups`, `unseen`, `jobs`,
  `bringing`, `needed` and `needed_count`. New talk counts comments on the
  project or a section, from someone else, since the viewer's last look or
  since they joined; comments on items are not counted yet.
- **One-step sections and rolled-up gear** (2026-10-13): `POST /projects`
  also takes `sections` (names) and `needs` (`title`, `quantity`, `unit`),
  up to 20 of each, made with the project in one transaction. The project
  shape's `inside` lists what's in the sections inside (every kind),
  section by section. Specs: `coordination_spec.rb`, "setting up a section
  in one step".
- **The landing page** (2026-10-15): `people` rows carry `last_active`
  (latest update or comment anywhere in the project, else joining) and
  come newest first; `GET /projects/:id/activity` returns the updates
  alone for the page to poll. List pages at `/p/:id/:list` (`work_page.tsx`,
  lists in `work.tsx`). Specs:
  `overview_spec.rb`, "who's in it" and "the activity".
- **Emergences** (2026-10-15, `20261015130000`–`20261015130200`): the
  words above; `krew_id` on projects (`Project#ensure_krew!`,
  `#add_member!`, `#remove_member!`; `Membership` and `KrewMembership`
  keep the two in step) and `krew` on the emergence shape; Actualise
  open-ended (adding a job claims it for its adder, `Item#actualised?`,
  `Claim` has no cap, `progress.open_jobs` counts items with nobody on
  them); no new ideas, `take_on` gone. Get involved swiped sideways
  until 2026-10-22; its cards reflow now.
  Specs: `mechanism_spec.rb`, "the Krew".
- **Gang pages** (2026-10-15): fractals (`Project#gangs_and_fractals_only`;
  `sections` on create seeds an emergence's gangs or a gang's fractals);
  the gang and fractal shapes add `level`, `crew` (`View#crew`) and `gear`
  (`View#gear`); `Item#sorted?` for a need is enough being brought
  (`covered >= quantity`). Page:
  the gang branch of `project_page.tsx` (`crew` drawn as a `PeopleRow`), one-tap
  `BringControl` (`bring.tsx`). Specs: `coordination_spec.rb`, "a gang's
  page".

Rules the server holds, whatever the page sends:

- Only members coalesce gangs, add items, placements, dependencies and
  comments, or jump on board.
- Only an owner edits, hands over or removes their own thing. A project
  or part can be removed only when nobody else has anything in it; its
  owner sees why instead of Remove (`others_inside` on the shape).
  Removing one takes the gangs and fractals inside through Rails, deepest
  first, so each one's links go with it (`Project#remove!`).
- Whoever adds to Actualise is on it; anyone else can jump on board, with
  no cap. No new ideas. A fractal holds nothing. Something to bring is
  gathered once enough of it is being brought; an offer counts against it
  at once.
- Dependencies stay inside one project and can't loop.
- A reply stays on its thread's subject. Taking back a comment someone has
  replied to keeps the replies; only its words go.
- Your Mycelium is yours alone. Something in it can be offered only into
  an emergence its owner is in. Leaving an emergence (or its Krew) takes
  what you shared from your Mycelium out and takes you off what you were
  actualising.

Kashka's earlier map page, `public/freethedream-preview.html`, and its
document backend (`Api::V1::FreethedreamController`,
`freethedream_documents`) are still in the repo for her standalone copy.
`/hub/freethedream` no longer shows it.

## Open

- **The map**: Kashka's overview on top of the new API.
- **Retire the prototype backend** (`FreethedreamController`,
  `freethedream_documents`) once Kashka's page reads the new API.
- **Feed card.** The korner went live on the Hub on 2026-10-13 (Tal) with
  no feed card: projects don't post to the feed. Its settings page is the
  shared `/hub/:slug/settings`.
- **Mycelium's gaps and spares.** An emergence-wide view, category by
  category, of what's needed against what's shared (Tal, 2026-10-19:
  later). The six categories stay (Tal, 2026-10-19).
- **Harm and spam.** Nothing can take a project down except its creator.
  Deferred by Tal (2026-10-10).
- **Reach**: Nudges beyond talk mentions and Mycelium matches, feed
  cards (see above).
- **Rename in code?** Emergence and gang are only in copy; the code,
  tables, API and CSS still say project and section.
- **Split the code by the five areas.** `Freethedream::View` (one file)
  and `project_page.tsx` hold all five; split them along the areas.
- **New talk on items.** Comments on an item don't count as new talk yet.
- **Drop `starts_on` and `location`** from `freethedream_projects` (ignored
  since 2026-10-13).
- **A Kommons proposal** for the korner, per `docs/korners/adding_a_korner.md`.

## History

Added 2026-10-06 as an iframe prototype, the Dream Web: community dreams,
grown by admin approval. 2026-10-07: plain language and a calmer screen
("a map of community projects"). 2026-10-10: made open (no approval, no
admins, creators choose open or ask-first helpers) and shared through Kronk
accounts. 2026-10-12: Tal set the purpose as a self-organising system for
running projects, modelled on a mini doof and the synergistic audit, with
Kronk building the mechanism natively and Kashka leading the map. The
first native build went to shadow the same day. 2026-10-13: reshaped for
in-person events (sections, bring, units, updates, threads that resolve),
then split into an Overview (cover, Kalendar event, people, invites) and
Kontribute (the work), and put back on one page the same day.

## Albums

A projekt's albums are a section on its page (`components/space_shelf.tsx`,
the Konnect grid, decisions.md 2026-11-08): albums Konnected to the projekt,
then **New** (the album composer with `?konnect=freethedream:<id>`) and
**Add existing**. It shows once Albutts is turned on from Konnect, or an
album is Konnected (The page, Spaces). Albums aren't repeated as Konnected
tiles.

## Kronikles

A projekt's Kronikles are a section the same way (Tal, 2026-11-09): its
written documents, a constitution or a legal document as much as a story
(Kronikle kinds Constitution and Legal document, docs/spaces/kronikles.md).
Konnect → Kronikles turns the section on, and its **New** opens the
Kronikles composer with `?konnect=freethedream:<id>`. Kronikles aren't
repeated as Konnected tiles.
