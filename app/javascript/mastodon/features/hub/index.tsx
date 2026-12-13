import { useCallback } from 'react';

import { defineMessages, useIntl, FormattedMessage } from 'react-intl';

import { Helmet } from 'react-helmet';
import { Link } from 'react-router-dom';

import AddIcon from '@/material-icons/400-24px/add.svg?react';
import SettingsIcon from '@/material-icons/400-24px/settings.svg?react';
import ToggleOffIcon from '@/material-icons/400-24px/toggle_off.svg?react';
import ToggleOnIcon from '@/material-icons/400-24px/toggle_on.svg?react';
import type { ApiKornerJSON } from 'mastodon/api_types/korners';
import { Icon } from 'mastodon/components/icon';
import { SpaceHeader } from 'mastodon/components/space_header';
import { Stage } from 'mastodon/components/stage';
import { useOpenProposer } from 'mastodon/features/kommons/use_open_proposer';
import { useTuneToggle } from 'mastodon/features/settings/nav';
import { useKorners } from 'mastodon/hooks/useKorner';
import { kornerIcon } from 'mastodon/hooks/useKornerIcon';

// Hub landing (/hub). Tile aesthetic from the prototype at
// public/hub-arrangeable-preview.html (retired 2.0.0-alpha.204):
// chunky aspect-ratio 1 tiles with the korner's Material icon (from
// the manifest's `icon.material`), a tune-in toggle top-right,
// a hover-only settings gear bottom-right, and an "off" treatment for
// the korners you have tuned out of, which sit in their own board
// below. Data + links are the real registry — every tile routes to
// /hub/<slug>, tuned in or not.
//
// The tile glyph reads from the manifest via `kornerIcon(slug)` so
// changing `icon.material` in any manifest propagates here + to every
// other icon site (column headers, dropdowns, kommons lattice) in one
// place. Drag-to-arrange is deferred until the ordering endpoint
// (`PATCH /api/v1/kronk/hub/order`) ships.

const messages = defineMessages({
  title: { id: 'hub.title', defaultMessage: 'Hub' },
  proposeKorner: {
    id: 'hub.propose_korner',
    defaultMessage: 'Propose a new korner',
  },
  proposeKornerTip: {
    id: 'hub.propose_korner_tip',
    defaultMessage: 'Missing something? Draft it via Kommons.',
  },
});

// The settings gear sits above the tile link (position: absolute), so
// even without stopPropagation it never bubbles into the Link. The
// no-op handler is here because eslint's jsx-no-bind trips on inline
// arrows and we don't need one — but we keep the pattern lint-clean.
const stopClick = (e: React.MouseEvent) => {
  e.stopPropagation();
};

const KornerTile: React.FC<{ korner: ApiKornerJSON }> = ({ korner }) => {
  // New, feed-visible content the viewer hasn't seen (0 for tuned-out korners
  // and anonymous viewers). Clears when they open the korner or interact with
  // its posts in the feed. See lib/kronk/korner_seen.rb.
  const unread = korner.unread_count ?? 0;
  const { tunedIn, toggle, label } = useTuneToggle(korner);
  // The hover tip uses the korner's authored `tagline` (the same copy
  // shown by <SpaceIntro> inside the korner), so the Hub and the korner
  // itself describe it identically. Falls back to the older teaser/blurb.
  const teaser =
    korner.tagline ??
    (korner.hub_teaser?.static as string | undefined) ??
    (korner.launch?.blurb as string | undefined) ??
    '';

  const handleGearClick = useCallback(stopClick, []);

  return (
    <div
      className={`hub-page__tile ${tunedIn ? '' : 'hub-page__tile--off'}`}
      data-slug={korner.slug}
    >
      {unread > 0 && (
        <span className='hub-page__tile-badge' aria-label={`${unread} new`}>
          {unread > 99 ? '99+' : unread}
        </span>
      )}
      <Link
        to={`/hub/${korner.slug}`}
        className='hub-page__tile-link'
        aria-label={korner.name}
      >
        <Icon
          id={korner.icon?.material ?? korner.slug}
          icon={kornerIcon(korner.slug, korner)}
          className='hub-page__tile-glyph'
        />
        <span className='hub-page__tile-name'>{korner.name}</span>
        {teaser && <span className='hub-page__tile-tip'>{teaser}</span>}
      </Link>
      <button
        type='button'
        className='hub-page__tile-tune'
        onClick={toggle}
        aria-pressed={tunedIn}
        aria-label={label}
        title={label}
      >
        {tunedIn ? <ToggleOnIcon /> : <ToggleOffIcon />}
      </button>
      <Link
        to={`/hub/${korner.slug}/settings`}
        className='hub-page__tile-gear'
        onClick={handleGearClick}
        aria-label={`Settings for ${korner.name}`}
        title={`${korner.name} settings`}
      >
        <SettingsIcon />
      </Link>
    </div>
  );
};

// "+" tile — always the last tile in the live board. Missing a
// korner? Draft one via Kommons. Same shell as `KornerTile` so it sits
// inside the same grid rhythm, minus the gear + activity affordances.
//
// Opens the proposal composer over the Hub in "new korner" mode
// (`kind: 'new_korner'`: the tailored korner-composer copy and fields), so
// cancelling leaves you on the Hub (Kommons "Proposer Composer", 2026-10-29).
const ProposeKornerTile: React.FC = () => {
  const intl = useIntl();
  const label = intl.formatMessage(messages.proposeKorner);
  const tip = intl.formatMessage(messages.proposeKornerTip);
  const openProposer = useOpenProposer();
  const handleClick = useCallback(() => {
    openProposer({ kind: 'new_korner' });
  }, [openProposer]);

  return (
    <div
      className='hub-page__tile hub-page__tile--propose'
      data-slug='__propose__'
    >
      <button
        type='button'
        onClick={handleClick}
        className='hub-page__tile-link'
        aria-label={label}
      >
        <Icon id='add' icon={AddIcon} className='hub-page__tile-glyph' />
        <span className='hub-page__tile-name'>{label}</span>
        <span className='hub-page__tile-tip'>{tip}</span>
      </button>
    </div>
  );
};

const Hub: React.FC<{ multiColumn?: boolean }> = () => {
  const intl = useIntl();
  const korners = useKorners();

  // Alphabetical by name (Tal 2026-08-14), so a korner is always found
  // in the same place. Two boards: the korners you are tuned in to, then
  // the ones you have tuned out of (Tal 2026-12-13). A korner that is not
  // finished stays on shadow; nothing on the Hub is "coming soon".
  const sorted = korners.slice().sort((a, b) => a.name.localeCompare(b.name));
  const tunedIn = sorted.filter((k) => k.tuned_in !== false);
  const tunedOut = sorted.filter((k) => k.tuned_in === false);

  return (
    <Stage label={intl.formatMessage(messages.title)}>
      <Helmet>
        <title>{intl.formatMessage(messages.title)}</title>
      </Helmet>

      <div className='hub-page'>
        <SpaceHeader slug='hub' />

        {sorted.length === 0 && (
          <p className='hub-page__empty'>
            <FormattedMessage
              id='hub.empty'
              defaultMessage='No korners are loaded yet. This usually means the manifest registry is still fetching.'
            />
          </p>
        )}

        {sorted.length > 0 && (
          <div className='hub-page__board'>
            {tunedIn.map((k) => (
              <KornerTile key={k.slug} korner={k} />
            ))}
            <ProposeKornerTile />
          </div>
        )}

        {tunedOut.length > 0 && (
          <>
            <h2 className='hub-page__section-label'>
              <FormattedMessage
                id='hub.tuned_out_section'
                defaultMessage='Tuned out'
              />
            </h2>
            <div className='hub-page__board hub-page__board--out'>
              {tunedOut.map((k) => (
                <KornerTile key={k.slug} korner={k} />
              ))}
            </div>
          </>
        )}
      </div>
    </Stage>
  );
};

export { Hub };
