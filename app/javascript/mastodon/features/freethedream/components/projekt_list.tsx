import { useEffect, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { apiFtdProjects } from 'mastodon/api/freethedream';
import type { FtdProjectSummary } from 'mastodon/api_types/freethedream';
import { EmptyState } from 'mastodon/components/empty_state';
import { Icon } from 'mastodon/components/icon';
import { LoadingState } from 'mastodon/components/loading_state';
import { SpaceCard, SpaceGrid } from 'mastodon/components/space_grid';
import { useKornerIcon } from 'mastodon/hooks/useKornerIcon';

import { projectPath } from './shared';

// /hub/freethedream and /mine: every projekt you can see, across your
// Krews, or the ones you're in (Kommons "Projekts in Hub", Tal,
// 2026-12-09). Each card opens the projekt under its Krew. The server
// lists only what the viewer could open (projects#index), and a projekt is
// still seeded from its Krew.

const messages = defineMessages({
  loading: { id: 'freethedream.list.loading', defaultMessage: 'Loading…' },
  error: {
    id: 'freethedream.list.error',
    defaultMessage: "Couldn't load the projekts. Try again?",
  },
  emptyAll: {
    id: 'freethedream.list.empty_all',
    defaultMessage: 'No projekts yet.',
  },
  emptyMine: {
    id: 'freethedream.list.empty_mine',
    defaultMessage: "You're not in any projekts yet.",
  },
  emptyBody: {
    id: 'freethedream.list.empty_body',
    defaultMessage: 'Seed one from one of your Krews.',
  },
  done: { id: 'freethedream.list.done', defaultMessage: 'Done' },
});

// Finished: marked done, or its end date has gone by (Kommons "Projekts
// finished", Tal 2026-12-18: "just grey them out for now").
const today = () => {
  const d = new Date();
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
};

const finished = (p: FtdProjectSummary, day: string) =>
  p.done || (!!p.ends_on && p.ends_on < day);

export const ProjektList: React.FC<{ scope: 'all' | 'mine' }> = ({ scope }) => {
  const intl = useIntl();
  const projektGlyph = useKornerIcon('freethedream');
  const [projekts, setProjekts] = useState<FtdProjectSummary[] | null>(null);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    let cancelled = false;
    setProjekts(null);
    setFailed(false);
    apiFtdProjects(scope)
      .then((rows) => {
        if (!cancelled) setProjekts(rows);
        return undefined;
      })
      .catch(() => {
        if (!cancelled) setFailed(true);
      });
    return () => {
      cancelled = true;
    };
  }, [scope]);

  if (failed) return <EmptyState title={intl.formatMessage(messages.error)} />;
  if (projekts === null)
    return <LoadingState label={intl.formatMessage(messages.loading)} />;
  if (projekts.length === 0)
    return (
      <EmptyState
        title={intl.formatMessage(
          scope === 'mine' ? messages.emptyMine : messages.emptyAll,
        )}
        body={intl.formatMessage(messages.emptyBody)}
      />
    );

  const day = today();

  return (
    <SpaceGrid>
      {projekts.map((p) => (
        <SpaceCard
          key={p.id}
          to={projectPath(p)}
          image={p.image_url}
          placeholder={<Icon id='korner-freethedream' icon={projektGlyph} />}
          title={p.title}
          meta={p.done ? intl.formatMessage(messages.done) : undefined}
          tone={finished(p, day) ? 'past' : undefined}
        />
      ))}
    </SpaceGrid>
  );
};
