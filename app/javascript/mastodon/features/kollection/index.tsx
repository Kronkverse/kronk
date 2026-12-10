import { useCallback, useEffect, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { useHistory } from 'react-router-dom';

import { apiGetKollectionApps } from 'mastodon/api/kollection';
import type { ApiKollectionAppJSON } from 'mastodon/api/kollection';
import { EmptyState } from 'mastodon/components/empty_state';
import { KornerShell } from 'mastodon/components/korner_shell';
import { LoadingState } from 'mastodon/components/loading_state';
import { SpaceCard, SpaceGrid } from 'mastodon/components/space_grid';

import { AppComposer } from './app_composer';
import { AppLetter } from './app_letter';

// /hub/kollection — Kollection (docs/spaces/kollection.md): every app
// linked to Kronk, A to Z, as a grid of cards. Each shows the app's
// tagline (or whether it signs in with Kronk) and whether you are connected,
// and its icon, or its first letter when it has none. Tapping a card opens
// the app's page (app_page.tsx), an app store style listing with Open and
// Get the app (decisions.md, 2026-11-24, tap opens the page). Add an app
// is in the Ж menu (the manifest's `compose:`, Tal, 2026-12-10) and goes
// to /hub/kollection/composer, which opens the composer over the list.
// The apps you are connected to are also on /hub/kollection/settings
// (settings.tsx).

const messages = defineMessages({
  title: { id: 'kollection.title', defaultMessage: 'Kollection' },
  loading: { id: 'kollection.loading', defaultMessage: 'Loading apps…' },
  error: {
    id: 'kollection.error',
    defaultMessage: "Couldn't load the apps. Try again?",
  },
  emptyTitle: {
    id: 'kollection.empty.title',
    defaultMessage: 'No apps linked yet.',
  },
  emptyBody: {
    id: 'kollection.empty.body',
    defaultMessage: 'Add one from the Ж menu.',
  },
  signsIn: {
    id: 'kollection.card.signs_in',
    defaultMessage: 'Sign in with Kronk',
  },
  link: { id: 'kollection.card.link', defaultMessage: 'A link' },
  connected: { id: 'kollection.card.connected', defaultMessage: 'Connected' },
  pulled: { id: 'kollection.card.pulled', defaultMessage: 'Pulled' },
});

const AppGrid: React.FC<{ reloadKey: number }> = ({ reloadKey }) => {
  const intl = useIntl();
  const [apps, setApps] = useState<ApiKollectionAppJSON[] | null>(null);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    let cancelled = false;
    apiGetKollectionApps()
      .then((rows) => {
        if (!cancelled) setApps(rows);
        return undefined;
      })
      .catch(() => {
        if (!cancelled) setFailed(true);
      });
    return () => {
      cancelled = true;
    };
  }, [reloadKey]);

  if (failed) return <EmptyState title={intl.formatMessage(messages.error)} />;
  if (apps === null)
    return <LoadingState label={intl.formatMessage(messages.loading)} />;
  if (apps.length === 0)
    return (
      <EmptyState
        title={intl.formatMessage(messages.emptyTitle)}
        body={intl.formatMessage(messages.emptyBody)}
      />
    );

  return (
    <SpaceGrid className='kollection__grid'>
      {apps.map((app) => (
        <SpaceCard
          key={app.id}
          to={`/hub/kollection/${app.slug}`}
          image={app.icon_url}
          placeholder={<AppLetter name={app.name} />}
          title={app.name}
          meta={
            app.tagline ||
            intl.formatMessage(app.signs_in ? messages.signsIn : messages.link)
          }
          tag={
            app.status === 'pulled'
              ? intl.formatMessage(messages.pulled)
              : app.connected
                ? intl.formatMessage(messages.connected)
                : undefined
          }
          tagKind={app.status === 'pulled' ? 'pulled' : undefined}
        />
      ))}
    </SpaceGrid>
  );
};

const Kollection: React.FC<{
  multiColumn?: boolean;
  autoOpenComposer?: boolean;
}> = ({ autoOpenComposer = false }) => {
  const intl = useIntl();
  const history = useHistory();
  const [reloadKey, setReloadKey] = useState(0);

  const handleCancel = useCallback(() => {
    history.push({ pathname: '/hub/kollection' });
  }, [history]);

  const handleSaved = useCallback(
    (app: ApiKollectionAppJSON) => {
      setReloadKey((key) => key + 1);
      history.push({ pathname: `/hub/kollection/${app.slug}` });
    },
    [history],
  );

  const renderAll = useCallback(
    () => <AppGrid reloadKey={reloadKey} />,
    [reloadKey],
  );

  return (
    <KornerShell
      slug='kollection'
      label={intl.formatMessage(messages.title)}
      className='scrollable kollection'
      defaultView='all'
      views={{ all: renderAll }}
    >
      {autoOpenComposer && (
        <AppComposer onCancel={handleCancel} onSaved={handleSaved} />
      )}
    </KornerShell>
  );
};

// eslint-disable-next-line import/no-default-export
export default Kollection;
