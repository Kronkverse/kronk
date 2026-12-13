import { useCallback, useEffect, useMemo, useRef, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { useLocation } from 'react-router-dom';

import {
  apiCreateChronicle,
  apiCreateSeries,
  apiListMySeries,
  apiUpdateChronicle,
  apiUploadChroniclePicture,
} from 'mastodon/api/kronikles';
import type { ApiComposerDraftJSON } from 'mastodon/api_types/drafts';
import type {
  ApiChronicleJSON,
  ApiChronicleSeriesJSON,
  ChronicleKind,
} from 'mastodon/api_types/kronikles';
import type { AudiencePeople } from 'mastodon/components/audience_people_panel';
import {
  audiencePeopleFromApi,
  NO_PEOPLE,
} from 'mastodon/components/audience_people_panel';
import {
  ComposeBody,
  ComposeField,
  ComposeHint,
  ComposeInput,
  ComposeSelect,
  ComposeTitle,
} from 'mastodon/components/compose_fields';
import { ComposeShell } from 'mastodon/components/compose_shell';
import { PhotoDropTarget } from 'mastodon/components/media/photo_drop_target';
import { PhotoDropZone } from 'mastodon/components/media/photo_drop_zone';
import type { ReachValue } from 'mastodon/components/reach_dropdown';
import { REACH_ORDER, ReachDropdown } from 'mastodon/components/reach_dropdown';
import { useAvailableKrews } from 'mastodon/hooks/useAvailableKrews';
import { useDraft } from 'mastodon/hooks/useDraft';
import type { KonnectTarget } from 'mastodon/hooks/useKonnect';
import { useKonnect } from 'mastodon/hooks/useKonnect';
import { useSameAs } from 'mastodon/hooks/useSameAs';
import { handleMarkdownShortcut } from 'mastodon/utils/markdown_shortcuts';

const messages = defineMessages({
  coverLabel: { id: 'kronikles.composer.cover_label', defaultMessage: 'Cover' },
  coverHint: {
    id: 'kronikles.composer.cover_hint',
    defaultMessage: 'Optional. Shown on its card, its tile and above it.',
  },
  coverRemove: {
    id: 'kronikles.composer.cover_remove',
    defaultMessage: 'Remove cover',
  },
  submit: { id: 'kronikles.composer.submit', defaultMessage: 'Publish' },
  submitting: {
    id: 'kronikles.composer.submitting',
    defaultMessage: 'Publishing…',
  },
  heading: {
    id: 'kronikles.composer.heading',
    defaultMessage: 'Start a Kronikle',
  },
  editHeading: {
    id: 'kronikles.composer.edit_heading',
    defaultMessage: 'Edit Kronikle',
  },
  save: { id: 'kronikles.composer.save', defaultMessage: 'Save' },
  saving: { id: 'kronikles.composer.saving', defaultMessage: 'Saving…' },
  deleteChronicle: {
    id: 'kronikles.reader.delete',
    defaultMessage: 'Delete Kronikle',
  },
  titlePlaceholder: {
    id: 'kronikles.composer.title_placeholder',
    defaultMessage: 'Title',
  },
  bodyPlaceholder: {
    id: 'kronikles.composer.body_placeholder',
    defaultMessage:
      'Write your piece. Markdown works — # headings, **bold**, *italic*, > blockquotes, - lists.',
  },
  headingTool: {
    id: 'kronikles.composer.heading_tool',
    defaultMessage: 'Heading',
  },
  picture: {
    id: 'kronikles.composer.picture',
    defaultMessage: 'Add a picture',
  },
  pictureUploading: {
    id: 'kronikles.composer.picture_uploading',
    defaultMessage: 'Uploading…',
  },
  pictureDrop: {
    id: 'kronikles.composer.picture_drop',
    defaultMessage: 'or drop pictures into the writing',
  },
  pictureFailed: {
    id: 'kronikles.composer.picture_failed',
    defaultMessage: 'That picture didn’t upload. Try again.',
  },
  pictureHint: {
    id: 'kronikles.composer.picture_hint',
    defaultMessage:
      'A picture sits where its line is in your text. Type between the square brackets to give it a caption; delete the line to remove it.',
  },
  kindLabel: { id: 'kronikles.composer.kind_label', defaultMessage: 'Kind' },
  seriesLabel: {
    id: 'kronikles.composer.series_label',
    defaultMessage: 'Series',
  },
  seriesNone: {
    id: 'kronikles.composer.series_none',
    defaultMessage: 'Not in a Series',
  },
  seriesNew: {
    id: 'kronikles.composer.series_new',
    defaultMessage: 'New Series…',
  },
  seriesHint: {
    id: 'kronikles.composer.series_hint',
    defaultMessage:
      'Optional. It goes in as the last chapter; reorder chapters on the Series page.',
  },
  seriesTitle: {
    id: 'kronikles.composer.series_title',
    defaultMessage: 'Title of the new Series',
  },
  seriesFailed: {
    id: 'kronikles.composer.series_failed',
    defaultMessage: 'Could not make that Series.',
  },
});

// The Series choice's value for "make a new one".
const NEW_SERIES = 'new';

const KINDS: readonly ChronicleKind[] = [
  'essay',
  'short_story',
  'poetry',
  'letter',
  'journal',
  'constitution',
  'legal',
  'other',
];

const kindMessages = defineMessages({
  essay: { id: 'kronikles.kind.essay', defaultMessage: 'Essay' },
  short_story: {
    id: 'kronikles.kind.short_story',
    defaultMessage: 'Short story',
  },
  poetry: { id: 'kronikles.kind.poetry', defaultMessage: 'Poetry' },
  letter: { id: 'kronikles.kind.letter', defaultMessage: 'Letter' },
  journal: { id: 'kronikles.kind.journal', defaultMessage: 'Journal' },
  constitution: {
    id: 'kronikles.kind.constitution',
    defaultMessage: 'Constitution',
  },
  legal: { id: 'kronikles.kind.legal', defaultMessage: 'Legal document' },
  other: { id: 'kronikles.kind.other', defaultMessage: 'Other' },
});

// What a Kronikle draft keeps (docs/design.md, Drafts). Its pictures go as
// upload ids alongside: the ones the body still names, in upload order.
interface ChronicleDraftParams {
  title?: string;
  body?: string;
  kind?: ChronicleKind;
  visibility?: ReachValue;
  krew_ids?: string[];
  people?: AudiencePeople;
  konnections?: KonnectTarget[];
  // The Series it goes in: an id, NEW_SERIES with its title, or none.
  series?: string;
  new_series_title?: string;
  // Its cover's upload id, which also goes with the draft's uploads.
  cover_id?: string | null;
}

// Notes from a Kuddle (Kommons "Huddle note taking app", 2026-12-11) open
// here with a title and the space's Krew as the audience:
// `?konnect=freethedream:<id>&audience=krew:<id>&title=…`. They're kept as
// a draft of their own for that space, so notes from two calls don't mix
// with a Kronikle you were already writing.
const presetFrom = (search: string) => {
  const params = new URLSearchParams(search);
  const audience = params.get('audience');
  const krew = audience?.startsWith('krew:') ? audience.slice(5) : null;
  const title = params.get('title') ?? '';
  return {
    title,
    visibility: (krew ? 'self_only' : 'public') as ReachValue,
    krewIds: krew ? [krew] : [],
    context: title ? `notes:${params.get('konnect') ?? ''}` : null,
  };
};

interface Props {
  onCancel: () => void;
  onCreated?: (chronicle: ApiChronicleJSON) => void;
  // Edit mode: pass the Kronikle to prefill the form. Submit then saves
  // via the update endpoint, and the form's foot carries Delete.
  chronicle?: ApiChronicleJSON;
  onUpdated?: (chronicle: ApiChronicleJSON) => void;
  onDelete?: () => void;
  deleting?: boolean;
}

export const ChronicleComposer: React.FC<Props> = ({
  onCancel,
  onCreated,
  chronicle: editingChronicle,
  onUpdated,
  onDelete,
  deleting = false,
}) => {
  const intl = useIntl();
  const isEdit = !!editingChronicle;
  const { search } = useLocation();
  const [preset] = useState(() =>
    isEdit ? presetFrom('') : presetFrom(search),
  );
  const [title, setTitle] = useState(editingChronicle?.title ?? preset.title);
  const [body, setBody] = useState(editingChronicle?.body ?? '');
  const [kind, setKind] = useState<ChronicleKind>(
    editingChronicle?.kind ?? 'essay',
  );
  const [visibility, setVisibility] = useState<ReachValue>(
    editingChronicle?.visibility ?? preset.visibility,
  );
  const [pending, setPending] = useState(false);
  const [error, setError] = useState<string | null>(null);
  // The Krews it's for, on top of its reach (decisions.md, 2026-10-25).
  const [krewIds, setKrewIds] = useState<string[]>(
    editingChronicle?.krews?.map((k) => k.id) ?? preset.krewIds,
  );
  // The people it's for, or kept from, by name (decisions.md, 2026-11-19).
  const [people, setPeople] = useState<AudiencePeople>(
    audiencePeopleFromApi(editingChronicle?.audience_people),
  );
  const availableKrews = useAvailableKrews();

  // The Series it is a chapter of (docs/spaces/kronikles.md, Series): one
  // of yours, a new one made on submit, or none.
  const [series, setSeries] = useState(editingChronicle?.series?.id ?? '');
  const [newSeriesTitle, setNewSeriesTitle] = useState('');
  const [mySeries, setMySeries] = useState<ApiChronicleSeriesJSON[]>([]);
  useEffect(() => {
    const guard = { stale: false };
    void (async () => {
      try {
        const list = await apiListMySeries();
        if (!guard.stale) setMySeries(list);
      } catch {
        // No list, no choices: the Kronikle can still be written.
      }
    })();
    return () => {
      guard.stale = true;
    };
  }, []);
  const handleToggleKrew = useCallback((id: string) => {
    setKrewIds((prev) =>
      prev.includes(id) ? prev.filter((x) => x !== id) : [...prev, id],
    );
  }, []);
  const applyAudience = useCallback(
    (tier: ReachValue, ids: string[] | null) => {
      setVisibility(tier);
      if (ids) setKrewIds(ids);
    },
    [],
  );
  // What the new Kronikle will be Konnected to (decisions.md, 2026-10-23),
  // and whose audience it may follow ("Same as", 2026-10-25).
  const { konnect, reach } = useSameAs(useKonnect('kronikles'), {
    enabled: !isEdit,
    apply: applyAudience,
    onChange: setVisibility,
    onToggleKrew: handleToggleKrew,
  });
  // Following another record's audience takes its tier and Krews only.
  const sentPeople = reach.sameAs?.some((o) => o.selected) ? NO_PEOPLE : people;
  const restoreKonnect = konnect.restore;
  const commitKonnect = konnect.commit;

  // Pictures between paragraphs (Tal 2026-10-12). A picture is uploaded
  // on its own and the body names it on a line: `![caption](picture:<id>)`.
  // The thumbnails under the box are only so the writer can tell which
  // line is which picture.
  const bodyRef = useRef<HTMLTextAreaElement>(null);
  const fileRef = useRef<HTMLInputElement>(null);
  const [uploading, setUploading] = useState(false);
  // The cover: an upload of its own, apart from the body's pictures.
  const [coverId, setCoverId] = useState<string | null>(
    editingChronicle?.cover_id ?? null,
  );
  const [coverPreview, setCoverPreview] = useState<string | null>(
    editingChronicle?.cover_url ?? null,
  );
  const [coverUploading, setCoverUploading] = useState(false);
  const [thumbs, setThumbs] = useState<{ id: string; src: string }[]>(() =>
    (editingChronicle?.pictures ?? []).map((p) => ({
      id: p.id,
      src: p.preview_url,
    })),
  );

  // Drafts: a new Kronikle is saved as you go, here and on the server, and
  // comes back when the composer opens again. Editing one doesn't keep one.
  const applyDraft = useCallback(
    (d: ApiComposerDraftJSON<ChronicleDraftParams> | null) => {
      const p = d?.params ?? {};
      setTitle(p.title ?? preset.title);
      setBody(p.body ?? '');
      setKind(p.kind ?? 'essay');
      setVisibility(p.visibility ?? preset.visibility);
      setKrewIds(p.krew_ids ?? preset.krewIds);
      setPeople(p.people ?? NO_PEOPLE);
      setSeries(p.series ?? '');
      setNewSeriesTitle(p.new_series_title ?? '');
      restoreKonnect(p.konnections);
      const cover = d?.media_attachments.find((m) => m.id === p.cover_id);
      setCoverId(cover ? cover.id : null);
      setCoverPreview(cover ? cover.preview_url || cover.url : null);
      setThumbs(
        (d?.media_attachments ?? []).map((m) => ({
          id: m.id,
          src: m.preview_url || m.url,
        })),
      );
      setError(null);
    },
    [restoreKonnect, preset],
  );

  const draft = useDraft<ChronicleDraftParams>({
    korner: 'kronikles',
    kind: 'chronicle',
    context: preset.context,
    snapshot: {
      params: {
        title,
        body,
        kind,
        visibility,
        krew_ids: krewIds,
        people,
        konnections: konnect.saved,
        series,
        new_series_title: newSeriesTitle,
        cover_id: coverId,
      },
      mediaIds: [
        ...thumbs
          .filter((t) => body.includes(`(picture:${t.id})`))
          .map((t) => t.id),
        ...(coverId ? [coverId] : []),
      ],
    },
    // A notes title alone isn't anything written yet.
    hasContent:
      (title.trim() !== '' && title !== preset.title) || body.trim() !== '',
    apply: applyDraft,
    describe: (d) => d.params.title,
    active: !isEdit,
    paused: pending,
  });

  const finishDraft = draft.finish;

  // Put `text` into the body where the cursor is (or at the end).
  const insertAtCursor = useCallback((text: string, wholeLine: boolean) => {
    const el = bodyRef.current;
    setBody((current) => {
      const at = el ? el.selectionStart : current.length;
      if (!wholeLine) {
        // A prefix for the line the cursor is on.
        const lineStart = current.lastIndexOf('\n', at - 1) + 1;
        return current.slice(0, lineStart) + text + current.slice(lineStart);
      }
      const before = current.slice(0, at).replace(/\n*$/, '');
      const after = current.slice(at).replace(/^\n*/, '');
      return `${before}${before ? '\n\n' : ''}${text}\n\n${after}`;
    });
    el?.focus();
  }, []);

  const handleHeading = useCallback(() => {
    insertAtCursor('## ', false);
  }, [insertAtCursor]);

  const handlePickPicture = useCallback(() => {
    fileRef.current?.click();
  }, []);

  // Picked or dropped onto the writing: each picture goes in at the
  // cursor, in the order given.
  const handlePictureChosen = useCallback(
    (e: React.ChangeEvent<HTMLInputElement>) => {
      const files = Array.from(e.target.files ?? []);
      e.target.value = '';
      if (files.length === 0) return;
      setUploading(true);
      setError(null);
      void (async () => {
        // All of them go in together, since the cursor moves to the end
        // once the writing changes.
        const lines: string[] = [];
        for (const file of files) {
          try {
            const media = await apiUploadChroniclePicture(file);
            lines.push(`![](picture:${media.id})`);
            if (media.preview_url) {
              const src = media.preview_url;
              setThumbs((prev) => [...prev, { id: media.id, src }]);
            }
          } catch {
            setError(intl.formatMessage(messages.pictureFailed));
          }
        }
        if (lines.length > 0) insertAtCursor(lines.join('\n\n'), true);
        setUploading(false);
      })();
    },
    [insertAtCursor, intl],
  );

  const canSubmit = useMemo(
    () =>
      title.trim().length > 0 &&
      body.trim().length > 0 &&
      (series !== NEW_SERIES || newSeriesTitle.trim().length > 0) &&
      !pending &&
      !coverUploading &&
      !deleting,
    [title, body, series, newSeriesTitle, pending, coverUploading, deleting],
  );

  const handleTitleChange = useCallback(
    (e: React.ChangeEvent<HTMLInputElement>) => {
      setTitle(e.target.value);
    },
    [],
  );
  const handleBodyChange = useCallback(
    (e: React.ChangeEvent<HTMLTextAreaElement>) => {
      setBody(e.target.value);
    },
    [],
  );
  const handleBodyKeyDown = useCallback(
    (e: React.KeyboardEvent<HTMLTextAreaElement>) => {
      handleMarkdownShortcut(e, setBody);
    },
    [],
  );
  const handleKindChange = useCallback(
    (e: React.ChangeEvent<HTMLSelectElement>) => {
      setKind(e.target.value as ChronicleKind);
    },
    [],
  );
  const handleSeriesChange = useCallback(
    (e: React.ChangeEvent<HTMLSelectElement>) => {
      setSeries(e.target.value);
    },
    [],
  );
  const handleNewSeriesTitleChange = useCallback(
    (e: React.ChangeEvent<HTMLInputElement>) => {
      setNewSeriesTitle(e.target.value);
    },
    [],
  );

  // A new Series is made first, and chosen, so a failed publish that is
  // tried again doesn't make a second one.
  const resolveSeries = useCallback(async (): Promise<string | null> => {
    if (series !== NEW_SERIES) return series === '' ? null : series;
    try {
      const made = await apiCreateSeries({ title: newSeriesTitle.trim() });
      setMySeries((prev) => [made, ...prev]);
      setSeries(made.id);
      setNewSeriesTitle('');
      return made.id;
    } catch {
      throw new Error(intl.formatMessage(messages.seriesFailed));
    }
  }, [intl, newSeriesTitle, series]);

  const handleCoverFiles = useCallback(
    (files: File[]) => {
      const file = files[0];
      if (!file) return;
      setCoverUploading(true);
      setError(null);
      void apiUploadChroniclePicture(file)
        .then((media) => {
          setCoverId(media.id);
          setCoverPreview(media.preview_url);
          return undefined;
        })
        .catch(() => {
          setError(intl.formatMessage(messages.pictureFailed));
        })
        .finally(() => {
          setCoverUploading(false);
        });
    },
    [intl],
  );

  const handleRemoveCover = useCallback(() => {
    setCoverId(null);
    setCoverPreview(null);
  }, []);

  const submit = useCallback(() => {
    if (!canSubmit) return;
    setPending(true);
    setError(null);
    void (async () => {
      try {
        const params = {
          title: title.trim(),
          body,
          kind,
          series_id: await resolveSeries(),
          cover_media_attachment_id: coverId,
        };
        if (editingChronicle) {
          // Reach is locked while editing — see the ReachDropdown below.
          onUpdated?.(
            await apiUpdateChronicle(
              editingChronicle.id,
              params,
              krewIds,
              sentPeople,
            ),
          );
        } else {
          const created = await apiCreateChronicle(
            { ...params, visibility },
            krewIds,
            sentPeople,
          );
          finishDraft();
          await commitKonnect('kronikles', created.id);
          onCreated?.(created);
        }
      } catch (e) {
        setPending(false);
        setError(
          e instanceof Error
            ? e.message
            : editingChronicle
              ? 'Could not save this Kronikle.'
              : 'Could not publish this Kronikle.',
        );
      }
    })();
  }, [
    canSubmit,
    body,
    commitKonnect,
    coverId,
    editingChronicle,
    finishDraft,
    kind,
    krewIds,
    sentPeople,
    onCreated,
    onUpdated,
    resolveSeries,
    title,
    visibility,
  ]);

  return (
    <ComposeShell
      korner='kronikles'
      label={intl.formatMessage(
        isEdit ? messages.editHeading : messages.heading,
      )}
      onCancel={onCancel}
      onSubmit={submit}
      draft={draft}
      konnect={isEdit ? null : konnect}
      submitLabel={intl.formatMessage(isEdit ? messages.save : messages.submit)}
      submittingLabel={intl.formatMessage(
        isEdit ? messages.saving : messages.submitting,
      )}
      submitting={pending}
      canSubmit={canSubmit}
      headerAction={
        // Reach is locked while editing: the update endpoints don't
        // re-scope the item's projected feed post, so narrowing reach
        // here would only look private (no reach without consent). Its
        // Krews can still change: the server moves its post with them.
        <ReachDropdown
          value={visibility}
          onChange={reach.onChange}
          disabled={pending}
          hide={
            isEdit ? REACH_ORDER.filter((r) => r !== visibility) : undefined
          }
          krews={availableKrews}
          selectedKrewIds={krewIds}
          onToggleKrew={reach.onToggleKrew}
          people={people}
          onPeopleChange={setPeople}
          sameAs={reach.sameAs}
          onSameAs={reach.onSameAs}
        />
      }
    >
      <ComposeTitle
        value={title}
        onChange={handleTitleChange}
        placeholder={intl.formatMessage(messages.titlePlaceholder)}
        maxLength={240}
        disabled={pending}
      />

      <ComposeField label={intl.formatMessage(messages.kindLabel)}>
        <ComposeSelect
          value={kind}
          onChange={handleKindChange}
          disabled={pending}
        >
          {KINDS.map((k) => (
            <option key={k} value={k}>
              {intl.formatMessage(kindMessages[k])}
            </option>
          ))}
        </ComposeSelect>
      </ComposeField>

      <ComposeField
        label={intl.formatMessage(messages.seriesLabel)}
        hint={intl.formatMessage(messages.seriesHint)}
      >
        <ComposeSelect
          value={series}
          onChange={handleSeriesChange}
          disabled={pending}
        >
          <option value=''>{intl.formatMessage(messages.seriesNone)}</option>
          {mySeries.map((s) => (
            <option key={s.id} value={s.id}>
              {s.title}
            </option>
          ))}
          <option value={NEW_SERIES}>
            {intl.formatMessage(messages.seriesNew)}
          </option>
        </ComposeSelect>
      </ComposeField>
      {series === NEW_SERIES && (
        <ComposeField label={intl.formatMessage(messages.seriesTitle)}>
          <ComposeInput
            value={newSeriesTitle}
            onChange={handleNewSeriesTitleChange}
            maxLength={240}
            disabled={pending}
          />
        </ComposeField>
      )}

      <ComposeField
        label={intl.formatMessage(messages.coverLabel)}
        hint={intl.formatMessage(messages.coverHint)}
      >
        {coverPreview && (
          <img
            className='kronikles-composer__cover-preview'
            src={coverPreview}
            alt=''
          />
        )}
        <PhotoDropZone
          onFiles={handleCoverFiles}
          multiple={false}
          accept='image/*'
          disabled={pending || coverUploading}
          label={
            coverUploading
              ? intl.formatMessage(messages.pictureUploading)
              : undefined
          }
        />
        {coverId && (
          <button
            type='button'
            className='kronikles-composer__cover-remove'
            onClick={handleRemoveCover}
            disabled={pending}
          >
            {intl.formatMessage(messages.coverRemove)}
          </button>
        )}
      </ComposeField>

      {/* Pictures dropped on the writing go in at the cursor, not to the
          cover: this takes the drop before the composer around it. */}
      <PhotoDropTarget
        className='kronikles-composer__write'
        disabled={pending || uploading}
      >
        <div className='kronikles-composer__tools'>
          <button type='button' onClick={handleHeading} disabled={pending}>
            {intl.formatMessage(messages.headingTool)}
          </button>
          <button
            type='button'
            onClick={handlePickPicture}
            disabled={pending || uploading}
          >
            {intl.formatMessage(
              uploading ? messages.pictureUploading : messages.picture,
            )}
          </button>
          <input
            ref={fileRef}
            type='file'
            accept='image/*'
            multiple
            className='kronikles-composer__file'
            aria-label={intl.formatMessage(messages.picture)}
            onChange={handlePictureChosen}
          />
          <span className='kronikles-composer__drop-hint'>
            {intl.formatMessage(messages.pictureDrop)}
          </span>
        </div>

        <ComposeBody
          ref={bodyRef}
          className='kronikles-composer__body'
          value={body}
          onChange={handleBodyChange}
          onKeyDown={handleBodyKeyDown}
          placeholder={intl.formatMessage(messages.bodyPlaceholder)}
          disabled={pending}
        />
      </PhotoDropTarget>

      {thumbs.some((t) => body.includes(`(picture:${t.id})`)) && (
        <div className='kronikles-composer__pictures'>
          <p>{intl.formatMessage(messages.pictureHint)}</p>
          <ul>
            {thumbs
              .filter((t) => body.includes(`(picture:${t.id})`))
              .map((t) => (
                <li key={t.id}>
                  <img src={t.src} alt='' />
                  <code>picture:{t.id}</code>
                </li>
              ))}
          </ul>
        </div>
      )}

      {error && <ComposeHint error>{error}</ComposeHint>}

      {isEdit && onDelete && (
        <button
          type='button'
          className='compose-shell__delete'
          onClick={onDelete}
          disabled={pending || deleting}
        >
          {intl.formatMessage(messages.deleteChronicle)}
        </button>
      )}
    </ComposeShell>
  );
};
