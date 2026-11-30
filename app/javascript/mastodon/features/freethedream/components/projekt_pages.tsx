import { useCallback, useEffect, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { Redirect, useParams } from 'react-router-dom';

import { apiFtdChat, apiFtdProject } from 'mastodon/api/freethedream';
import type { FtdProject } from 'mastodon/api_types/freethedream';
import { KornerDetail } from 'mastodon/components/korner_detail';
import { useSpaceBack } from 'mastodon/components/space_back';
import { KrewChat } from 'mastodon/features/krew/krew_chat';
import { useNamedLink } from 'mastodon/hooks/useNamedLink';

import { act } from './act';
import { Yours } from './overview';
import { ProjectComposer } from './project_composer';
import { ProjektFrame } from './projekt_nav';
import type { ProjektPage } from './projekt_nav';
import { Loading, projectPath, useKrewAddress, useLoaded } from './shared';
import { Wheel } from './wheel';

// A projekt's pages beside its dashboard, one each in its sidebar (Kommons
// "Dashboard", Tal, 2026-11-30): its Komponents (the wheel, which led the
// projekt's page from 2026-11-26), what's yours in it, and its chat.

export type ProjektSubPage = Extract<
  ProjektPage,
  'komponents' | 'yours' | 'chat'
>;

const messages = defineMessages({
  komponents: {
    id: 'freethedream.nav.komponents',
    defaultMessage: 'Komponents',
  },
  yours: { id: 'freethedream.nav.yours', defaultMessage: 'Yours' },
  chat: { id: 'freethedream.nav.chat', defaultMessage: 'Chat' },
  addGroup: {
    id: 'freethedream.coalesce_gang',
    defaultMessage: '+ Add a Komponent',
  },
});

export const ProjektSubPageRoute: React.FC<{ page: ProjektSubPage }> = ({
  page,
}) => {
  const { id } = useParams<{ id: string }>();
  const { data: project, failed, set } = useLoaded(id, () => apiFtdProject(id));
  useNamedLink(id, project?.slug);

  if (!project) return <Loading failed={failed} />;
  // Only a projekt has these; a Komponent's address goes to its page.
  if (!project.top) return <Redirect to={projectPath(project)} />;
  return <SubPage project={project} page={page} onChange={set} />;
};

const SubPage: React.FC<{
  project: FtdProject;
  page: ProjektSubPage;
  onChange: (p: FtdProject) => void;
}> = ({ project, page, onChange }) => {
  const intl = useIntl();
  useKrewAddress(project.krew?.slug);
  useSpaceBack({ href: projectPath(project), label: project.title });

  return (
    <ProjektFrame project={project} here={page}>
      <KornerDetail
        className='freethedream-detail'
        title={intl.formatMessage(messages[page])}
      >
        {page === 'komponents' && (
          <Komponents project={project} onChange={onChange} />
        )}
        {page === 'yours' && <Yours project={project} />}
        {page === 'chat' && <Chat project={project} />}
      </KornerDetail>
    </ProjektFrame>
  );
};

// The wheel (Tal, 2026-11-26): the Komponents you have a hand in first,
// tagged with any talk you haven't seen in them; + Add a Komponent under it.
const Komponents: React.FC<{
  project: FtdProject;
  onChange: (p: FtdProject) => void;
}> = ({ project, onChange }) => {
  const intl = useIntl();
  const [adding, setAdding] = useState(false);
  const open = useCallback(() => {
    setAdding(true);
  }, []);
  const close = useCallback(() => {
    setAdding(false);
  }, []);
  // You stay here, ready to add the next one.
  const handleSaved = useCallback(() => {
    setAdding(false);
    void act(apiFtdProject(project.id).then(onChange));
  }, [project.id, onChange]);

  const mineById = new Map(project.mine?.groups.map((g) => [g.id, g]));
  const groups = [
    ...project.sections.filter((g) => mineById.has(g.id)),
    ...project.sections.filter((g) => !mineById.has(g.id)),
  ].map((g) => mineById.get(g.id) ?? g);

  return (
    <>
      {groups.length > 0 && <Wheel title={project.title} spokes={groups} />}
      {project.can.add && (
        <div className='freethedream-wheel-add'>
          <button
            type='button'
            className='freethedream__button freethedream__button--quiet'
            onClick={open}
          >
            {intl.formatMessage(messages.addGroup)}
          </button>
        </div>
      )}
      {adding && (
        <ProjectComposer
          parent={project}
          onCancel={close}
          onSaved={handleSaved}
        />
      )}
    </>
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
