import { useCallback, useEffect, useRef, useState } from 'react';

import { defineMessages, FormattedMessage, useIntl } from 'react-intl';

import { isAxiosError } from 'axios';

import {
  KOLLECTION_CATEGORIES,
  KOLLECTION_PLATFORMS,
  KOLLECTION_SCOPES,
  apiCreateKollectionApp,
  apiGetKollectionApp,
  apiRemoveKollectionApk,
  apiRemoveKollectionApp,
  apiUpdateKollectionApp,
  apiUploadKollectionApk,
  isKollectionCategory,
  isKollectionPlatform,
} from 'mastodon/api/kollection';
import type {
  ApiKollectionApkJSON,
  ApiKollectionAppJSON,
  KollectionCategory,
  KollectionPlatform,
  KollectionScope,
} from 'mastodon/api/kollection';
import { apiUploadListingMedia } from 'mastodon/api/wachuneed';
import {
  ComposeBody,
  ComposeCheck,
  ComposeField,
  ComposeHint,
  ComposeInput,
  ComposeRow,
  ComposeSection,
  ComposeSelect,
  ComposeTextarea,
  ComposeTitle,
} from 'mastodon/components/compose_fields';
import { ComposeShell } from 'mastodon/components/compose_shell';
import { KornerPill } from 'mastodon/components/korner_pill';
import { LoadingState } from 'mastodon/components/loading_state';
import { PhotoDropZone } from 'mastodon/components/media';
import { useConfirmDialog } from 'mastodon/hooks/useConfirmDialog';
import { me } from 'mastodon/initial_state';
import { useAppSelector } from 'mastodon/store';

import { categoryMessages, platformMessages } from './details';
import { knownScopes, scopeMessages } from './scopes';

// Add an app to Kollection, or change one you keep
// (docs/spaces/kollection.md). The standard composer overlay with the kit,
// in three parts (Tal, 2026-12-01: adding was too much at once):
//
// - start: adding one asks only an icon, its name, its website and where
//   to get it for a phone. Made by quietly starts as your name, since
//   whoever adds an app has usually made it (Tal, 2026-11-24).
// - details: from its page, everything else its app store style page
//   shows (a cover, a tagline, what it is, up to six screenshots in order,
//   who made it, a category, where it runs). Ends with Remove this app,
//   which asks first.
// - sign-in: from its page, Sign in with Kronk: where Kronk sends people
//   back (one address per line, an app may have several) and what it may
//   see. Saving it makes a link an app that signs in; it stays one.
//
// The icon is optional, and without one the app shows its first letter.
// No reach control: every app is for every member. No Konnect row: an app
// is not something to Konnect.

export type AppComposerPart = 'details' | 'sign-in';

const messages = defineMessages({
  titleNew: {
    id: 'kollection.compose.title_new',
    defaultMessage: 'Add an app',
  },
  titleEdit: {
    id: 'kollection.compose.title_edit',
    defaultMessage: 'Edit app',
  },
  titleSignIn: {
    id: 'kollection.compose.title_sign_in',
    defaultMessage: 'Sign in with Kronk',
  },
  subtitle: {
    id: 'kollection.compose.subtitle',
    defaultMessage:
      'Every member sees it straight away. Add pictures and more from its page.',
  },
  signInSubtitle: {
    id: 'kollection.compose.sign_in_subtitle',
    defaultMessage:
      'For an app with a “Sign in with Kronk” button. Saving gives it a key and secret, shown on its page to you only, for the app’s own server.',
  },
  setUp: { id: 'kollection.compose.set_up', defaultMessage: 'Set up' },
  add: { id: 'kollection.compose.add', defaultMessage: 'Add' },
  save: { id: 'kollection.compose.save', defaultMessage: 'Save' },
  saving: { id: 'kollection.compose.saving', defaultMessage: 'Saving…' },
  loading: { id: 'kollection.compose.loading', defaultMessage: 'Loading app…' },
  loadError: {
    id: 'kollection.compose.load_error',
    defaultMessage: "Couldn't load this app.",
  },
  name: { id: 'kollection.compose.name', defaultMessage: 'Name' },
  namePlaceholder: {
    id: 'kollection.compose.name_placeholder',
    defaultMessage: 'The app’s name',
  },
  description: {
    id: 'kollection.compose.description',
    defaultMessage: 'What it is',
  },
  descriptionPlaceholder: {
    id: 'kollection.compose.description_placeholder',
    defaultMessage: 'What the app is and what it is for.',
  },
  website: { id: 'kollection.compose.website', defaultMessage: 'Website' },
  websiteHint: {
    id: 'kollection.compose.website_hint',
    defaultMessage: 'Where people use it on the web, if they can.',
  },
  download: {
    id: 'kollection.compose.download',
    defaultMessage: 'Get the app',
  },
  downloadHint: {
    id: 'kollection.compose.download_hint',
    defaultMessage: 'An app store page or the file, if it has a phone app.',
  },
  apk: {
    id: 'kollection.compose.apk',
    defaultMessage: 'Android app (.apk)',
  },
  apkHint: {
    id: 'kollection.compose.apk_hint',
    defaultMessage:
      'Upload the app itself and Get the app downloads it from here.',
  },
  apkChoose: {
    id: 'kollection.compose.apk_choose',
    defaultMessage: 'Choose the .apk',
  },
  apkReplace: {
    id: 'kollection.compose.apk_replace',
    defaultMessage: 'Replace',
  },
  apkRemove: {
    id: 'kollection.compose.apk_remove',
    defaultMessage: 'Remove the .apk',
  },
  apkSize: {
    id: 'kollection.compose.apk_size',
    defaultMessage: '{size} MB',
  },
  apkError: {
    id: 'kollection.compose.apk_error',
    defaultMessage:
      'The app is saved, but the .apk did not upload. Save again to retry.',
  },
  icon: {
    id: 'kollection.compose.icon',
    defaultMessage: 'Add an icon (optional)',
  },
  iconRemove: {
    id: 'kollection.compose.icon_remove',
    defaultMessage: 'Remove icon',
  },
  iconError: {
    id: 'kollection.compose.icon_error',
    defaultMessage: "Couldn't upload that picture. Try another?",
  },
  redirects: {
    id: 'kollection.compose.redirects',
    defaultMessage: 'Where Kronk sends people back',
  },
  redirectsHint: {
    id: 'kollection.compose.redirects_hint',
    defaultMessage:
      'After someone says yes on Kronk, Kronk sends them back to the app at this address. The app’s maker knows it, for example https://pod.anthemos.org/signup/callback. One per line if it has several.',
  },
  scopes: {
    id: 'kollection.compose.scopes',
    defaultMessage: 'What it can see of people',
  },
  needed: {
    id: 'kollection.compose.needed',
    defaultMessage: 'An app needs a name.',
  },
  neededLink: {
    id: 'kollection.compose.needed_link',
    defaultMessage: 'An app needs a website.',
  },
  neededRedirect: {
    id: 'kollection.compose.needed_redirect',
    defaultMessage: 'Say where Kronk sends people back after they sign in.',
  },
  errorSave: {
    id: 'kollection.compose.error',
    defaultMessage: "Couldn't save the app. Try again?",
  },
  tagline: { id: 'kollection.compose.tagline', defaultMessage: 'Tagline' },
  taglineHint: {
    id: 'kollection.compose.tagline_hint',
    defaultMessage: 'One short line under its name.',
  },
  madeBy: { id: 'kollection.compose.made_by', defaultMessage: 'Made by' },
  category: { id: 'kollection.compose.category', defaultMessage: 'Category' },
  categoryNone: {
    id: 'kollection.compose.category_none',
    defaultMessage: 'No category',
  },
  platforms: {
    id: 'kollection.compose.platforms',
    defaultMessage: 'Works on',
  },
  cover: { id: 'kollection.compose.cover', defaultMessage: 'Add a cover' },
  coverRemove: {
    id: 'kollection.compose.cover_remove',
    defaultMessage: 'Remove cover',
  },
  screenshots: {
    id: 'kollection.compose.screenshots',
    defaultMessage: 'Screenshots',
  },
  screenshotsHint: {
    id: 'kollection.compose.screenshots_hint',
    defaultMessage:
      'Up to {max}, in the order they show. Remove one and add it again to move it to the end.',
  },
  screenshotsAdd: {
    id: 'kollection.compose.screenshots_add',
    defaultMessage: 'Add screenshots',
  },
  screenshotRemove: {
    id: 'kollection.compose.screenshot_remove',
    defaultMessage: 'Remove screenshot',
  },
  remove: {
    id: 'kollection.compose.remove',
    defaultMessage: 'Remove this app',
  },
  removeTitle: {
    id: 'kollection.app.remove_title',
    defaultMessage: 'Remove {name}?',
  },
  removeBody: {
    id: 'kollection.app.remove_body',
    defaultMessage:
      'It leaves Kollection, everyone connected to it is signed out of it, and its keys stop working. This can’t be undone.',
  },
  removeConfirm: { id: 'kollection.app.remove', defaultMessage: 'Remove' },
  removeError: {
    id: 'kollection.app.error',
    defaultMessage: 'That didn’t work. Try again?',
  },
});

// At most this many screenshots (KollectionApp::SCREENSHOTS_LIMIT).
const MAX_SCREENSHOTS = 6;

// A screenshot in the composer: an upload on its way (no id yet) or done.
interface Shot {
  key: string;
  id: string | null;
  preview: string;
}

// The server's own words for a refusal, else `fallback`.
const errorFrom = (e: unknown, fallback: string): string => {
  const said: unknown = isAxiosError(e)
    ? (e.response?.data as { error?: unknown } | undefined)?.error
    : null;
  return typeof said === 'string' ? said : fallback;
};

// "example.org" means https://example.org.
const withScheme = (url: string): string =>
  /^[a-z][a-z0-9+.-]*:/i.test(url) ? url : `https://${url}`;

const DEFAULT_SCOPES: KollectionScope[] = ['openid', 'profile'];

interface Props {
  // The app being changed. Absent for a new one.
  editId?: string;
  // Which part of it (editing only).
  part?: AppComposerPart;
  onCancel: () => void;
  onSaved: (app: ApiKollectionAppJSON) => void;
  // Removed (from editing): where to go now.
  onRemoved?: () => void;
}

export const AppComposer: React.FC<Props> = ({
  editId,
  part: editPart = 'details',
  onCancel,
  onSaved,
  onRemoved,
}) => {
  const intl = useIntl();
  const [confirmDialog, confirm] = useConfirmDialog();
  const part = editId ? editPart : 'start';

  const [tagline, setTagline] = useState('');
  // Whoever adds an app has usually made it, so a new one starts with your name.
  const myName = useAppSelector((state) => {
    const account = me ? state.accounts.get(me) : undefined;
    return account ? account.display_name || account.username : '';
  });
  const [madeBy, setMadeBy] = useState(editId ? '' : myName);
  const [category, setCategory] = useState<KollectionCategory | ''>('');
  const [platforms, setPlatforms] = useState<KollectionPlatform[]>([]);
  // As the icon: undefined untouched, null removed, a string an upload.
  const [coverId, setCoverId] = useState<string | null | undefined>();
  const [coverPreview, setCoverPreview] = useState<string | null>(null);
  const [coverBusy, setCoverBusy] = useState(false);
  const [shots, setShots] = useState<Shot[]>([]);
  // Whether the screenshots were touched: only then are they sent.
  const [shotsTouched, setShotsTouched] = useState(false);

  const [name, setName] = useState('');
  const [description, setDescription] = useState('');
  const [website, setWebsite] = useState('');
  const [download, setDownload] = useState('');
  // Its Android file: the one it has, a new one picked, or the one it has
  // marked to come off on save.
  const [apk, setApk] = useState<ApiKollectionApkJSON | null>(null);
  const [apkFile, setApkFile] = useState<File | null>(null);
  const [apkRemoved, setApkRemoved] = useState(false);
  const apkInput = useRef<HTMLInputElement>(null);
  // A new app once it is made, so saving again after a failed .apk upload
  // updates it rather than adding a second.
  const savedId = useRef(editId);
  // Whether it signs in with Kronk already: then it needs no website.
  const [signsIn, setSignsIn] = useState(false);
  const [redirects, setRedirects] = useState('');
  const [scopes, setScopes] = useState<KollectionScope[]>(DEFAULT_SCOPES);
  // undefined: untouched. null: removed. A string: an upload's id.
  const [iconId, setIconId] = useState<string | null | undefined>();
  const [iconPreview, setIconPreview] = useState<string | null>(null);
  const [iconBusy, setIconBusy] = useState(false);

  const [loading, setLoading] = useState(!!editId);
  const [loadError, setLoadError] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(
    () => () => {
      if (iconPreview?.startsWith('blob:')) URL.revokeObjectURL(iconPreview);
    },
    [iconPreview],
  );
  useEffect(
    () => () => {
      if (coverPreview?.startsWith('blob:')) URL.revokeObjectURL(coverPreview);
    },
    [coverPreview],
  );

  useEffect(() => {
    if (!editId) return;
    let cancelled = false;

    apiGetKollectionApp(editId)
      .then((app) => {
        if (cancelled) return undefined;
        setName(app.name);
        setTagline(app.tagline);
        setMadeBy(app.made_by);
        setCategory(isKollectionCategory(app.category) ? app.category : '');
        setPlatforms(app.platforms.filter(isKollectionPlatform));
        setCoverPreview(app.cover_url);
        setShots(
          (app.screenshots ?? []).map((shot) => ({
            key: shot.id,
            id: shot.id,
            preview: shot.preview_url,
          })),
        );
        setDescription(app.description);
        setWebsite(app.website ?? '');
        setDownload(app.download_url ?? '');
        setApk(app.apk);
        setSignsIn(app.signs_in);
        setRedirects((app.redirect_uris ?? []).join('\n'));
        setScopes(app.signs_in ? knownScopes(app.scopes) : DEFAULT_SCOPES);
        setIconPreview(app.icon_url);
        setLoading(false);
        return undefined;
      })
      .catch(() => {
        if (cancelled) return;
        setLoadError(true);
        setLoading(false);
      });

    return () => {
      cancelled = true;
    };
  }, [editId]);

  const handleName = useCallback<React.ChangeEventHandler<HTMLInputElement>>(
    (e) => {
      setName(e.target.value);
    },
    [],
  );
  const handleTagline = useCallback<React.ChangeEventHandler<HTMLInputElement>>(
    (e) => {
      setTagline(e.target.value);
    },
    [],
  );
  const handleMadeBy = useCallback<React.ChangeEventHandler<HTMLInputElement>>(
    (e) => {
      setMadeBy(e.target.value);
    },
    [],
  );
  const handleCategory = useCallback<
    React.ChangeEventHandler<HTMLSelectElement>
  >((e) => {
    const value = e.target.value;
    setCategory(isKollectionCategory(value) ? value : '');
  }, []);
  const handlePlatform = useCallback<
    React.ChangeEventHandler<HTMLInputElement>
  >((e) => {
    const value = e.target.value;
    const on = e.target.checked;
    setPlatforms((prev) =>
      KOLLECTION_PLATFORMS.filter((p) => (p === value ? on : prev.includes(p))),
    );
  }, []);
  const handleDescription = useCallback<
    React.ChangeEventHandler<HTMLTextAreaElement>
  >((e) => {
    setDescription(e.target.value);
  }, []);
  const handleWebsite = useCallback<React.ChangeEventHandler<HTMLInputElement>>(
    (e) => {
      setWebsite(e.target.value);
    },
    [],
  );
  const handleDownload = useCallback<
    React.ChangeEventHandler<HTMLInputElement>
  >((e) => {
    setDownload(e.target.value);
  }, []);
  const handleApkChoose = useCallback(() => {
    apkInput.current?.click();
  }, []);
  const handleApkFile = useCallback<React.ChangeEventHandler<HTMLInputElement>>(
    (e) => {
      const file = e.target.files?.[0];
      if (file) setApkFile(file);
      e.target.value = '';
    },
    [],
  );
  const handleApkRemove = useCallback(() => {
    setApkFile(null);
    setApkRemoved(true);
  }, []);
  const handleRedirects = useCallback<
    React.ChangeEventHandler<HTMLTextAreaElement>
  >((e) => {
    setRedirects(e.target.value);
  }, []);
  const handleScope = useCallback<React.ChangeEventHandler<HTMLInputElement>>(
    (e) => {
      const scope = e.target.value as KollectionScope;
      const on = e.target.checked;
      setScopes((prev) =>
        KOLLECTION_SCOPES.filter((s) => (s === scope ? on : prev.includes(s))),
      );
    },
    [],
  );

  const iconError = intl.formatMessage(messages.iconError);
  const handleIcon = useCallback(
    (files: File[]) => {
      const file = files[0];
      if (!file) return;

      setError(null);
      setIconBusy(true);
      setIconPreview(URL.createObjectURL(file));
      apiUploadListingMedia(file)
        .then((uploaded) => {
          setIconId(uploaded.id);
          return undefined;
        })
        .catch(() => {
          setIconPreview(null);
          setError(iconError);
        })
        .finally(() => {
          setIconBusy(false);
        });
    },
    [iconError],
  );
  const handleCover = useCallback(
    (files: File[]) => {
      const file = files[0];
      if (!file) return;

      setError(null);
      setCoverBusy(true);
      setCoverPreview(URL.createObjectURL(file));
      apiUploadListingMedia(file)
        .then((uploaded) => {
          setCoverId(uploaded.id);
          return undefined;
        })
        .catch(() => {
          setCoverPreview(null);
          setError(iconError);
        })
        .finally(() => {
          setCoverBusy(false);
        });
    },
    [iconError],
  );
  const handleCoverRemove = useCallback(() => {
    setCoverPreview(null);
    setCoverId(null);
  }, []);

  const handleShots = useCallback(
    (files: File[]) => {
      setError(null);
      setShotsTouched(true);
      const room = MAX_SCREENSHOTS - shots.length;
      files.slice(0, Math.max(room, 0)).forEach((file, i) => {
        const key = `new-${Date.now()}-${i}`;
        setShots((prev) => [
          ...prev,
          { key, id: null, preview: URL.createObjectURL(file) },
        ]);
        apiUploadListingMedia(file)
          .then((uploaded) => {
            setShots((prev) =>
              prev.map((s) => (s.key === key ? { ...s, id: uploaded.id } : s)),
            );
            return undefined;
          })
          .catch(() => {
            setShots((prev) => prev.filter((s) => s.key !== key));
            setError(iconError);
          });
      });
    },
    [shots.length, iconError],
  );
  const handleShotRemove = useCallback(
    (e: React.MouseEvent<HTMLButtonElement>) => {
      const key = e.currentTarget.dataset.key;
      setShotsTouched(true);
      setShots((prev) => prev.filter((s) => s.key !== key));
    },
    [],
  );
  const shotsBusy = shots.some((s) => s.id === null);

  const handleIconRemove = useCallback(() => {
    setIconPreview(null);
    setIconId(null);
  }, []);

  const canSubmit =
    !busy && !iconBusy && !coverBusy && !shotsBusy && !loading && !loadError;

  const errorSave = intl.formatMessage(messages.errorSave);
  const apkError = intl.formatMessage(messages.apkError);
  const handleSubmit = useCallback(() => {
    const redirectList = redirects
      .split(/\s+/)
      .map((line) => line.trim())
      .filter(Boolean);

    if (part === 'sign-in') {
      if (redirectList.length === 0) {
        setError(intl.formatMessage(messages.neededRedirect));
        return;
      }
    } else {
      if (name.trim() === '') {
        setError(intl.formatMessage(messages.needed));
        return;
      }
      if (!signsIn && website.trim() === '') {
        setError(intl.formatMessage(messages.neededLink));
        return;
      }
    }

    setBusy(true);
    setError(null);

    // Only what this part shows is sent; the rest stays as it is.
    const basics = {
      name: name.trim(),
      made_by: madeBy.trim(),
      website: website.trim() ? withScheme(website.trim()) : null,
      download_url: download.trim() ? withScheme(download.trim()) : null,
      ...(iconId !== undefined ? { icon_id: iconId } : {}),
    };
    const fields =
      part === 'sign-in'
        ? { sign_in: true, redirect_uris: redirectList.join('\n'), scopes }
        : part === 'start'
          ? basics
          : {
              ...basics,
              tagline: tagline.trim(),
              category: category || null,
              platforms,
              description: description.trim(),
              ...(coverId !== undefined ? { cover_id: coverId } : {}),
              ...(shotsTouched
                ? {
                    screenshot_ids: shots.flatMap((s) => (s.id ? [s.id] : [])),
                  }
                : {}),
            };

    void (async () => {
      let app: ApiKollectionAppJSON;
      try {
        app = savedId.current
          ? await apiUpdateKollectionApp(savedId.current, fields)
          : await apiCreateKollectionApp(fields);
        savedId.current = app.id;
      } catch (e: unknown) {
        setError(errorFrom(e, errorSave));
        setBusy(false);
        return;
      }

      try {
        if (apkFile) {
          app = await apiUploadKollectionApk(app.id, apkFile);
        } else if (apkRemoved && app.apk) {
          app = await apiRemoveKollectionApk(app.id);
        }
      } catch (e: unknown) {
        setError(errorFrom(e, apkError));
        setBusy(false);
        return;
      }
      onSaved(app);
    })();
  }, [
    intl,
    part,
    name,
    description,
    website,
    download,
    signsIn,
    redirects,
    scopes,
    iconId,
    coverId,
    shots,
    shotsTouched,
    tagline,
    madeBy,
    category,
    platforms,
    apkFile,
    apkRemoved,
    onSaved,
    errorSave,
    apkError,
  ]);

  const removeError = intl.formatMessage(messages.removeError);
  const handleRemove = useCallback(() => {
    if (!editId) return;

    void (async () => {
      const ok = await confirm({
        title: intl.formatMessage(messages.removeTitle, { name: name.trim() }),
        message: intl.formatMessage(messages.removeBody),
        confirmLabel: intl.formatMessage(messages.removeConfirm),
        destructive: true,
      });
      if (!ok) return;

      setBusy(true);
      setError(null);
      try {
        await apiRemoveKollectionApp(editId);
        onRemoved?.();
      } catch {
        setError(removeError);
        setBusy(false);
      }
    })();
  }, [confirm, editId, intl, name, onRemoved, removeError]);

  const iconPicker = iconPreview ? (
    <div className='kollection-composer__picture'>
      <img
        src={iconPreview}
        alt=''
        className='kollection-composer__icon-preview'
      />
      <button
        type='button'
        className='kollection-composer__remove'
        onClick={handleIconRemove}
        disabled={busy || iconBusy}
        aria-label={intl.formatMessage(messages.iconRemove)}
      >
        ×
      </button>
    </div>
  ) : (
    <PhotoDropZone
      onFiles={handleIcon}
      multiple={false}
      disabled={busy || iconBusy}
      label={intl.formatMessage(messages.icon)}
    />
  );

  const nameField = (
    <ComposeTitle
      value={name}
      onChange={handleName}
      placeholder={intl.formatMessage(messages.namePlaceholder)}
      aria-label={intl.formatMessage(messages.name)}
      maxLength={60}
    />
  );

  const shownApk = apkFile
    ? { name: apkFile.name, size: apkFile.size }
    : apk && !apkRemoved
      ? { name: apk.file_name, size: apk.size }
      : null;

  const linkFields = (
    <>
      <ComposeField
        label={<FormattedMessage {...messages.website} />}
        hint={<FormattedMessage {...messages.websiteHint} />}
      >
        <ComposeInput
          type='url'
          inputMode='url'
          value={website}
          onChange={handleWebsite}
          placeholder='https://'
          maxLength={2000}
        />
      </ComposeField>

      <ComposeField
        label={<FormattedMessage {...messages.download} />}
        hint={<FormattedMessage {...messages.downloadHint} />}
      >
        <ComposeInput
          type='url'
          inputMode='url'
          value={download}
          onChange={handleDownload}
          placeholder='https://'
          maxLength={2000}
        />
      </ComposeField>

      <ComposeField
        label={<FormattedMessage {...messages.apk} />}
        hint={<FormattedMessage {...messages.apkHint} />}
      >
        <input
          ref={apkInput}
          type='file'
          accept='.apk,application/vnd.android.package-archive'
          onChange={handleApkFile}
          hidden
        />
        {shownApk && (
          <div className='kollection-composer__apk'>
            <span className='kollection-composer__apk-name'>
              {shownApk.name}
            </span>
            <span className='kollection-composer__apk-size'>
              {intl.formatMessage(messages.apkSize, {
                size: (shownApk.size / 1_000_000).toFixed(1),
              })}
            </span>
            <button
              type='button'
              className='kollection-composer__remove'
              onClick={handleApkRemove}
              disabled={busy}
              aria-label={intl.formatMessage(messages.apkRemove)}
            >
              ×
            </button>
          </div>
        )}
        <KornerPill
          label={intl.formatMessage(
            shownApk ? messages.apkReplace : messages.apkChoose,
          )}
          onClick={handleApkChoose}
          disabled={busy}
        />
      </ComposeField>
    </>
  );

  const title =
    part === 'start'
      ? messages.titleNew
      : part === 'sign-in'
        ? messages.titleSignIn
        : messages.titleEdit;
  const subtitle =
    part === 'start'
      ? messages.subtitle
      : part === 'sign-in' && !signsIn
        ? messages.signInSubtitle
        : null;
  const submit =
    part === 'start'
      ? messages.add
      : part === 'sign-in' && !signsIn
        ? messages.setUp
        : messages.save;

  return (
    <ComposeShell
      korner='kollection'
      label={intl.formatMessage(title)}
      subtitle={subtitle ? intl.formatMessage(subtitle) : undefined}
      submitLabel={intl.formatMessage(submit)}
      submittingLabel={intl.formatMessage(messages.saving)}
      submitting={busy}
      canSubmit={canSubmit}
      onSubmit={handleSubmit}
      onCancel={onCancel}
      konnect={null}
      footerStart={
        part === 'details' ? (
          <KornerPill
            variant='destructive'
            label={intl.formatMessage(messages.remove)}
            onClick={handleRemove}
            disabled={busy}
          />
        ) : undefined
      }
    >
      {confirmDialog}
      {loading && <LoadingState label={intl.formatMessage(messages.loading)} />}
      {loadError && (
        <ComposeHint error>
          <FormattedMessage {...messages.loadError} />
        </ComposeHint>
      )}

      {!loading && !loadError && part === 'start' && (
        <>
          <div className='kollection-composer__pictures'>
            <div className='kollection-composer__icon'>{iconPicker}</div>
          </div>
          {nameField}
          {linkFields}
        </>
      )}

      {!loading && !loadError && part === 'details' && (
        <>
          {/* The icon and the cover side by side, the same height. */}
          <div className='kollection-composer__pictures'>
            <div className='kollection-composer__icon'>{iconPicker}</div>

            <div className='kollection-composer__cover'>
              {coverPreview ? (
                <div className='kollection-composer__picture'>
                  <img
                    src={coverPreview}
                    alt=''
                    className='kollection-composer__cover-preview'
                  />
                  <button
                    type='button'
                    className='kollection-composer__remove'
                    onClick={handleCoverRemove}
                    disabled={busy || coverBusy}
                    aria-label={intl.formatMessage(messages.coverRemove)}
                  >
                    ×
                  </button>
                </div>
              ) : (
                <PhotoDropZone
                  onFiles={handleCover}
                  multiple={false}
                  disabled={busy || coverBusy}
                  label={intl.formatMessage(messages.cover)}
                />
              )}
            </div>
          </div>

          {nameField}

          <ComposeField
            label={<FormattedMessage {...messages.tagline} />}
            hint={<FormattedMessage {...messages.taglineHint} />}
          >
            <ComposeInput
              value={tagline}
              onChange={handleTagline}
              maxLength={100}
            />
          </ComposeField>

          <ComposeBody
            value={description}
            onChange={handleDescription}
            placeholder={intl.formatMessage(messages.descriptionPlaceholder)}
            aria-label={intl.formatMessage(messages.description)}
            maxLength={4000}
            rows={5}
          />

          <ComposeSection
            title={<FormattedMessage {...messages.screenshots} />}
          >
            <ComposeHint>
              <FormattedMessage
                {...messages.screenshotsHint}
                values={{ max: MAX_SCREENSHOTS }}
              />
            </ComposeHint>
            {shots.length > 0 && (
              <ul className='kollection-composer__shots'>
                {shots.map((shot) => (
                  <li key={shot.key} className='kollection-composer__shot'>
                    <img src={shot.preview} alt='' />
                    <button
                      type='button'
                      className='kollection-composer__remove'
                      data-key={shot.key}
                      onClick={handleShotRemove}
                      disabled={busy}
                      aria-label={intl.formatMessage(messages.screenshotRemove)}
                    >
                      ×
                    </button>
                  </li>
                ))}
              </ul>
            )}
            {shots.length < MAX_SCREENSHOTS && (
              <PhotoDropZone
                onFiles={handleShots}
                multiple
                disabled={busy}
                label={intl.formatMessage(messages.screenshotsAdd)}
              />
            )}
          </ComposeSection>

          <ComposeRow>
            <ComposeField label={<FormattedMessage {...messages.madeBy} />}>
              <ComposeInput
                value={madeBy}
                onChange={handleMadeBy}
                maxLength={80}
              />
            </ComposeField>
            <ComposeField label={<FormattedMessage {...messages.category} />}>
              <ComposeSelect value={category} onChange={handleCategory}>
                <option value=''>
                  {intl.formatMessage(messages.categoryNone)}
                </option>
                {KOLLECTION_CATEGORIES.map((value) => (
                  <option key={value} value={value}>
                    {intl.formatMessage(categoryMessages[value])}
                  </option>
                ))}
              </ComposeSelect>
            </ComposeField>
          </ComposeRow>

          <p className='compose-field__label'>
            <FormattedMessage {...messages.platforms} />
          </p>
          {KOLLECTION_PLATFORMS.map((platform) => (
            <ComposeCheck
              key={platform}
              value={platform}
              label={intl.formatMessage(platformMessages[platform])}
              checked={platforms.includes(platform)}
              onChange={handlePlatform}
            />
          ))}

          {linkFields}
        </>
      )}

      {!loading && !loadError && part === 'sign-in' && (
        <>
          <ComposeField
            label={<FormattedMessage {...messages.redirects} />}
            hint={<FormattedMessage {...messages.redirectsHint} />}
          >
            <ComposeTextarea
              value={redirects}
              onChange={handleRedirects}
              placeholder='https://'
              rows={3}
              spellCheck={false}
              autoCapitalize='off'
            />
          </ComposeField>

          <p className='compose-field__label'>
            <FormattedMessage {...messages.scopes} />
          </p>
          {KOLLECTION_SCOPES.map((scope) => (
            <ComposeCheck
              key={scope}
              value={scope}
              label={intl.formatMessage(scopeMessages[scope])}
              hint={scope}
              checked={scopes.includes(scope)}
              onChange={handleScope}
            />
          ))}
        </>
      )}

      {error && <ComposeHint error>{error}</ComposeHint>}
    </ComposeShell>
  );
};
