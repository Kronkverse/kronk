import { useEffect, useState } from 'react';

import { defineMessages, FormattedMessage, useIntl } from 'react-intl';

import { Link } from 'react-router-dom';

import ChatIcon from '@/material-icons/400-24px/chat.svg?react';
import GroupsIcon from '@/material-icons/400-24px/groups.svg?react';
import HomeIcon from '@/material-icons/400-24px/home.svg?react';
import HubIcon from '@/material-icons/400-24px/hub.svg?react';
import ListIcon from '@/material-icons/400-24px/list_alt.svg?react';
import PersonIcon from '@/material-icons/400-24px/person.svg?react';
import { apiGetNudgeConversation } from 'mastodon/api/nudges_conversations';
import type { FtdProject } from 'mastodon/api_types/freethedream';
import type { ApiNudgeMessageJSON } from 'mastodon/api_types/nudges_conversations';

import { projectPath, Section } from './shared';

// A projekt's own sidebar (Kommons "Dashboard", Tal, 2026-11-30: "The
// sidebar should mimic the sidebar of the korners of kronk … It'll be on
// the left hand side though, and lead to specific pages"): the korner
// rail's tiles, icon only and named on hover, up the left of the projekt's
// pages, on a phone too (Tal: "Same as seen on wide-screen, up the side").
// Only on the projekt's own pages, not a Komponent's.

export type ProjektPage =
  | 'dashboard'
  | 'komponents'
  | 'yours'
  | 'todo'
  | 'chat';

const messages = defineMessages({
  nav: { id: 'freethedream.nav.label', defaultMessage: 'Projekt' },
  dashboard: { id: 'freethedream.nav.dashboard', defaultMessage: 'Dashboard' },
  komponents: {
    id: 'freethedream.nav.komponents',
    defaultMessage: 'Komponents',
  },
  yours: { id: 'freethedream.nav.yours', defaultMessage: 'Yours' },
  todo: { id: 'freethedream.nav.todo', defaultMessage: 'To do' },
  krew: { id: 'freethedream.nav.krew', defaultMessage: 'Krew' },
  chat: { id: 'freethedream.nav.chat', defaultMessage: 'Chat' },
  recent: {
    id: 'freethedream.dashboard.messages',
    defaultMessage: 'Recent messages',
  },
  openChat: {
    id: 'freethedream.dashboard.open_chat',
    defaultMessage: 'Open the chat',
  },
});

const Tile: React.FC<{
  to: string;
  label: string;
  icon: React.FC<React.SVGProps<SVGSVGElement>>;
  active: boolean;
}> = ({ to, label, icon: Icon, active }) => (
  <Link
    to={to}
    className={`korner-sidebar__row${active ? ' korner-sidebar__row--active' : ''}`}
    data-name={label}
    aria-label={label}
    aria-current={active ? 'page' : undefined}
    title={label}
  >
    <span className='korner-sidebar__glyph' aria-hidden='true'>
      <Icon />
    </span>
  </Link>
);

export const ProjektFrame: React.FC<{
  project: FtdProject;
  // The page it's on, lit in the sidebar; null for one it doesn't list.
  here: ProjektPage | null;
  children: React.ReactNode;
}> = ({ project, here, children }) => {
  const intl = useIntl();
  const base = projectPath(project);
  const member = project.membership === 'member';
  const chat = member && project.spaces.includes('nudges');
  const label = (page: keyof typeof messages) =>
    intl.formatMessage(messages[page]);

  return (
    <div className='projekt-frame'>
      <nav className='projekt-frame__nav' aria-label={label('nav')}>
        <Tile
          to={base}
          label={label('dashboard')}
          icon={HomeIcon}
          active={here === 'dashboard'}
        />
        {project.sections.length > 0 || project.can.add ? (
          <Tile
            to={`${base}/komponents`}
            label={label('komponents')}
            icon={HubIcon}
            active={here === 'komponents'}
          />
        ) : null}
        {project.mine && (
          <Tile
            to={`${base}/yours`}
            label={label('yours')}
            icon={PersonIcon}
            active={here === 'yours'}
          />
        )}
        <Tile
          to={`${base}/needed`}
          label={label('todo')}
          icon={ListIcon}
          active={here === 'todo'}
        />
        {project.krew && (
          <Tile
            to={`/hub/krew/${project.krew.slug}`}
            label={label('krew')}
            icon={GroupsIcon}
            active={false}
          />
        )}
        {chat && (
          <Tile
            to={`${base}/chat`}
            label={label('chat')}
            icon={ChatIcon}
            active={here === 'chat'}
          />
        )}
      </nav>
      <div className='projekt-frame__page'>{children}</div>
    </div>
  );
};

// The chat's last few messages on the dashboard, opening the Chat page.
const SHOWN = 3;

export const RecentMessages: React.FC<{
  conversationId: string;
  project: FtdProject;
}> = ({ conversationId, project }) => {
  const intl = useIntl();
  const [recent, setRecent] = useState<ApiNudgeMessageJSON[]>([]);

  useEffect(() => {
    let cancelled = false;
    apiGetNudgeConversation(conversationId)
      .then((detail) => {
        if (cancelled) return undefined;
        const said = detail.stream.filter(
          (item): item is { kind: 'message' } & ApiNudgeMessageJSON =>
            item.kind === 'message' && !item.deleted && !!item.body,
        );
        setRecent(said.slice(-SHOWN));
        return undefined;
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [conversationId]);

  if (recent.length === 0) return null;
  return (
    <Section
      title={intl.formatMessage(messages.recent)}
      aside={
        <Link
          to={`${projectPath(project)}/chat`}
          className='freethedream__link'
        >
          <FormattedMessage {...messages.openChat} />
        </Link>
      }
    >
      <ul className='projekt-messages'>
        {recent.map((message) => (
          <li key={message.id} className='projekt-messages__row'>
            <span className='projekt-messages__who'>
              {message.author.display_name || message.author.username}
            </span>{' '}
            <span className='projekt-messages__body'>{message.body}</span>
          </li>
        ))}
      </ul>
    </Section>
  );
};
