import { Redirect, useParams } from 'react-router-dom';

import { apiFtdProject } from 'mastodon/api/freethedream';
import { useNamedLink } from 'mastodon/hooks/useNamedLink';

import { Loading, projectPath, useLoaded } from './shared';

// A projekt's Yours and Chat had pages of their own in its sidebar
// (2026-11-30 to 2026-12-11). Both are on its page now, and the sidebar is
// gone (Kommons "Wide screen", Tal), so their addresses go there.

export type ProjektSubPage = 'yours' | 'chat';

export const ProjektSubPageRoute: React.FC = () => {
  const { id } = useParams<{ id: string }>();
  const { data: project, failed } = useLoaded(id, () => apiFtdProject(id));
  useNamedLink(id, project?.slug);

  if (!project) return <Loading failed={failed} />;
  return <Redirect to={projectPath(project)} />;
};
