import { useCallback } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { apiRequestGet } from 'mastodon/api';
import type { ApiSpaceKuddleJSON } from 'mastodon/api/huddle_spaces';
import type { ApiKrewActivityJSON } from 'mastodon/api/krew';
import { apiListHomeKuestions } from 'mastodon/api/kuestions';
import type { ApiKuestionJSON } from 'mastodon/api_types/kuestions';
import {
  DashboardBox,
  DashboardRow,
  useDashboardLoad,
} from 'mastodon/components/dashboard';
import { kornerIcon } from 'mastodon/hooks/useKornerIcon';

// A Krew's dashboard boxes (docs/spaces/krew.md, The dashboard), on the
// shared `<Dashboard>` as Me's are:
//
//   What's new     — left: the chat's unread lines, then the latest few
//                    things done in the Krew (`Kronk::KrewActivity`)
//   Happening now  — right: the Krew's Kuddles with people in them
//   Coming up      — bottom: its next events, and its Kuestions you
//                    haven't answered
//
// A glance: each row opens the thing in its own space or section.

const messages = defineMessages({
  news: { id: 'krew.dashboard.news', defaultMessage: 'What’s new' },
  noNews: { id: 'krew.dashboard.no_news', defaultMessage: 'Nothing new.' },
  unread: {
    id: 'krew.dashboard.unread',
    defaultMessage:
      '{count, plural, one {# new in the chat} other {# new in the chat}}',
  },
  photos: {
    id: 'krew.dashboard.photos',
    defaultMessage:
      '{count, plural, one {Added a photo to {album}} other {Added # photos to {album}}}',
  },
  event: { id: 'krew.dashboard.event', defaultMessage: 'Made {event}' },
  post: { id: 'krew.dashboard.post', defaultMessage: 'Posted to the Krew' },
  joined: { id: 'krew.dashboard.joined', defaultMessage: 'Joined' },
  now: { id: 'krew.dashboard.now', defaultMessage: 'Happening now' },
  inKuddle: {
    id: 'krew.dashboard.in_kuddle',
    defaultMessage: '{count, plural, one {# here} other {# here}}',
  },
  noNow: {
    id: 'krew.dashboard.no_now',
    defaultMessage: 'Nobody in a Kuddle right now.',
  },
  comingUp: { id: 'krew.dashboard.coming_up', defaultMessage: 'Coming up' },
  noComingUp: {
    id: 'krew.dashboard.no_coming_up',
    defaultMessage: 'Nothing planned yet.',
  },
  toAnswer: {
    id: 'krew.dashboard.to_answer',
    defaultMessage: 'A Kuestion for you',
  },
});

export const KrewNewsBox: React.FC<{
  activity: ApiKrewActivityJSON | null;
  chatOn: boolean;
  chatTo: string;
}> = ({ activity, chatOn, chatTo }) => {
  const intl = useIntl();
  return (
    <DashboardBox
      title={intl.formatMessage(messages.news)}
      empty={intl.formatMessage(messages.noNews)}
    >
      {[
        chatOn && activity && activity.chat.unread > 0 && (
          <DashboardRow
            key='chat'
            to={chatTo}
            icon={kornerIcon('nudges')}
            iconId='nudges'
            title={intl.formatMessage(messages.unread, {
              count: activity.chat.unread,
            })}
          />
        ),
        ...(activity?.lines ?? []).map((line) => {
          const who = line.account.display_name || line.account.username;
          const key = `${line.kind}${line.at}${line.account.id}`;
          if (line.kind === 'photos' && line.album)
            return (
              <DashboardRow
                key={key}
                to={`/hub/albutts/albums/${line.album.slug ?? line.album.id}`}
                image={line.account.avatar}
                title={who}
                line={intl.formatMessage(messages.photos, {
                  count: line.count ?? 1,
                  album: line.album.title,
                })}
              />
            );
          if (line.kind === 'event' && line.event)
            return (
              <DashboardRow
                key={key}
                to={`/hub/kalendar/${line.event.slug ?? line.event.id}`}
                image={line.account.avatar}
                title={who}
                line={intl.formatMessage(messages.event, {
                  event: line.event.title,
                })}
              />
            );
          if (line.kind === 'post' && line.status_id)
            return (
              <DashboardRow
                key={key}
                to={`/@${line.account.acct}/${line.status_id}`}
                image={line.account.avatar}
                title={who}
                line={intl.formatMessage(messages.post)}
              />
            );
          return (
            <DashboardRow
              key={key}
              to={`/@${line.account.acct}`}
              image={line.account.avatar}
              title={who}
              line={intl.formatMessage(messages.joined)}
            />
          );
        }),
      ]}
    </DashboardBox>
  );
};

export const KrewNowBox: React.FC<{ kuddles: ApiSpaceKuddleJSON[] }> = ({
  kuddles,
}) => {
  const intl = useIntl();
  return (
    <DashboardBox
      title={intl.formatMessage(messages.now)}
      empty={intl.formatMessage(messages.noNow)}
    >
      {kuddles
        .filter((k) => k.occupancy > 0)
        .map((k) => (
          <DashboardRow
            key={k.id}
            to={
              k.space?.kind === 'freethedream'
                ? `/hub/freethedream/p/${k.space.id}`
                : `/hub/huddle/kuddle/${k.id}`
            }
            icon={kornerIcon('huddle')}
            iconId='huddle'
            title={k.space?.name ?? k.name}
            line={intl.formatMessage(messages.inKuddle, {
              count: k.occupancy,
            })}
          />
        ))}
    </DashboardBox>
  );
};

interface KrewEvent {
  id: string;
  slug: string | null;
  title: string;
  start_time: string;
  image_url: string | null;
}

export const KrewComingUpBox: React.FC<{
  krewId: string;
  kuestionsOn: boolean;
}> = ({ krewId, kuestionsOn }) => {
  const intl = useIntl();
  const loadEvents = useCallback(
    () => apiRequestGet<KrewEvent[]>('v1/events', { krew_id: krewId }),
    [krewId],
  );
  const loadKuestions = useCallback(
    () =>
      kuestionsOn
        ? apiListHomeKuestions({ kind: 'krew', id: krewId })
        : Promise.resolve<ApiKuestionJSON[]>([]),
    [krewId, kuestionsOn],
  );
  const events = useDashboardLoad(loadEvents);
  const kuestions = useDashboardLoad(loadKuestions);
  return (
    <DashboardBox
      title={intl.formatMessage(messages.comingUp)}
      empty={intl.formatMessage(messages.noComingUp)}
    >
      {[
        ...(events ?? []).slice(0, 4).map((event) => (
          <DashboardRow
            key={`e${event.id}`}
            to={`/hub/kalendar/${event.slug ?? event.id}`}
            image={event.image_url}
            icon={kornerIcon('kalendar')}
            iconId='kalendar'
            title={event.title}
            line={intl.formatDate(event.start_time, {
              weekday: 'short',
              day: 'numeric',
              month: 'short',
              hour: 'numeric',
              minute: '2-digit',
            })}
          />
        )),
        ...(kuestions ?? [])
          .filter((k) => !k.has_answered && !k.asked_by_me)
          .slice(0, 3)
          .map((k) => (
            <DashboardRow
              key={`k${k.id}`}
              to={`/hub/kuestions/${k.id}`}
              icon={kornerIcon('kuestions')}
              iconId='kuestions'
              title={k.title}
              line={intl.formatMessage(messages.toAnswer)}
            />
          )),
      ]}
    </DashboardBox>
  );
};
