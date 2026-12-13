// Korner framework — feed-projection card registry.
//
// Every card that appears in the home timeline for a Korner is registered
// here. Each entry declares:
//   • slug     — matches the manifest at config/korners/<slug>.yaml
//   • matches  — predicate deciding whether this card should render for a status
//   • card     — factory returning the rendered card
//
// The `card` factory receives a CardContext containing handlers the card
// needs from the outer Status component (currently just onCardClick, which
// Kuestions uses for "See all answers"). Cards that don't need it can
// ignore the ctx arg.
//
// See docs/korners/adding_a_korner.md (Anatomy) and docs/korners/adding_a_korner.md.

import type { ReactElement, MouseEvent } from 'react';

import type { Map as ImmutableMap } from 'immutable';

import { SilentErrorBoundary } from './silent_error_boundary';
import {
  StatusAlbuttsAddedCard,
  StatusAlbuttsCard,
} from './status_albutts_card';
import { StatusArtCard } from './status_art_card';
import { StatusBoothCard } from './status_booth_card';
import { StatusBoothLiveCard } from './status_booth_live_card';
import { StatusCinemaCard } from './status_cinema_card';
import { StatusEventCard } from './status_event_card';
import { StatusKarpornCard } from './status_karporn_card';
import { StatusKommonsCard } from './status_kommons_card';
import { StatusKornerLaunchCard } from './status_korner_launch_card';
import { StatusKroniklesCard } from './status_kronikles_card';
import { StatusKuestionsCard } from './status_kuestions_card';
import { StatusLibraryCard } from './status_library_card';
import { StatusTrekCard } from './status_trek_card';
import { StatusWachuneedCard } from './status_wachuneed_card';

type StatusLike = ImmutableMap<string, unknown>;

export interface CardContext {
  onCardClick: (e: MouseEvent) => void;
}

interface KornerCardEntry {
  slug: string;
  // The Status association carrying this card's data. Also the fallback
  // discriminator for statuses not yet stamped with `source_korner`.
  assocField: string;
  card: (status: StatusLike, ctx: CardContext) => ReactElement;
  // The post speaks for Kronk itself, so its author's name and picture
  // aren't shown (New on the Hub, docs/spaces/hub.md).
  hideAuthor?: boolean;
}

/* Dynamic dispatch by design. Each entry pulls an association out of an
 * ImmutableMap via toJS() and hands it to a specifically-typed card. TS
 * cannot verify shape at the boundary; the widening through `any` is the
 * reason no-unsafe-assignment is disabled below.
 */
/* eslint-disable @typescript-eslint/no-unsafe-assignment,
                  @typescript-eslint/no-explicit-any */

const dataFrom = (s: StatusLike, key: string): any =>
  (s.get(key) as ImmutableMap<string, unknown>).toJS();

export const KORNER_CARDS: KornerCardEntry[] = [
  {
    slug: 'kalendar',
    assocField: 'event',
    card: (s) => <StatusEventCard event={dataFrom(s, 'event')} />,
  },
  {
    slug: 'kommons',
    assocField: 'proposal',
    card: (s) => <StatusKommonsCard proposal={dataFrom(s, 'proposal')} />,
  },
  {
    slug: 'kuestions',
    assocField: 'question',
    card: (s) => <StatusKuestionsCard question={dataFrom(s, 'question')} />,
  },
  {
    slug: 'wachuneed',
    assocField: 'listing',
    card: (s) => <StatusWachuneedCard listing={dataFrom(s, 'listing')} />,
  },
  {
    slug: 'booth',
    assocField: 'booth_set',
    card: (s) => <StatusBoothCard set={dataFrom(s, 'booth_set')} />,
  },
  {
    // A live set's "Tell my feed" post.
    slug: 'booth',
    assocField: 'booth_live',
    card: (s) => <StatusBoothLiveCard live={dataFrom(s, 'booth_live')} />,
  },
  {
    slug: 'map',
    assocField: 'trek',
    card: (s) => <StatusTrekCard trek={dataFrom(s, 'trek')} />,
  },
  {
    slug: 'albutts',
    assocField: 'album',
    card: (s) => <StatusAlbuttsCard album={dataFrom(s, 'album')} />,
  },
  {
    // Photos added to an album later, one post per burst.
    slug: 'albutts',
    assocField: 'album_photo_batch',
    card: (s) => (
      <StatusAlbuttsAddedCard batch={dataFrom(s, 'album_photo_batch')} />
    ),
  },
  {
    slug: 'art',
    assocField: 'art_piece',
    card: (s) => <StatusArtCard piece={dataFrom(s, 'art_piece')} />,
  },
  {
    slug: 'kronikles',
    assocField: 'chronicle',
    card: (s) => <StatusKroniklesCard chronicle={dataFrom(s, 'chronicle')} />,
  },
  {
    slug: 'cinema',
    assocField: 'film',
    card: (s) => <StatusCinemaCard film={dataFrom(s, 'film')} />,
  },
  {
    slug: 'karporn',
    assocField: 'kar',
    card: (s) => <StatusKarpornCard kar={dataFrom(s, 'kar')} />,
  },
  {
    slug: 'hub',
    assocField: 'korner_launch',
    hideAuthor: true,
    card: (s) => (
      <StatusKornerLaunchCard launch={dataFrom(s, 'korner_launch')} />
    ),
  },
  {
    slug: 'library',
    assocField: 'library_reflection',
    card: (s) => (
      <StatusLibraryCard reflection={dataFrom(s, 'library_reflection')} />
    ),
  },
];

/* eslint-enable @typescript-eslint/no-unsafe-assignment,
                 @typescript-eslint/no-explicit-any */

// Calls an entry's factory inside the boundary, so a card that throws
// while building or rendering (a map with no WebGL, data of the wrong
// shape) drops out of its post instead of taking the app down.
const GuardedCard: React.FC<{
  entry: KornerCardEntry;
  status: StatusLike;
  ctx: CardContext;
}> = ({ entry, status, ctx }) => entry.card(status, ctx);

const guarded = (entry: KornerCardEntry): KornerCardEntry => ({
  ...entry,
  card: (status, ctx) => (
    <SilentErrorBoundary>
      <GuardedCard entry={entry} status={status} ctx={ctx} />
    </SilentErrorBoundary>
  ),
});

export function pickKornerCard(status: StatusLike): KornerCardEntry | null {
  // Dispatch on the `source_korner` discriminator (docs/spaces/feed.md (Who sees what)
  // §3.2), replacing the old per-association / post_type predicates. Fall back
  // to association presence for any status not yet stamped (transitional). The
  // card's association data must be present either way to render.
  const korner = status.get('source_korner') as string | null | undefined;

  for (const entry of KORNER_CARDS) {
    const bySlug = korner === entry.slug;
    const byAssoc = korner == null && status.get(entry.assocField) != null;
    if ((bySlug || byAssoc) && status.get(entry.assocField) != null) {
      return guarded(entry);
    }
  }

  return null;
}

export function hasKornerCard(status: StatusLike): boolean {
  return pickKornerCard(status) !== null;
}

// A Kuestion's post: answered, not commented on (Tal's proposal "Kuestions",
// 2026-11-18). The card's comment section goes and the action bar's Reply
// becomes Answer.
export function isKuestionPost(status: StatusLike): boolean {
  return pickKornerCard(status)?.slug === 'kuestions';
}
