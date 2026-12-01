import { useCallback, useEffect, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { Redirect, useParams } from 'react-router-dom';

import { apiFtdChat, apiFtdProject } from 'mastodon/api/freethedream';
import type { FtdProject } from 'mastodon/api_types/freethedream';
import { KornerDetail } from 'mastodon/components/korner_detail';
import { useSpaceBack } from 'mastodon/components/space_back';
import { KrewChat } from 'mastodon/features/krew/krew_chat';
import { useNamedLink } from 'mastodon/hooks/useNamedLink';

import { Yours } from './overview';
import { ProjektFrame } from './projekt_nav';
import type { ProjektPage } from './projekt_nav';
import { Loading, projectPath, useKrewAddress, useLoaded } from './shared';

// A projekt's pages beside its wheel and dashboard, one each in its
// sidebar (Kommons "Dashboard", Tal, 2026-11-30): what's yours in it, and
// its chat. The wheel had a page of its own for a day; it leads the
// projekt's page again (Tal, 2026-12-01).

export type ProjektSubPage = Extract<ProjektPage, 'yours' | 'chat'>;

const messages = defineMessages({
  yours: { id: 'freethedream.nav.yours', defaultMessage: 'Yours' },
  chat: { id: 'freethedream.nav.chat', defaultMessage: 'Chat' },
});

export const ProjektSubPageRoute: React.FC<{ page: ProjektSubPage }> = ({
  page,
}) => {
  const { id } = useParams<{ id: string }>();
  const { data: project, failed } = useLoaded(id, () => apiFtdProject(id));
  useNamedLink(id, project?.slug);

  if (!project) return <Loading failed={failed} />;
  // Only a projekt has these; a Komponent's address goes to its page.
  if (!project.top) return <Redirect to={projectPath(project)} />;
  return <SubPage project={project} page={page} />;
};

const SubPage: React.FC<{
  project: FtdProject;
  page: ProjektSubPage;
}> = ({ project, page }) => {
  const intl = useIntl();
  useKrewAddress(project.krew?.slug);
  useSpaceBack({ href: projectPath(project), label: project.title });

  return (
    <ProjektFrame project={project} here={page}>
      <KornerDetail
        className='freethedream-detail'
        title={intl.formatMessage(messages[page])}
      >
        {page === 'yours' && <Yours project={project} />}
        {page === 'chat' && <Chat project={project} />}
      </KornerDetail>
    </ProjektFrame>
  );
};

// Its Nudges group chat, read and written here (Tal, 2026-11-09).
const Chat: React.FC<{ project: FtdProject }> = ({ project }) => {
  const [chat, setChat] = useState<string | null>(null);
  const on =
    project.membership === 'member' && project.spaces.includes('nudges');
  useEffect(() => {
    if (!on) return undefined;
    let cancelled = false;
    apiFtdChat(project.id)
      .then((next) => {
        if (!cancelled) setChat(next.conversation_id);
        return undefined;
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [on, project.id]);
  const handleRead = useCallback(() => undefined, []);

  if (!on) return <Redirect to={projectPath(project)} />;
  if (!chat) return null;
  return <KrewChat conversationId={chat} onRead={handleRead} />;
};
