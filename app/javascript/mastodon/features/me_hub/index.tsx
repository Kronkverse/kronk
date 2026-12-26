// /me — the "Me" hub. Sits between the HubSwitcher's Me pillar and
// the user's public profile at `/@{username}`. Since 2026-12-11 it is a
// dashboard of what's recent around you (docs/spaces/profile.md, Me: the
// dashboard): your korners along the top (korner_rows.tsx), Nudges,
// Around you now and Coming up around the wheel (dashboard_boxes.tsx).
// The wheel sits in the middle, round your avatar: a radial menu of
// self-related functions, from Tal's 2026-08-05 mockup.
//
// Seven spokes (eight with Admin), clockwise from 12:
//
//   * Mates     → /@{username}/mates    (mates list)
//   * Settings  → /settings             (swapped in from the last
//                                        placeholder slot 2026-09-14)
//   * Switch    → account-switcher modal (real UX lands with
//                                        multi-account infra)
//   * Sign out  → /auth/sign_out        (Rails-served, DELETE)
//   * Invite    → invite modal (same modal that used to sit in the
//                                        top-right chrome — that
//                                        chrome button retired since
//                                        Me hub carries it)
//   * Kronk     → /kronk                (the org space,
//                                        Rails-served. Uses the
//                                        wordmark's Ж glyph as its
//                                        spoke icon so the affordance
//                                        reads as Kronk even without
//                                        the top-left wordmark, which
//                                        is hidden on mobile.)
//   * Timeline  → /@{username}/posts    (their own posts stream,
//                                        matching the Timeline pillar
//                                        on the shelved profile)
//   * Admin     → /admin/dashboard, or /admin/reports for moderators
//                                       (only for those whose role
//                                        allows it; Kommons "Admin
//                                        Functionality", 2026-11-08:
//                                        nothing else linked there
//                                        once the old nav went)
//
// Your avatar sits in the middle of the ring and opens your own
// profile at /@{username}, as others reach it (Tal 2026-12-13), so
// there is no Profile spoke.

import { useCallback, useMemo } from 'react';

import { defineMessages, FormattedMessage, useIntl } from 'react-intl';

import { Helmet } from 'react-helmet';

import GavelIcon from '@/material-icons/400-24px/gavel.svg?react';
import GroupIcon from '@/material-icons/400-24px/group.svg?react';
import HistoryIcon from '@/material-icons/400-24px/history.svg?react';
import KeyIcon from '@/material-icons/400-24px/key.svg?react';
import LogoutIcon from '@/material-icons/400-24px/logout.svg?react';
import SettingsIcon from '@/material-icons/400-24px/settings.svg?react';
import SwapIcon from '@/material-icons/400-24px/sync_alt.svg?react';
import { openModal } from 'mastodon/actions/modal';
import { Column } from 'mastodon/components/column';
import { Dashboard } from 'mastodon/components/dashboard';
import {
  KronkWheel,
  KronkWheelCentre,
  KronkWheelCentreGlyph,
} from 'mastodon/components/kronk_wheel';
import type { KronkWheelSpoke } from 'mastodon/components/kronk_wheel';
import { useKosmosPresence } from 'mastodon/features/kosmos/use_presence';
import { useIdentity } from 'mastodon/identity_context';
import { me } from 'mastodon/initial_state';
import { canManageReports, canViewAdminDashboard } from 'mastodon/permissions';
import { useAppDispatch, useAppSelector } from 'mastodon/store';

import { AroundBox, ComingUpBox, NudgesBox } from './dashboard_boxes';
import { KornerRows } from './korner_rows';

const messages = defineMessages({
  title: { id: 'me_hub.title', defaultMessage: 'Me' },
  // Shown in the space header when a signed-in account is available:
  // "@handle" reads more personally than the literal "Me" (Tal
  // 2026-08-11). Falls back to the generic `title` in the tab-title
  // + aria-label paths where the raw handle wouldn't add clarity.
  titleHandle: {
    id: 'me_hub.title_handle',
    defaultMessage: '@{handle}',
  },
  tagline: {
    id: 'me_hub.tagline',
    defaultMessage: 'Your Kronk, at a glance.',
  },
  yourProfile: {
    id: 'me_hub.your_profile',
    defaultMessage: 'Your profile',
  },
  timeline: { id: 'me_hub.timeline', defaultMessage: 'Timeline' },
  mates: { id: 'me_hub.mates', defaultMessage: 'Mates' },
  invite: { id: 'me_hub.invite', defaultMessage: 'Invite' },
  switchAccount: { id: 'me_hub.switch', defaultMessage: 'Switch' },
  signOut: { id: 'me_hub.sign_out', defaultMessage: 'Sign out' },
  settings: { id: 'me_hub.settings', defaultMessage: 'Settings' },
  kronk: { id: 'me_hub.kronk', defaultMessage: 'Kronk' },
  admin: { id: 'me_hub.admin', defaultMessage: 'Admin' },
});

// Spokes are built from the shared `KronkWheelSpoke` shape — the
// wheel primitive picks each spoke's semantic element (Link / a /
// button) from the props. Angle distribution + geometry live in
// `_kronk_wheel.scss`; nothing here needs to compute a bearing.

interface MeHubProps {
  // multiColumn / advancedInterface — kept for parity with other
  // top-level column components. Not consumed today.
  multiColumn?: boolean;
}

export const MeHub: React.FC<MeHubProps> = () => {
  const intl = useIntl();
  const dispatch = useAppDispatch();
  const myAccount = useAppSelector((state) =>
    me ? state.accounts.get(me) : undefined,
  );

  // Meta hubs are essentially empty stages with a wheel in the middle
  // — the Kosmos starfield IS the aesthetic backdrop. Bump the
  // brightness knob while /me is mounted; restore on unmount.
  useKosmosPresence();

  const username = myAccount?.username ?? '';
  const profilePath = username ? `/@${username}` : '/getting-started';
  const timelinePath = username ? `/@${username}/posts` : '/getting-started';
  const matesPath = username ? `/@${username}/mates` : '/getting-started';

  const openInvite = useCallback(() => {
    dispatch(openModal({ modalType: 'INVITE', modalProps: {} }));
  }, [dispatch]);
  const openSwitcher = useCallback(() => {
    dispatch(openModal({ modalType: 'ACCOUNT_SWITCHER', modalProps: {} }));
  }, [dispatch]);

  // Spokes clockwise from top. Every slot lives now — no `?`
  // placeholders. Angle distribution + rendering live in
  // `<KronkWheel>` (see `components/kronk_wheel.tsx`).
  // Admins and moderators get an Admin spoke into Mastodon's admin pages
  // (Rails-served): the dashboard for admins, reports for moderators.
  const { permissions } = useIdentity();
  const adminHref = canViewAdminDashboard(permissions)
    ? '/admin/dashboard'
    : canManageReports(permissions)
      ? '/admin/reports'
      : null;

  const spokes = useMemo<KronkWheelSpoke[]>(
    () => [
      {
        key: 'mates',
        label: intl.formatMessage(messages.mates),
        icon: GroupIcon,
        to: matesPath,
      },
      {
        key: 'settings',
        label: intl.formatMessage(messages.settings),
        icon: SettingsIcon,
        to: '/settings',
      },
      {
        key: 'switch',
        label: intl.formatMessage(messages.switchAccount),
        icon: SwapIcon,
        onClick: openSwitcher,
      },
      {
        key: 'signout',
        label: intl.formatMessage(messages.signOut),
        icon: LogoutIcon,
        href: '/auth/sign_out',
        method: 'delete',
      },
      {
        key: 'invite',
        label: intl.formatMessage(messages.invite),
        icon: KeyIcon,
        onClick: openInvite,
      },
      {
        key: 'kronk',
        label: intl.formatMessage(messages.kronk),
        glyph: 'Ж',
        href: '/kronk',
      },
      {
        key: 'timeline',
        label: intl.formatMessage(messages.timeline),
        icon: HistoryIcon,
        to: timelinePath,
      },
      ...(adminHref
        ? [
            {
              key: 'admin',
              label: intl.formatMessage(messages.admin),
              icon: GavelIcon,
              href: adminHref,
            },
          ]
        : []),
    ],
    [intl, matesPath, timelinePath, openInvite, openSwitcher, adminHref],
  );

  const title = intl.formatMessage(messages.title);
  // Fallback chain for the center glyph when no avatar loads:
  // display_name → username → literal 'K'. Coerce empties via the
  // trim + explicit-length check rather than `||` (ESLint prefers
  // `??`, but `??` doesn't fall through empty strings). Explicit
  // check makes the intent obvious.
  const trimmedName = myAccount?.display_name.trim() ?? '';
  const trimmedUser = myAccount?.username.trim() ?? '';
  const glyphSource =
    trimmedName.length > 0
      ? trimmedName
      : trimmedUser.length > 0
        ? trimmedUser
        : 'K';
  const displayGlyph = glyphSource.charAt(0).toUpperCase();

  return (
    <Column bindToDocument label={title}>
      <Helmet>
        <title>{title}</title>
        <meta name='robots' content='noindex' />
      </Helmet>

      <div className='me-hub me-dash' aria-label={title}>
        {/* Background is the global <KronkKosmos> ambient canvas
            (mounted at Frame level in features/ui/index.jsx) — the
            .me-hub background is transparent so that sky shows
            through. No per-view star field. */}

        {/* Space title. /me isn't a `/hub/<slug>` route so the
            manifest-driven <AutoSpaceHeader> doesn't fire; we hand-
            render one using the same `.space-header` classes +
            `data-frame-header` attribute so it inherits the shared
            styling and passes the Frame-parasite <h1> exception
            (Standard L11). */}
        <header className='space-header me-hub__title' data-frame-header=''>
          <h1 className='space-header__title'>
            {username ? (
              <FormattedMessage
                {...messages.titleHandle}
                values={{ handle: username }}
              />
            ) : (
              <FormattedMessage {...messages.title} />
            )}
          </h1>
          <p className='space-header__tagline'>
            <FormattedMessage {...messages.tagline} />
          </p>
        </header>

        {/* The dashboard (docs/spaces/profile.md, Me: the dashboard), on
            the shared `<Dashboard>`: your korners along the top, Nudges on
            the left, you in the middle with the wheel round you, what's
            around you on the right, what's coming up below. Your avatar
            opens your profile. */}
        <Dashboard
          top={<KornerRows />}
          left={<NudgesBox />}
          centre={
            <KronkWheel spokes={spokes} label={title}>
              <KronkWheelCentre
                to={profilePath}
                ariaLabel={intl.formatMessage(messages.yourProfile)}
              >
                {myAccount?.avatar ? (
                  <img
                    src={myAccount.avatar}
                    alt=''
                    aria-hidden
                    className='kronk-wheel__centre-avatar'
                  />
                ) : (
                  <KronkWheelCentreGlyph>{displayGlyph}</KronkWheelCentreGlyph>
                )}
              </KronkWheelCentre>
            </KronkWheel>
          }
          right={me ? <AroundBox myId={me} /> : undefined}
          bottom={<ComingUpBox />}
        />
      </div>
    </Column>
  );
};

// eslint-disable-next-line import/no-default-export -- async-components loader unwraps `.default`
export default MeHub;
