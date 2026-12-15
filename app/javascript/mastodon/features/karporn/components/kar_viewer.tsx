import { useCallback, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { Link, useHistory } from 'react-router-dom';

import EditIcon from '@/material-icons/400-24px/edit.svg?react';
import LocationOnIcon from '@/material-icons/400-24px/location_on.svg?react';
import { apiDeleteKar } from 'mastodon/api/karporn';
import type { ApiKarJSON } from 'mastodon/api_types/karporn';
import { AttachmentSection } from 'mastodon/components/attachment_section';
import { Avatar } from 'mastodon/components/avatar';
import { Icon } from 'mastodon/components/icon';
import { LinkifiedText } from 'mastodon/components/linkified_text';
import { useRegisterPageAction } from 'mastodon/features/ui/components/page_action_context';
import { useConfirmThen } from 'mastodon/hooks/useConfirmDialog';
import { createAccountFromServerJSON } from 'mastodon/models/account';

import { KarComposer } from './kar_composer';

const messages = defineMessages({
  description: {
    id: 'karporn.viewer.description',
    defaultMessage: 'About this car',
  },
  emptyPhotos: {
    id: 'karporn.viewer.empty_photos',
    defaultMessage: 'No photos yet.',
  },
  photos: {
    id: 'karporn.viewer.photos_count',
    defaultMessage: '{count, plural, one {# photo} other {# photos}}',
  },
  editKar: { id: 'karporn.page_action.edit', defaultMessage: 'Edit car' },
  deleteConfirm: {
    id: 'karporn.viewer.delete_confirm',
    defaultMessage:
      'Delete this car post and all its photos? This is permanent.',
  },
  openInMap: {
    id: 'karporn.viewer.open_in_map',
    defaultMessage: 'Open in Map',
  },
  locationTagged: {
    id: 'karporn.viewer.location_tagged',
    defaultMessage: 'Location tagged',
  },
  visibilityPublic: {
    id: 'karporn.viewer.visibility_public',
    defaultMessage: 'Kronk',
  },
  visibilityOrbit: {
    id: 'karporn.viewer.visibility_orbit',
    defaultMessage: 'Orbit',
  },
  visibilityMates: {
    id: 'karporn.viewer.visibility_mates',
    defaultMessage: 'Mates',
  },
  visibilitySelfOnly: {
    id: 'karporn.viewer.visibility_self_only',
    defaultMessage: 'Just me',
  },
});

const VISIBILITY_LABEL = {
  public: messages.visibilityPublic,
  orbit: messages.visibilityOrbit,
  mates: messages.visibilityMates,
  self_only: messages.visibilitySelfOnly,
} as const;

interface Props {
  kar: ApiKarJSON;
  onChange?: (kar: ApiKarJSON) => void;
}

export const KarViewer: React.FC<Props> = ({ kar, onChange }) => {
  const intl = useIntl();
  const [confirmDialog, confirmThen] = useConfirmThen();
  const history = useHistory();
  const [deleting, setDeleting] = useState(false);
  const [editing, setEditing] = useState(false);

  // Edit lives in the Ж menu (docs/design.md): the owner gets an Edit
  // car moon, opening the create composer in edit mode. Delete sits at
  // the foot of that form; there is no inline Edit or Delete here.
  const handleStartEdit = useCallback(() => {
    setEditing(true);
  }, []);
  const handleEditCancel = useCallback(() => {
    setEditing(false);
  }, []);
  const handleUpdated = useCallback(
    (updated: ApiKarJSON) => {
      onChange?.(updated);
      setEditing(false);
    },
    [onChange],
  );
  useRegisterPageAction(
    {
      key: 'edit',
      label: intl.formatMessage(messages.editKar),
      icon: EditIcon,
      iconId: 'edit',
    },
    handleStartEdit,
    kar.is_owner && !editing,
  );

  const handleDelete = useCallback(() => {
    if (deleting) return;
    confirmThen(intl.formatMessage(messages.deleteConfirm), 'delete', () => {
      setDeleting(true);
      void (async () => {
        try {
          await apiDeleteKar(kar.id);
          history.replace('/hub/karporn');
        } catch {
          setDeleting(false);
        }
      })();
    });
  }, [deleting, intl, kar.id, history, confirmThen]);

  const ownerAccount = createAccountFromServerJSON(kar.owner);
  const hasCoords = kar.location?.lat != null && kar.location.lng != null;

  return (
    <article className='karporn-viewer'>
      {confirmDialog}
      <header className='karporn-viewer__header'>
        <h1 className='karporn-viewer__title'>{kar.title}</h1>
        <div className='karporn-viewer__meta'>
          <span>
            {kar.year} {kar.make} {kar.model}
          </span>
          <span aria-hidden>·</span>
          <span>
            {intl.formatMessage(messages.photos, { count: kar.photo_count })}
          </span>
          <span aria-hidden>·</span>
          <span>{intl.formatMessage(VISIBILITY_LABEL[kar.visibility])}</span>
        </div>
        {/* Where it is shows once: as its Place's card in Konnected when
            it has one (decisions.md, 2026-10-27). */}
        {kar.location && !kar.place_id && (
          <div className='karporn-viewer__location'>
            <Icon id='location_on' icon={LocationOnIcon} />
            <span>
              {kar.location.label ??
                intl.formatMessage(messages.locationTagged)}
            </span>
            {hasCoords && (
              <Link
                to={`/hub/map?lat=${kar.location.lat}&lng=${kar.location.lng}`}
                className='karporn-viewer__location-link'
              >
                {intl.formatMessage(messages.openInMap)}
              </Link>
            )}
          </div>
        )}
        <div className='karporn-viewer__owner'>
          <Avatar account={ownerAccount} size={24} />
          <span>@{kar.owner.acct}</span>
        </div>
      </header>

      {/* What it's Konnected to, as small squares under its title, as on a
          projekt (Tal, 2026-12-15). */}
      <AttachmentSection
        korner='karporn'
        recordId={kar.id}
        canManage={kar.is_owner}
        squares
      />

      {kar.cover_url && (
        <img className='karporn-viewer__cover' src={kar.cover_url} alt='' />
      )}

      {kar.photos.length === 0 ? (
        <p className='karporn-viewer__empty'>
          {intl.formatMessage(messages.emptyPhotos)}
        </p>
      ) : (
        <ul className='karporn-viewer__grid'>
          {kar.photos.map((photo) => (
            <li key={photo.id} className='karporn-viewer__grid-item'>
              {photo.url ? (
                <img src={photo.url} alt={photo.caption ?? ''} />
              ) : (
                <div className='karporn-viewer__grid-item--dark' />
              )}
              {photo.caption && (
                <figcaption className='karporn-viewer__caption'>
                  {photo.caption}
                </figcaption>
              )}
            </li>
          ))}
        </ul>
      )}

      {kar.description && (
        <section className='karporn-viewer__description'>
          <h2>{intl.formatMessage(messages.description)}</h2>
          <p>
            <LinkifiedText text={kar.description} />
          </p>
        </section>
      )}

      {/* A Konnected record with something to show (a Place's map) keeps a
          card of its own; its square is under the title. */}
      <AttachmentSection
        korner='karporn'
        recordId={kar.id}
        cardsOnly
      />

      {editing && (
        <KarComposer
          kar={kar}
          onCancel={handleEditCancel}
          onUpdated={handleUpdated}
          onDelete={handleDelete}
          deleting={deleting}
        />
      )}
    </article>
  );
};
