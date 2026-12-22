import { useCallback, useEffect, useMemo, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { Link } from 'react-router-dom';

import { importFetchedStatuses } from 'mastodon/actions/importer';
import { openModal } from 'mastodon/actions/modal';
import { albumPath, apiGetAlbum } from 'mastodon/api/albutts';
import type { ApiAttachmentJSON } from 'mastodon/api/attachments';
import { apiFtdChat, apiFtdProject } from 'mastodon/api/freethedream';
import type { ApiKrewActivityJSON, ApiKrewJSON } from 'mastodon/api/krew';
import {
  apiGetKrew,
  apiGetKrewActivity,
  apiGetKrewMembers,
} from 'mastodon/api/krew';
import type { ApiAccountJSON } from 'mastodon/api_types/accounts';
import type { ApiAlbumJSON } from 'mastodon/api_types/albutts';
import type { FtdProject } from 'mastodon/api_types/freethedream';
import { KornerPill } from 'mastodon/components/korner_pill';
import { PeopleRow } from 'mastodon/components/people_row';
import { PhotoTile } from 'mastodon/features/albutts/components/album_detail';
import { ContributeComposer } from 'mastodon/features/albutts/components/contribute_composer';
import { Updates } from 'mastodon/features/freethedream/components/updates';
import { Wheel } from 'mastodon/features/freethedream/components/wheel';
import { KrewChat } from 'mastodon/features/krew/krew_chat';
import { KuddleFrame } from 'mastodon/features/live/kuddle_frame';
import { useAppDispatch } from 'mastodon/store';

// What an event is part of, and the spaces Konnected to it, live on its
// page (Tal, 2026-12-22: "instead of linking to the other pages, there
// should be an embeddedness of the konnected spaces into the event page";
// decisions.md). A Krew or projekt it belongs to is named under its title,
// "Part of …", and peeked into lower down: the Krew's faces and its chat,
// the projekt's wheel and what's new. A Kuddle is its call; an album its
// photos, to look through, react to and add to. Each shows
// only to someone who can see it: the Konnections come from the
// attachments API, which leaves out what the viewer can't see, and each
// space's own API answers only them. Their squares at the top jump here.

const messages = defineMessages({
  partOf: { id: 'event.part_of', defaultMessage: 'Part of {spaces}' },
  inKrew: {
    id: 'event.spaces.in_krew',
    defaultMessage:
      '{count, plural, one {# in this Krew} other {# in this Krew}}',
  },
  openKrew: { id: 'event.spaces.open_krew', defaultMessage: 'Open the Krew' },
  openProjekt: {
    id: 'event.spaces.open_projekt',
    defaultMessage: 'Open the projekt',
  },
  addPhotos: { id: 'event.spaces.add_photos', defaultMessage: 'Add photos' },
  noPhotos: { id: 'event.spaces.no_photos', defaultMessage: 'No photos yet.' },
  allPhotos: {
    id: 'event.spaces.all_photos',
    defaultMessage: 'See all {count} photos',
  },
  openAlbum: {
    id: 'event.spaces.open_album',
    defaultMessage: 'Open the album',
  },
});

// How many of an album's photos the event shows; the rest are a tap away.
const ALBUM_PHOTOS = 12;

export interface EventSpace {
  slug: 'krew' | 'freethedream' | 'huddle' | 'albutts';
  id: string;
  title: string;
  url: string | null;
  link: string;
}

// Where each space's section is, for its square.
export const eventSpaceSectionId = (space: { slug: string; id: string }) =>
  `event-space-${space.slug}-${space.id}`;

const SLUGS = new Set<string>(['krew', 'freethedream', 'huddle', 'albutts']);

// The Krews, projekts and Kuddles at the far end of `links` from the
// event `eventId`, in the order they were Konnected.
export const eventSpaces = (
  links: ApiAttachmentJSON[],
  eventId: string,
): EventSpace[] => {
  const seen = new Set<string>();
  return links.flatMap((link) => {
    const other =
      link.source_slug === 'kalendar' && link.source_id === eventId
        ? link.target
        : link.source;
    const slug = other.slug;
    if (!SLUGS.has(slug) || !other.id || other.missing) return [];
    const key = `${slug}:${other.id}`;
    if (seen.has(key)) return [];
    seen.add(key);
    return [
      {
        slug: slug as EventSpace['slug'],
        id: other.id,
        title: other.title ?? '',
        url: other.url,
        link: link.id,
      },
    ];
  });
};

// "Part of Mayhem New Years · Mayhem 2027", under the event's title.
export const EventPartOf: React.FC<{ spaces: EventSpace[] }> = ({ spaces }) => {
  const intl = useIntl();
  const homes = spaces.filter(
    (s) => s.slug === 'krew' || s.slug === 'freethedream',
  );
  if (homes.length === 0) return null;

  const names = homes.map((space, i) => (
    <span key={`${space.slug}-${space.id}`}>
      {i > 0 && ' · '}
      {space.url ? (
        <Link to={space.url}>{space.title}</Link>
      ) : (
        <span>{space.title}</span>
      )}
    </span>
  ));

  return (
    <p className='event-spaces__part-of'>
      {intl.formatMessage(messages.partOf, { spaces: names })}
    </p>
  );
};

// Loads `load` for `id`; null until it answers, and if it can't (a space
// the viewer may not see answers 404, so its section stays away).
const useLoaded = <T,>(id: string, load: (id: string) => Promise<T>) => {
  const [data, setData] = useState<T | null>(null);
  useEffect(() => {
    let live = true;
    setData(null);
    load(id)
      .then((next) => {
        if (live) setData(next);
        return undefined;
      })
      .catch(() => undefined);
    return () => {
      live = false;
    };
  }, [id, load]);
  return data;
};

const noop = () => undefined;

const KrewSpace: React.FC<{ space: EventSpace }> = ({ space }) => {
  const intl = useIntl();
  const krew = useLoaded<ApiKrewJSON>(space.id, apiGetKrew);
  // Its faces, as the Krew page draws them (the Krew's own JSON has none).
  const members = useLoaded<ApiAccountJSON[]>(space.id, apiGetKrewMembers);
  const member = !!krew?.viewer_role;
  const chatOn = !!krew?.korners.includes('nudges');
  const [activity, setActivity] = useState<ApiKrewActivityJSON | null>(null);

  useEffect(() => {
    setActivity(null);
    if (!member || !chatOn) return undefined;
    let live = true;
    apiGetKrewActivity(space.id)
      .then((next) => {
        if (live) setActivity(next);
        return undefined;
      })
      .catch(() => undefined);
    return () => {
      live = false;
    };
  }, [space.id, member, chatOn]);

  if (!krew) return null;

  return (
    <section className='event-spaces__space' id={eventSpaceSectionId(space)}>
      <h3 className='korner-section-heading'>
        {space.url ? <Link to={space.url}>{krew.name}</Link> : krew.name}
      </h3>
      {members && members.length > 0 && (
        <div className='event-spaces__faces'>
          <PeopleRow
            people={members}
            total={krew.member_count}
            linked={false}
          />
          <span>
            {intl.formatMessage(messages.inKrew, { count: krew.member_count })}
          </span>
        </div>
      )}
      {activity && (
        <KrewChat
          conversationId={activity.chat.conversation_id}
          onRead={noop}
        />
      )}
      {space.url && (
        <Link className='event-spaces__open' to={space.url}>
          {intl.formatMessage(messages.openKrew)}
        </Link>
      )}
    </section>
  );
};

const ProjektSpace: React.FC<{ space: EventSpace }> = ({ space }) => {
  const intl = useIntl();
  const project = useLoaded<FtdProject>(space.id, apiFtdProject);
  const member = project?.membership === 'member';
  const chatOn = !!project?.spaces.includes('nudges');
  const [chat, setChat] = useState<string | null>(null);

  useEffect(() => {
    setChat(null);
    if (!member || !chatOn) return undefined;
    let live = true;
    apiFtdChat(space.id)
      .then((next) => {
        if (live) setChat(next.conversation_id);
        return undefined;
      })
      .catch(() => undefined);
    return () => {
      live = false;
    };
  }, [space.id, member, chatOn]);

  if (!project) return null;

  return (
    <section className='event-spaces__space' id={eventSpaceSectionId(space)}>
      <h3 className='korner-section-heading'>
        {space.url ? (
          <Link to={space.url}>{project.title}</Link>
        ) : (
          project.title
        )}
      </h3>
      {project.top && project.sections.length > 0 && (
        <Wheel title={project.title} spokes={project.sections} />
      )}
      {project.top && (
        <Updates
          updates={project.updates}
          hereId={project.id}
          rootId={project.root.id}
        />
      )}
      {chat && <KrewChat conversationId={chat} onRead={noop} />}
      {space.url && (
        <Link className='event-spaces__open' to={space.url}>
          {intl.formatMessage(messages.openProjekt)}
        </Link>
      )}
    </section>
  );
};

// An album, live (phase 2, 2026-12-22): its photos in the album's own grid,
// each opening the lightbox and taking froths and replies, and Add photos
// for whoever may add to it. The first dozen; the album has the rest.
const AlbumSpace: React.FC<{ space: EventSpace }> = ({ space }) => {
  const intl = useIntl();
  const dispatch = useAppDispatch();
  const [album, setAlbum] = useState<ApiAlbumJSON | null>(null);
  const [adding, setAdding] = useState(false);

  const load = useCallback(() => {
    apiGetAlbum(space.id)
      .then((next) => {
        setAlbum(next);
        return undefined;
      })
      .catch(() => undefined);
  }, [space.id]);
  useEffect(load, [load]);

  // Each photo's reactions bar reads its post from the store.
  useEffect(() => {
    if (album)
      dispatch(importFetchedStatuses(album.photos.map((p) => p.status)));
  }, [dispatch, album]);

  const openPhoto = useCallback(
    (photoId: string) => {
      if (!album) return;
      dispatch(
        openModal({
          modalType: 'ALBUM_LIGHTBOX',
          modalProps: {
            album,
            initialPhotoId: photoId,
            onAlbumChanged: setAlbum,
          },
        }),
      );
    },
    [album, dispatch],
  );
  const openAdding = useCallback(() => {
    setAdding(true);
  }, []);
  const closeAdding = useCallback(() => {
    setAdding(false);
  }, []);
  const handleAdded = useCallback(() => {
    setAdding(false);
    load();
  }, [load]);

  if (!album) return null;
  const path = albumPath(album);
  const shown = album.photos.slice(0, ALBUM_PHOTOS);

  return (
    <section className='event-spaces__space' id={eventSpaceSectionId(space)}>
      <h3 className='korner-section-heading'>
        <Link to={path}>{album.title}</Link>
      </h3>
      {shown.length === 0 ? (
        <p className='event-spaces__empty'>
          {intl.formatMessage(messages.noPhotos)}
        </p>
      ) : (
        <ul className='albutts-detail__grid'>
          {shown.map((photo) => (
            <PhotoTile
              key={photo.id}
              photo={photo}
              onOpen={openPhoto}
              selecting={false}
              selected={false}
            />
          ))}
        </ul>
      )}
      <div className='event-spaces__actions'>
        {album.can_contribute && (
          <KornerPill
            label={intl.formatMessage(messages.addPhotos)}
            onClick={openAdding}
          />
        )}
        <Link className='event-spaces__open' to={path}>
          {album.photos.length > shown.length
            ? intl.formatMessage(messages.allPhotos, {
                count: album.photos.length,
              })
            : intl.formatMessage(messages.openAlbum)}
        </Link>
      </div>
      {adding && (
        <ContributeComposer
          albumId={album.id}
          canEditAlbum={album.can_manage ?? album.is_owner}
          albumDescription={album.description ?? ''}
          onCancel={closeAdding}
          onContributed={handleAdded}
        />
      )}
    </section>
  );
};

// The live sections, below the event's own: each Krew, projekt and Kuddle
// it is Konnected to. `skipKuddle` is the call the page already shows.
export const EventSpaces: React.FC<{
  spaces: EventSpace[];
  skipKuddle?: string | null;
}> = ({ spaces, skipKuddle }) => {
  const shown = useMemo(
    () => spaces.filter((s) => !(s.slug === 'huddle' && s.id === skipKuddle)),
    [spaces, skipKuddle],
  );
  if (shown.length === 0) return null;

  return (
    <div className='event-spaces'>
      {shown.map((space) => {
        const key = eventSpaceSectionId(space);
        if (space.slug === 'krew') return <KrewSpace key={key} space={space} />;
        if (space.slug === 'freethedream')
          return <ProjektSpace key={key} space={space} />;
        if (space.slug === 'albutts')
          return <AlbumSpace key={key} space={space} />;
        return (
          <section className='event-spaces__space' id={key} key={key}>
            <KuddleFrame roomId={space.id} />
          </section>
        );
      })}
    </div>
  );
};
