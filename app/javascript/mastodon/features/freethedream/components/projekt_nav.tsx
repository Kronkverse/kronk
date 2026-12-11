import { defineMessages, useIntl } from 'react-intl';

import { Link } from 'react-router-dom';

import ChatIcon from '@/material-icons/400-24px/chat.svg?react';
import GroupsIcon from '@/material-icons/400-24px/groups.svg?react';
import HomeIcon from '@/material-icons/400-24px/home.svg?react';
import ListIcon from '@/material-icons/400-24px/list_alt.svg?react';
import PersonIcon from '@/material-icons/400-24px/person.svg?react';
import type { FtdProject } from 'mastodon/api_types/freethedream';

import { projectPath } from './shared';

// A projekt's own sidebar (Kommons "Dashboard", Tal, 2026-11-30: "The
// sidebar should mimic the sidebar of the korners of kronk … It'll be on
// the left hand side though, and lead to specific pages"): the korner
// rail's tiles, icon only and named on hover, up the left of the projekt's
// pages, on a phone too (Tal: "Same as seen on wide-screen, up the side").
// Only on the projekt's own pages, not a Komponent's.

export type ProjektPage = 'dashboard' | 'yours' | 'todo' | 'chat';

const messages = defineMessages({
  nav: { id: 'freethedream.nav.label', defaultMessage: 'Projekt' },
  dashboard: { id: 'freethedream.nav.dashboard', defaultMessage: 'Dashboard' },
  yours: { id: 'freethedream.nav.yours', defaultMessage: 'Yours' },
  todo: { id: 'freethedream.nav.todo', defaultMessage: 'To do' },
  krew: { id: 'freethedream.nav.krew', defaultMessage: 'Krew' },
  chat: { id: 'freethedream.nav.chat', defaultMessage: 'Chat' },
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
