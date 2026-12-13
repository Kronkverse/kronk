import { useCallback, useEffect, useState } from 'react';

import { defineMessages, FormattedDate, useIntl } from 'react-intl';

import { useHistory, useLocation, useParams } from 'react-router-dom';

import EditIcon from '@/material-icons/400-24px/edit.svg?react';
import EditNoteIcon from '@/material-icons/400-24px/edit_note.svg?react';
import ImportContactsIcon from '@/material-icons/400-24px/import_contacts.svg?react';
import { apiGetLibraryBook } from 'mastodon/api/library';
import type {
  ApiLibraryBookJSON,
  ApiLibraryReflectionJSON,
} from 'mastodon/api/library';
import { apiOpenMateConversation } from 'mastodon/api/nudges_conversations';
import { EmptyState } from 'mastodon/components/empty_state';
import { KornerActionBar } from 'mastodon/components/korner_action_bar';
import { KornerDetail } from 'mastodon/components/korner_detail';
import { KornerMeta } from 'mastodon/components/korner_meta';
import { KornerPill } from 'mastodon/components/korner_pill';
import { LinkifiedText } from 'mastodon/components/linkified_text';
import { LoadingState } from 'mastodon/components/loading_state';
import { PeopleRow } from 'mastodon/components/people_row';
import { PersonRow } from 'mastodon/components/person_row';
import { Stage } from 'mastodon/components/stage';
import { useRegisterPageAction } from 'mastodon/features/ui/components/page_action_context';
import { writeComposerDraft } from 'mastodon/hooks/useComposerDraft';
import { useNamedLink } from 'mastodon/hooks/useNamedLink';

import { ReflectionComposer } from './reflection_composer';

// One book in the Library (docs/spaces/library.md, Where you see it), at
// /hub/library/:id, on <Stage> + <KornerDetail>: the newest photo you can
// see as its cover, its title and author, then every reflection you can
// see, newest first, each with its writer and text (photos are the book's,
// under its cover). On a lendable
// one, Ask to borrow opens a chat with its writer, with the question
// already in the box; the reflection rides along so a writer who isn't
// your Mate can still be asked (as Wachuneed's "Message the poster" does).
// The Ж menu's action is Add your reflection, or Edit your reflection once
// you have one. No Konnected block: books take no Konnections (manifest
// `no_attachments`). A book you can't see is not found.

const messages = defineMessages({
  back: { id: 'library.title', defaultMessage: 'Library' },
  loading: { id: 'library.book.loading', defaultMessage: 'Loading book…' },
  missing: {
    id: 'library.book.missing',
    defaultMessage: 'This book isn’t in the Library, or you can’t see it.',
  },
  by: { id: 'library.book.by', defaultMessage: 'by {author}' },
  addReflection: {
    id: 'library.book.add_reflection',
    defaultMessage: 'Add your reflection',
  },
  editReflection: {
    id: 'library.book.edit_reflection',
    defaultMessage: 'Edit your reflection',
  },
  canLend: {
    id: 'library.book.can_lend',
    defaultMessage: 'Can lend their copy',
  },
  youCanLend: {
    id: 'library.book.you_can_lend',
    defaultMessage: 'You can lend your copy',
  },
  askToBorrow: {
    id: 'library.book.ask_to_borrow',
    defaultMessage: 'Ask to borrow',
  },
  askText: {
    id: 'library.book.ask_text',
    defaultMessage: 'Hi, could I borrow your copy of {title}?',
  },
  askError: {
    id: 'library.book.ask_error',
    defaultMessage: 'Couldn’t open a chat. Try again?',
  },
});

const Reflection: React.FC<{
  reflection: ApiLibraryReflectionJSON;
  book: ApiLibraryBookJSON;
}> = ({ reflection, book }) => {
  const intl = useIntl();
  const history = useHistory();
  const [asking, setAsking] = useState(false);
  const [failed, setFailed] = useState(false);

  const handleAsk = useCallback(() => {
    setAsking(true);
    setFailed(false);
    const lenderId = reflection.account.id;
    const state = { libraryReflectionId: reflection.id };
    apiOpenMateConversation(lenderId, undefined, reflection.id)
      .then((conversation) => {
        writeComposerDraft(`nudges:conversation:${conversation.id}`, {
          value: intl.formatMessage(messages.askText, { title: book.title }),
        });
        history.push(`/nudges/${conversation.id}`, state);
        return undefined;
      })
      .catch(() => {
        setAsking(false);
        setFailed(true);
      });
  }, [book.title, history, intl, reflection.account.id, reflection.id]);

  return (
    <article className='library-reflection'>
      <ul className='person-list'>
        <PersonRow account={reflection.account} />
      </ul>
      <KornerMeta
        items={[
          <FormattedDate
            key='date'
            value={reflection.created_at}
            year='numeric'
            month='short'
            day='numeric'
          />,
          reflection.lendable &&
            intl.formatMessage(
              reflection.is_owner ? messages.youCanLend : messages.canLend,
            ),
        ]}
      />
      {reflection.body && (
        <p className='library-reflection__body'>
          <LinkifiedText text={reflection.body} />
        </p>
      )}
      {reflection.lendable && !reflection.is_owner && (
        <KornerActionBar>
          <KornerPill
            label={intl.formatMessage(messages.askToBorrow)}
            icon={ImportContactsIcon}
            iconId='import_contacts'
            variant='primary'
            disabled={asking}
            onClick={handleAsk}
          />
        </KornerActionBar>
      )}
      {failed && (
        <p className='library-reflection__error'>
          {intl.formatMessage(messages.askError)}
        </p>
      )}
    </article>
  );
};

export const LibraryBookPage: React.FC<{ multiColumn?: boolean }> = () => {
  const intl = useIntl();
  const history = useHistory();
  const location = useLocation<{ editReflection?: boolean } | undefined>();
  const { id } = useParams<{ id: string }>();
  const [book, setBook] = useState<ApiLibraryBookJSON | null>(null);
  // Opened by its number or an old name: show its name (decisions.md,
  // 2026-10-22).
  useNamedLink(id, book?.slug);
  const [missing, setMissing] = useState(false);
  const [composing, setComposing] = useState(
    Boolean(location.state?.editReflection),
  );
  const [reloadKey, setReloadKey] = useState(0);

  useEffect(() => {
    let cancelled = false;
    setMissing(false);
    apiGetLibraryBook(id)
      .then((row) => {
        if (!cancelled) setBook(row);
        return undefined;
      })
      .catch(() => {
        if (!cancelled) setMissing(true);
      });
    return () => {
      cancelled = true;
    };
  }, [id, reloadKey]);

  const mine = book?.reflections?.find((r) => r.is_owner);

  const openComposer = useCallback(() => {
    setComposing(true);
  }, []);
  const closeComposer = useCallback(() => {
    setComposing(false);
  }, []);
  const handleSaved = useCallback(() => {
    setComposing(false);
    setReloadKey((key) => key + 1);
  }, []);
  const handleDeleted = useCallback(() => {
    setComposing(false);
    // The book goes with its last reflection; the page reloads either way,
    // and a book that went is not found.
    if ((book?.reflection_count ?? 0) <= 1) {
      history.push({ pathname: '/hub/library' });
    } else {
      setReloadKey((key) => key + 1);
    }
  }, [book?.reflection_count, history]);

  // The Ж menu: Add your reflection in place of Add a book, or Edit yours.
  useRegisterPageAction(
    {
      key: 'post',
      label: intl.formatMessage(messages.addReflection),
      icon: EditNoteIcon,
      iconId: 'edit_note',
    },
    openComposer,
    !!book && !mine && !composing,
  );
  useRegisterPageAction(
    {
      key: 'edit',
      label: intl.formatMessage(messages.editReflection),
      icon: EditIcon,
      iconId: 'edit',
    },
    openComposer,
    !!mine && !composing,
  );

  const back = {
    href: '/hub/library',
    label: intl.formatMessage(messages.back),
  };

  if (missing)
    return (
      <Stage>
        <KornerDetail title={intl.formatMessage(messages.back)} back={back}>
          <EmptyState title={intl.formatMessage(messages.missing)} />
        </KornerDetail>
      </Stage>
    );

  if (!book)
    return (
      <Stage>
        <LoadingState label={intl.formatMessage(messages.loading)} />
      </Stage>
    );

  const bookRef = { id: book.id, title: book.title, author: book.author };
  // The book's other photos, under its cover; a reflection shows none.
  const morePhotos = (book.photos ?? []).slice(1);

  return (
    <Stage>
      <KornerDetail
        className='library-book'
        back={back}
        hero={
          book.cover_url ? (
            <img className='library-book__cover' src={book.cover_url} alt='' />
          ) : undefined
        }
        title={book.title}
        subtitle={intl.formatMessage(messages.by, { author: book.author })}
        meta={
          // Who reflected, as faces; hover or tap one for the name (Tal,
          // 2026-12-13).
          <PeopleRow
            people={book.reflectors}
            total={book.reflection_count}
            named
          />
        }
      >
        {morePhotos.length > 0 && (
          <ul className='library-book__photos'>
            {morePhotos.map(
              (photo) =>
                photo.url && (
                  <li key={photo.id}>
                    <a href={photo.url} target='_blank' rel='noopener'>
                      <img src={photo.url} alt='' loading='lazy' />
                    </a>
                  </li>
                ),
            )}
          </ul>
        )}
        {(book.reflections ?? []).map((reflection) => (
          <Reflection key={reflection.id} reflection={reflection} book={book} />
        ))}
      </KornerDetail>

      {composing && (
        <ReflectionComposer
          book={bookRef}
          editing={mine ? { reflection: mine, book: bookRef } : undefined}
          onCancel={closeComposer}
          onSaved={handleSaved}
          onDeleted={handleDeleted}
        />
      )}
    </Stage>
  );
};

// eslint-disable-next-line import/no-default-export
export default LibraryBookPage;
