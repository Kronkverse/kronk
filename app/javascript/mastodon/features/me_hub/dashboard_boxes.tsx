import { useState } from 'react';

import { defineMessages, FormattedDate, useIntl } from 'react-intl';

import {
  DashboardBox,
  DashboardRow,
  useDashboardLoad,
} from 'mastodon/components/dashboard';
import { kornerIcon } from 'mastodon/hooks/useKornerIcon';

import type {
  AroundSnapshot,
  ComingUpSnapshot,
  NudgesSnapshot,
} from './dashboard_data';
import { loadAround, loadComingUp, loadNudges } from './dashboard_data';

// The Me dashboard's three boxes (docs/spaces/profile.md, Me: the
// dashboard). A glance, not a second inbox: each row opens the thing in its
// own space, and nothing is answered here.
//
//   Nudges        — left: Notifications, then your latest chats
//   Around you now — right: Mates' Moments, Huddles with people in them,
//                    Mates sharing where they are with you
//   Coming up     — bottom: events you're Going to, Mate requests, Roses
//                    to send back

const messages = defineMessages({
  nudges: { id: 'me_hub.box.nudges', defaultMessage: 'Nudges' },
  notifications: {
    id: 'me_hub.box.notifications',
    defaultMessage:
      '{count, plural, one {# new notification} other {# new notifications}}',
  },
  noNudges: { id: 'me_hub.box.no_nudges', defaultMessage: 'All quiet.' },
  around: { id: 'me_hub.box.around', defaultMessage: 'Around you now' },
  moment: { id: 'me_hub.box.moment', defaultMessage: 'A Moment' },
  huddle: {
    id: 'me_hub.box.huddle',
    defaultMessage:
      '{count, plural, one {# in the Huddle} other {# in the Huddle}}',
  },
  room: {
    id: 'me_hub.box.room',
    defaultMessage: '{count, plural, one {# here} other {# here}}',
  },
  live: { id: 'me_hub.box.live', defaultMessage: 'Sharing where they are' },
  noAround: {
    id: 'me_hub.box.no_around',
    defaultMessage: 'Nothing live right now.',
  },
  comingUp: { id: 'me_hub.box.coming_up', defaultMessage: 'Coming up' },
  requests: {
    id: 'me_hub.box.requests',
    defaultMessage:
      '{count, plural, one {# Mate request} other {# Mate requests}}',
  },
  roseBack: { id: 'me_hub.box.rose_back', defaultMessage: 'Sent you a Rose' },
  noComingUp: {
    id: 'me_hub.box.no_coming_up',
    defaultMessage: 'Nothing waiting on you.',
  },
});

export const NudgesBox: React.FC = () => {
  const intl = useIntl();
  const data: NudgesSnapshot | null = useDashboardLoad(loadNudges);
  return (
    <DashboardBox
      title={intl.formatMessage(messages.nudges)}
      to='/nudges'
      empty={intl.formatMessage(messages.noNudges)}
    >
      {[
        data && data.unseen > 0 && (
          <DashboardRow
            key='notifications'
            to='/nudges'
            icon={kornerIcon('nudges')}
            iconId='nudges'
            title={intl.formatMessage(messages.notifications, {
              count: data.unseen,
            })}
          />
        ),
        ...(data?.chats ?? []).map((chat) => (
          <DashboardRow
            key={chat.id}
            to={`/nudges/${chat.id}`}
            image={chat.other_account?.avatar}
            icon={kornerIcon('krew')}
            iconId='krew'
            title={
              chat.other_account
                ? chat.other_account.display_name || chat.other_account.username
                : chat.krew?.name
            }
            line={chat.preview}
          />
        )),
      ]}
    </DashboardBox>
  );
};

export const AroundBox: React.FC<{ myId: string }> = ({ myId }) => {
  const intl = useIntl();
  const [load] = useState(() => () => loadAround(myId));
  const data: AroundSnapshot | null = useDashboardLoad(load);
  return (
    <DashboardBox
      title={intl.formatMessage(messages.around)}
      to='/hub/moments'
      empty={intl.formatMessage(messages.noAround)}
    >
      {[
        ...(data?.moments ?? []).map((m) => (
          <DashboardRow
            key={`m${m.id}`}
            to='/hub/moments'
            image={m.account.avatar}
            title={m.account.display_name || m.account.username}
            line={m.caption ?? intl.formatMessage(messages.moment)}
          />
        )),
        data && data.huddle > 0 && (
          <DashboardRow
            key='huddle'
            to='/hub/huddle'
            icon={kornerIcon('huddle')}
            iconId='huddle'
            title={intl.formatMessage(messages.huddle, { count: data.huddle })}
          />
        ),
        ...(data?.rooms ?? []).map((r) => (
          <DashboardRow
            key={`r${r.id}`}
            to='/hub/huddle'
            icon={kornerIcon('huddle')}
            iconId='huddle'
            title={r.name}
            line={intl.formatMessage(messages.room, { count: r.occupancy })}
          />
        )),
        ...(data?.live ?? []).map((l) => (
          <DashboardRow
            key={`l${l.id}`}
            to='/hub/map'
            image={l.avatar}
            title={l.name}
            line={intl.formatMessage(messages.live)}
          />
        )),
      ]}
    </DashboardBox>
  );
};

export const ComingUpBox: React.FC = () => {
  const intl = useIntl();
  const data: ComingUpSnapshot | null = useDashboardLoad(loadComingUp);
  return (
    <DashboardBox
      title={intl.formatMessage(messages.comingUp)}
      to='/hub/kalendar'
      empty={intl.formatMessage(messages.noComingUp)}
    >
      {[
        ...(data?.events ?? []).map((e) => (
          <DashboardRow
            key={`e${e.id}`}
            to={`/hub/kalendar/${e.id}`}
            icon={kornerIcon('kalendar')}
            iconId='kalendar'
            title={e.title}
            line={
              <FormattedDate
                value={e.start_time}
                weekday='short'
                day='numeric'
                month='short'
                hour='numeric'
                minute='2-digit'
              />
            }
          />
        )),
        data && data.requests.length > 0 && (
          <DashboardRow
            key='requests'
            to='/mate_requests'
            image={data.requests[0]?.avatar}
            title={intl.formatMessage(messages.requests, {
              count: data.requests.length,
            })}
          />
        ),
        ...(data?.rosesBack ?? []).map((a) => (
          <DashboardRow
            key={`rose${a.id}`}
            to={`/@${a.acct}`}
            image={a.avatar}
            title={a.display_name || a.username}
            line={intl.formatMessage(messages.roseBack)}
          />
        )),
      ]}
    </DashboardBox>
  );
};
