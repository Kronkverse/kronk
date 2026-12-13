import { useCallback, useEffect, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { useHistory } from 'react-router-dom';

import { apiListLibraryBooks } from 'mastodon/api/library';
import type {
  ApiLibraryBookJSON,
  ApiLibraryReflectionJSON,
  LibraryScope,
} from 'mastodon/api/library';
import { EmptyState } from 'mastodon/components/empty_state';
import { KornerShell } from 'mastodon/components/korner_shell';
import { LoadingState } from 'mastodon/components/loading_state';
import { PeopleRow } from 'mastodon/components/people_row';
import { SpaceCard, SpaceGrid } from 'mastodon/components/space_grid';

import { ReflectionComposer } from './reflection_composer';

// /hub/library — the Library (docs/spaces/library.md): every book you can
// see, as a grid of covers. Three faces, matching `views:` in
// config/korners/library.yaml: all, mine and Mates'. A book with no photo
// you can see shows its title as its cover. Add a book (the Ж menu, the
// manifest's `compose:`) goes to /hub/library/composer, which opens the
// composer over the grid. A book's own page is book_page.tsx.

const messages = defineMessages({
  title: { id: 'library.title', defaultMessage: 'Library' },
  loading: { id: 'library.loading', defaultMessage: 'Loading books…' },
  error: {
    id: 'library.error',
    defaultMessage: "Couldn't load the books. Try again?",
  },
  emptyAll: {
    id: 'library.empty.all',
    defaultMessage: 'No books yet.',
  },
  emptyMine: {
    id: 'library.empty.mine',
    defaultMessage: "You haven't added a book yet.",
  },
  emptyMates: {
    id: 'library.empty.mates',
    defaultMessage: "None of your Mates' books are here yet.",
  },
  emptyBody: {
    id: 'library.empty.body',
    defaultMessage: 'Add one from the Ж menu.',
  },
});

const EMPTY = {
  all: messages.emptyAll,
  mine: messages.emptyMine,
  mates: messages.emptyMates,
};

const BookGrid: React.FC<{ scope: LibraryScope }> = ({ scope }) => {
  const intl = useIntl();
  const [books, setBooks] = useState<ApiLibraryBookJSON[] | null>(null);
  const [failed, setFailed] = useState(false);

  useEffect(() => {
    let cancelled = false;
    setBooks(null);
    setFailed(false);
    apiListLibraryBooks(scope)
      .then((rows) => {
        if (!cancelled) setBooks(rows);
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
  if (books === null)
    return <LoadingState label={intl.formatMessage(messages.loading)} />;
  if (books.length === 0)
    return (
      <EmptyState
        title={intl.formatMessage(EMPTY[scope])}
        body={intl.formatMessage(messages.emptyBody)}
      />
    );

  return (
    <SpaceGrid className='library__grid'>
      {books.map((book) => (
        <SpaceCard
          key={book.id}
          to={`/hub/library/${book.slug}`}
          image={book.cover_url}
          placeholder={<span className='library__spine'>{book.title}</span>}
          title={book.title}
          meta={book.author}
          // Who reflected, as faces (Tal, 2026-12-13); the tile is the
          // link, so they show a name on hover only.
          tag={
            <PeopleRow
              people={book.reflectors}
              total={book.reflection_count}
              max={3}
              linked={false}
              named
            />
          }
          tagKind='faces'
        />
      ))}
    </SpaceGrid>
  );
};

const renderAll = () => <BookGrid scope='all' />;
const renderMine = () => <BookGrid scope='mine' />;
const renderMates = () => <BookGrid scope='mates' />;

const Library: React.FC<{
  multiColumn?: boolean;
  autoOpenComposer?: boolean;
}> = ({ autoOpenComposer = false }) => {
  const intl = useIntl();
  const history = useHistory();

  const handleCancel = useCallback(() => {
    history.push({ pathname: '/hub/library' });
  }, [history]);

  const handleSaved = useCallback(
    (reflection: ApiLibraryReflectionJSON) => {
      history.push({ pathname: `/hub/library/${reflection.book_slug}` });
    },
    [history],
  );

  return (
    <KornerShell
      slug='library'
      label={intl.formatMessage(messages.title)}
      className='scrollable library'
      defaultView='all'
      views={{ all: renderAll, mine: renderMine, mates: renderMates }}
    >
      {autoOpenComposer && (
        <ReflectionComposer onCancel={handleCancel} onSaved={handleSaved} />
      )}
    </KornerShell>
  );
};

// eslint-disable-next-line import/no-default-export
export default Library;
