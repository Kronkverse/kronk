import { useCallback } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { Helmet } from 'react-helmet';
import { Redirect, Route, Switch, useHistory } from 'react-router-dom';
import type { RouteComponentProps } from 'react-router-dom';

import type { FtdProject } from 'mastodon/api_types/freethedream';
import { KornerShell } from 'mastodon/components/korner_shell';
import { Stage } from 'mastodon/components/stage';
import { useKonnectReturn } from 'mastodon/hooks/useKonnectReturn';

import { ItemPage } from './components/item_page';
import { ProjectComposer } from './components/project_composer';
import { ProjectPage } from './components/project_page';
import { ProjektList } from './components/projekt_list';
import { ProjektSubPageRoute } from './components/projekt_pages';
import type { ProjektSubPage } from './components/projekt_pages';
import { projectPath } from './components/shared';
import { WorkPage } from './components/work_page';

// Projekts (FreeTheDream in the code): a self-organising system for
// bringing things to life together (docs/spaces/freethedream.md). A
// projekt is its own thing, in its own korner (Tal, 2026-12-12): it may
// belong to a Krew, but its pages are here, not under the Krew. From
// 2026-10-30 to 2026-12-12 they sat under their Krew (/hub/krew/:krew/p/:id),
// which put you in Krews on the way to one; those addresses forward here.
// An emergence is a top-level project in the code; its gangs are the
// projects under it.
//
//   /hub/freethedream            every projekt you can see (/mine: yours)
//   /hub/freethedream/composer   seed one, over that list
//   /hub/freethedream/p/:id      a projekt's page (a gang's, a fractal's)
//   /hub/freethedream/p/:id/yours, /chat
//                                go to its page, which holds both
//                                (projekt_pages.tsx); /komponents goes to
//                                the wheel
//   /hub/freethedream/p/:id/:list
//                                one list of its work (needed, bring,
//                                actualise, offers; gear, jobs and ideas
//                                redirect)
//   /hub/freethedream/i/:id      something to bring, to actualise, or on
//                                offer
//
// /hub/krew/:krew/p/…, /hub/krew/:krew/i/… and /hub/krew/composer/projekt
// (features/ui) come here and forward, keeping the query (`?konnect=`
// says which Krew a new one starts in). :id goes to p/:id; anything else
// goes to the list.

const messages = defineMessages({
  title: { id: 'freethedream.title', defaultMessage: 'Projekts' },
});

const SUB_PAGES: ProjektSubPage[] = ['yours', 'chat'];

// The manifest's views, in its order (the first is the default).
const views = {
  all: () => <ProjektList scope='all' />,
  mine: () => <ProjektList scope='mine' />,
};

// An address from when projekts lived under their Krew: the same place
// here, query and all.
const fromKrew = ({ location }: RouteComponentProps) => (
  <Redirect
    to={{
      ...location,
      pathname: location.pathname.startsWith('/hub/krew/composer/')
        ? '/hub/freethedream/composer'
        : location.pathname.replace(
            /^\/hub\/krew\/[^/]+\//,
            '/hub/freethedream/',
          ),
    }}
  />
);

// New projekt, over the list it will join.
const ProjektComposerRoute: React.FC = () => {
  const history = useHistory();
  const returnToSource = useKonnectReturn();
  const handleCancel = useCallback(() => {
    if (returnToSource('/hub/freethedream')) return;
    history.replace('/hub/freethedream');
  }, [history, returnToSource]);
  const handleSaved = useCallback(
    (project: FtdProject) => {
      history.replace(projectPath(project));
    },
    [history],
  );
  return <ProjectComposer onCancel={handleCancel} onSaved={handleSaved} />;
};

const FreeTheDream: React.FC<{ multiColumn?: boolean }> = () => {
  const intl = useIntl();
  const title = intl.formatMessage(messages.title);

  const detail = (page: React.ReactNode) => (
    <Stage label={title}>
      <div className='freethedream'>{page}</div>
    </Stage>
  );

  return (
    <>
      <Helmet>
        <title>{title}</title>
      </Helmet>
      <Switch>
        <Redirect
          exact
          from='/hub/freethedream/p/:id/audit'
          to='/hub/freethedream/p/:id'
        />
        <Redirect
          exact
          from='/hub/freethedream/p/:id/kontribute'
          to='/hub/freethedream/p/:id'
        />
        <Redirect
          exact
          from='/hub/freethedream/:id(\d+)'
          to='/hub/freethedream/p/:id'
        />
        <Redirect
          exact
          from='/hub/freethedream/p/:id/komponents'
          to='/hub/freethedream/p/:id'
        />
        <Route
          path={['/hub/krew/composer/projekt', '/hub/krew/:krew/:kind(p|i)']}
          render={fromKrew}
        />
        <Route
          path={[
            '/hub/freethedream',
            '/hub/freethedream/all',
            '/hub/freethedream/mine',
            '/hub/freethedream/composer',
          ]}
          exact
        >
          <KornerShell
            slug='freethedream'
            label={title}
            className='scrollable freethedream'
            defaultView='all'
            views={views}
          />
          <Route path='/hub/freethedream/composer' exact>
            <ProjektComposerRoute />
          </Route>
        </Route>
        <Route path='/hub/freethedream/p/:id' exact>
          {detail(<ProjectPage />)}
        </Route>
        {SUB_PAGES.map((page) => (
          <Route key={page} path={`/hub/freethedream/p/:id/${page}`} exact>
            {detail(<ProjektSubPageRoute />)}
          </Route>
        ))}
        <Route path='/hub/freethedream/p/:id/:list' exact>
          {detail(<WorkPage />)}
        </Route>
        <Route path='/hub/freethedream/i/:id' exact>
          {detail(<ItemPage />)}
        </Route>
        <Redirect to='/hub/freethedream' />
      </Switch>
    </>
  );
};

// eslint-disable-next-line import/no-default-export
export default FreeTheDream;
