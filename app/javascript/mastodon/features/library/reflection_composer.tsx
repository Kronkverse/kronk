import { useCallback, useEffect, useMemo, useRef, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { useHistory } from 'react-router-dom';

import { isAxiosError } from 'axios';

import AddPhotoAlternateIcon from '@/material-icons/400-24px/add_photo_alternate.svg?react';
import CloseIcon from '@/material-icons/400-24px/close.svg?react';
import DeleteIcon from '@/material-icons/400-24px/delete.svg?react';
import {
  apiAddLibraryPhoto,
  apiCreateLibraryReflection,
  apiDeleteLibraryPhoto,
  apiDeleteLibraryReflection,
  apiSearchLibraryBooks,
  apiUpdateLibraryReflection,
} from 'mastodon/api/library';
import type {
  ApiLibraryBookJSON,
  ApiLibraryReflectionJSON,
} from 'mastodon/api/library';
import type { AudiencePeople } from 'mastodon/components/audience_people_panel';
import { NO_PEOPLE } from 'mastodon/components/audience_people_panel';
import {
  ComposeBody,
  ComposeCheck,
  ComposeField,
  ComposeHint,
  ComposeInput,
  ComposeTitle,
} from 'mastodon/components/compose_fields';
import { ComposeShell } from 'mastodon/components/compose_shell';
import { Icon } from 'mastodon/components/icon';
import { KornerPill } from 'mastodon/components/korner_pill';
import type { ReachValue } from 'mastodon/components/reach_dropdown';
import { REACH_ORDER, ReachDropdown } from 'mastodon/components/reach_dropdown';
import { useAvailableKrews } from 'mastodon/hooks/useAvailableKrews';
import { useConfirmDialog } from 'mastodon/hooks/useConfirmDialog';

// The Library's composer (docs/spaces/library.md, Composer). Adding a book:
// as the title is typed, books already here show underneath (Kronk Search
// forgives typos); picking one locks the title and author, so the
// reflection joins that book's page. Opened from a book's page it starts
// with that book. Editing your reflection changes its text, photos and the
// lend switch; its reach is fixed once posted. One reflection per person
// per book: adding a book you have already reflected on opens that
// reflection instead.

const messages = defineMessages({
  heading: { id: 'library.composer.heading', defaultMessage: 'Add a book' },
  reflectHeading: {
    id: 'library.composer.reflect_heading',
    defaultMessage: 'Your reflection',
  },
  editHeading: {
    id: 'library.composer.edit_heading',
    defaultMessage: 'Edit your reflection',
  },
  submit: { id: 'library.composer.submit', defaultMessage: 'Post' },
  submitting: { id: 'library.composer.submitting', defaultMessage: 'Posting…' },
  save: { id: 'library.composer.save', defaultMessage: 'Save' },
  saving: { id: 'library.composer.saving', defaultMessage: 'Saving…' },
  titlePlaceholder: {
    id: 'library.composer.title_placeholder',
    defaultMessage: 'Title',
  },
  author: { id: 'library.composer.author', defaultMessage: 'Author' },
  matches: {
    id: 'library.composer.matches',
    defaultMessage: 'Already in the Library',
  },
  clear: { id: 'library.composer.clear', defaultMessage: 'Not this one' },
  bodyPlaceholder: {
    id: 'library.composer.body_placeholder',
    defaultMessage: 'What did you make of it? (optional)',
  },
  addPhotos: {
    id: 'library.composer.add_photos',
    defaultMessage: 'Add photos',
  },
  removePhoto: {
    id: 'library.composer.remove_photo',
    defaultMessage: 'Remove photo',
  },
  lend: { id: 'library.composer.lend', defaultMessage: 'I can lend my copy' },
  lendHint: {
    id: 'library.composer.lend_hint',
    defaultMessage: 'Whoever can see this can ask to borrow it.',
  },
  failed: {
    id: 'library.composer.failed',
    defaultMessage:
      '{count, plural, one {# photo} other {# photos}} didn’t upload.',
  },
  error: {
    id: 'library.composer.error',
    defaultMessage: 'That didn’t work. Try again?',
  },
  delete: { id: 'library.composer.delete', defaultMessage: 'Delete' },
  deleteTitle: {
    id: 'library.composer.delete_title',
    defaultMessage: 'Delete your reflection?',
  },
  deleteBody: {
    id: 'library.composer.delete_body',
    defaultMessage:
      'It comes off the book’s page and the feed. If it was the only one, the book goes too.',
  },
});

interface BookRef {
  id: string;
  title: string;
  author: string;
}

interface PhotoDraft {
  key: string;
  file: File;
  preview: string;
}

interface Props {
  // The book this reflection is on, from its page.
  book?: BookRef;
  // Your reflection, to edit, with its book.
  editing?: { reflection: ApiLibraryReflectionJSON; book: BookRef };
  onCancel: () => void;
  onSaved: (reflection: ApiLibraryReflectionJSON) => void;
  onDeleted?: () => void;
}

// The `already_reflected` refusal: your reflection on this book.
const alreadyReflected = (e: unknown): string | null => {
  if (!isAxiosError(e)) return null;
  const data = e.response?.data as
    | { error?: string; book_id?: string }
    | undefined;
  return data?.error === 'already_reflected' ? (data.book_id ?? null) : null;
};

export const ReflectionComposer: React.FC<Props> = ({
  book,
  editing,
  onCancel,
  onSaved,
  onDeleted,
}) => {
  const intl = useIntl();
  const history = useHistory();
  const [confirmDialog, confirm] = useConfirmDialog();
  const isEdit = Boolean(editing);

  const [picked, setPicked] = useState<BookRef | null>(
    editing?.book ?? book ?? null,
  );
  const [title, setTitle] = useState('');
  const [author, setAuthor] = useState('');
  const [matches, setMatches] = useState<ApiLibraryBookJSON[]>([]);
  const [body, setBody] = useState(editing?.reflection.body ?? '');
  const [lendable, setLendable] = useState(
    editing?.reflection.lendable ?? false,
  );
  const [kept, setKept] = useState(editing?.reflection.photos ?? []);
  const [drafts, setDrafts] = useState<PhotoDraft[]>([]);
  const [visibility, setVisibility] = useState<ReachValue>(
    editing?.reflection.visibility ?? 'public',
  );
  const [krewIds, setKrewIds] = useState<string[]>([]);
  const [people, setPeople] = useState<AudiencePeople>(NO_PEOPLE);
  const availableKrews = useAvailableKrews();
  const [pending, setPending] = useState(false);
  const [failedCount, setFailedCount] = useState(0);
  const [error, setError] = useState<string | null>(null);
  const fileInputRef = useRef<HTMLInputElement>(null);

  // Books already here that match the title, while none is picked.
  useEffect(() => {
    const query = title.trim();
    if (picked || query.length < 2) {
      setMatches([]);
      return;
    }
    let cancelled = false;
    const timer = setTimeout(() => {
      apiSearchLibraryBooks(query)
        .then((rows) => {
          if (!cancelled) setMatches(rows);
          return undefined;
        })
        .catch(() => {
          if (!cancelled) setMatches([]);
        });
    }, 250);
    return () => {
      cancelled = true;
      clearTimeout(timer);
    };
  }, [title, picked]);

  const canSubmit = useMemo(
    () =>
      !pending &&
      (picked !== null || (title.trim() !== '' && author.trim() !== '')),
    [pending, picked, title, author],
  );

  const handleTitle = useCallback((e: React.ChangeEvent<HTMLInputElement>) => {
    setTitle(e.target.value);
  }, []);
  const handleAuthor = useCallback((e: React.ChangeEvent<HTMLInputElement>) => {
    setAuthor(e.target.value);
  }, []);
  const handleBody = useCallback(
    (e: React.ChangeEvent<HTMLTextAreaElement>) => {
      setBody(e.target.value);
    },
    [],
  );
  const handleLendable = useCallback(
    (e: React.ChangeEvent<HTMLInputElement>) => {
      setLendable(e.target.checked);
    },
    [],
  );
  const handlePick = useCallback((e: React.MouseEvent<HTMLButtonElement>) => {
    const { id, title: t, author: a } = e.currentTarget.dataset;
    if (id && t && a) setPicked({ id, title: t, author: a });
  }, []);
  const handleClear = useCallback(() => {
    if (picked) {
      setTitle(picked.title);
      setAuthor(picked.author);
    }
    setPicked(null);
  }, [picked]);
  const handleToggleKrew = useCallback((id: string) => {
    setKrewIds((prev) =>
      prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id],
    );
  }, []);

  const handleAddPhotos = useCallback(() => {
    fileInputRef.current?.click();
  }, []);
  const handleFiles = useCallback((e: React.ChangeEvent<HTMLInputElement>) => {
    const files = Array.from(e.target.files ?? []);
    setDrafts((prev) => [
      ...prev,
      ...files.map((file) => ({
        key: `${Date.now()}-${Math.random().toString(36).slice(2)}`,
        file,
        preview: URL.createObjectURL(file),
      })),
    ]);
    e.target.value = '';
  }, []);
  const handleRemoveDraft = useCallback(
    (e: React.MouseEvent<HTMLButtonElement>) => {
      const key = e.currentTarget.dataset.key;
      setDrafts((prev) => {
        const gone = prev.find((d) => d.key === key);
        if (gone) URL.revokeObjectURL(gone.preview);
        return prev.filter((d) => d.key !== key);
      });
    },
    [],
  );
  const handleRemoveKept = useCallback(
    (e: React.MouseEvent<HTMLButtonElement>) => {
      const id = e.currentTarget.dataset.id;
      setKept((prev) => prev.filter((p) => p.id !== id));
    },
    [],
  );

  // New photos go up one by one after the reflection is saved; the ones
  // that fail are counted, not fatal.
  const uploadDrafts = useCallback(
    async (reflectionId: string) => {
      let failed = 0;
      for (const draft of drafts) {
        try {
          await apiAddLibraryPhoto(reflectionId, draft.file);
        } catch {
          failed += 1;
        }
      }
      setFailedCount(failed);
    },
    [drafts],
  );

  const submit = useCallback(() => {
    if (!canSubmit) return;
    setPending(true);
    setError(null);
    const fields = { body: body.trim(), lendable };

    void (async () => {
      try {
        let saved: ApiLibraryReflectionJSON;
        if (editing) {
          saved = await apiUpdateLibraryReflection(
            editing.reflection.id,
            fields,
          );
          const keptIds = new Set(kept.map((p) => p.id));
          for (const photo of editing.reflection.photos) {
            if (!keptIds.has(photo.id)) await apiDeleteLibraryPhoto(photo.id);
          }
        } else {
          saved = await apiCreateLibraryReflection(
            picked
              ? { id: picked.id }
              : { title: title.trim(), author: author.trim() },
            fields,
            visibility,
            krewIds,
            people,
          );
        }
        await uploadDrafts(saved.id);
        onSaved(saved);
      } catch (e) {
        setPending(false);
        const bookId = alreadyReflected(e);
        if (bookId) {
          // Yours already: open it to add to it.
          history.push(`/hub/library/${bookId}`, { editReflection: true });
          return;
        }
        setError(intl.formatMessage(messages.error));
      }
    })();
  }, [
    author,
    body,
    canSubmit,
    editing,
    history,
    intl,
    kept,
    krewIds,
    lendable,
    onSaved,
    people,
    picked,
    title,
    uploadDrafts,
    visibility,
  ]);

  const handleDelete = useCallback(() => {
    if (!editing) return;
    void confirm({
      title: intl.formatMessage(messages.deleteTitle),
      message: intl.formatMessage(messages.deleteBody),
      confirmLabel: intl.formatMessage(messages.delete),
      destructive: true,
    }).then((ok) => {
      if (!ok) return undefined;
      setPending(true);
      return apiDeleteLibraryReflection(editing.reflection.id)
        .then(() => {
          onDeleted?.();
          return undefined;
        })
        .catch(() => {
          setPending(false);
          setError(intl.formatMessage(messages.error));
        });
    });
  }, [confirm, editing, intl, onDeleted]);

  const heading = isEdit
    ? messages.editHeading
    : book
      ? messages.reflectHeading
      : messages.heading;

  return (
    <ComposeShell
      korner='library'
      label={intl.formatMessage(heading)}
      subtitle={picked ? `${picked.title} · ${picked.author}` : undefined}
      onCancel={onCancel}
      onSubmit={submit}
      submitLabel={intl.formatMessage(isEdit ? messages.save : messages.submit)}
      submittingLabel={intl.formatMessage(
        isEdit ? messages.saving : messages.submitting,
      )}
      submitting={pending}
      canSubmit={canSubmit}
      konnect={null}
      headerAction={
        // Reach is fixed once posted: it lives on the feed post.
        isEdit ? (
          <ReachDropdown
            value={visibility}
            onChange={setVisibility}
            disabled
            hide={REACH_ORDER.filter((r) => r !== visibility)}
          />
        ) : (
          <ReachDropdown
            value={visibility}
            onChange={setVisibility}
            disabled={pending}
            krews={availableKrews}
            selectedKrewIds={krewIds}
            onToggleKrew={handleToggleKrew}
            people={people}
            onPeopleChange={setPeople}
          />
        )
      }
      footerStart={
        isEdit && onDeleted ? (
          <KornerPill
            label={intl.formatMessage(messages.delete)}
            icon={DeleteIcon}
            iconId='delete'
            variant='destructive'
            disabled={pending}
            onClick={handleDelete}
          />
        ) : undefined
      }
    >
      {!picked && (
        <>
          <ComposeTitle
            value={title}
            onChange={handleTitle}
            placeholder={intl.formatMessage(messages.titlePlaceholder)}
            maxLength={240}
            disabled={pending}
          />
          {matches.length > 0 && (
            <div className='library-composer__matches'>
              <ComposeHint>{intl.formatMessage(messages.matches)}</ComposeHint>
              <ul>
                {matches.map((m) => (
                  <li key={m.id}>
                    <button
                      type='button'
                      className='library-composer__match'
                      data-id={m.id}
                      data-title={m.title}
                      data-author={m.author}
                      onClick={handlePick}
                    >
                      <span className='library-composer__match-title'>
                        {m.title}
                      </span>
                      <span className='library-composer__match-author'>
                        {m.author}
                      </span>
                    </button>
                  </li>
                ))}
              </ul>
            </div>
          )}
          <ComposeField label={intl.formatMessage(messages.author)}>
            <ComposeInput
              value={author}
              onChange={handleAuthor}
              maxLength={240}
              disabled={pending}
            />
          </ComposeField>
        </>
      )}

      {picked && !isEdit && !book && (
        <KornerPill
          label={intl.formatMessage(messages.clear)}
          icon={CloseIcon}
          iconId='close'
          disabled={pending}
          onClick={handleClear}
        />
      )}

      <ComposeBody
        value={body}
        onChange={handleBody}
        placeholder={intl.formatMessage(messages.bodyPlaceholder)}
        maxLength={10000}
        disabled={pending}
      />

      {(kept.length > 0 || drafts.length > 0) && (
        <ul className='library-composer__photos'>
          {kept.map((p) => (
            <li key={p.id} className='library-composer__photo'>
              {p.url && <img src={p.url} alt='' />}
              <button
                type='button'
                className='library-composer__photo-remove'
                data-id={p.id}
                onClick={handleRemoveKept}
                disabled={pending}
                aria-label={intl.formatMessage(messages.removePhoto)}
              >
                <Icon id='close' icon={CloseIcon} />
              </button>
            </li>
          ))}
          {drafts.map((d) => (
            <li key={d.key} className='library-composer__photo'>
              <img src={d.preview} alt='' />
              <button
                type='button'
                className='library-composer__photo-remove'
                data-key={d.key}
                onClick={handleRemoveDraft}
                disabled={pending}
                aria-label={intl.formatMessage(messages.removePhoto)}
              >
                <Icon id='close' icon={CloseIcon} />
              </button>
            </li>
          ))}
        </ul>
      )}

      <KornerPill
        label={intl.formatMessage(messages.addPhotos)}
        icon={AddPhotoAlternateIcon}
        iconId='add_photo_alternate'
        disabled={pending}
        onClick={handleAddPhotos}
      />
      <input
        ref={fileInputRef}
        type='file'
        accept='image/*'
        multiple
        hidden
        onChange={handleFiles}
      />

      <ComposeCheck
        label={intl.formatMessage(messages.lend)}
        hint={intl.formatMessage(messages.lendHint)}
        checked={lendable}
        onChange={handleLendable}
        disabled={pending}
      />

      {failedCount > 0 && (
        <ComposeHint error>
          {intl.formatMessage(messages.failed, { count: failedCount })}
        </ComposeHint>
      )}
      {error && <ComposeHint error>{error}</ComposeHint>}
      {confirmDialog}
    </ComposeShell>
  );
};
