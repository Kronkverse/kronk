import { useCallback, useEffect, useMemo, useState } from 'react';

import { FormattedMessage, defineMessages, useIntl } from 'react-intl';

import { Link } from 'react-router-dom';

import AddIcon from '@/material-icons/400-24px/add.svg?react';
import CloseIcon from '@/material-icons/400-24px/close.svg?react';
import EditIcon from '@/material-icons/400-24px/edit.svg?react';
import LinkIcon from '@/material-icons/400-24px/link.svg?react';
import LinkOffIcon from '@/material-icons/400-24px/link_off.svg?react';
import type {
  ApiAttachmentJSON,
  AttachmentEndpointPreview,
  AudienceFollowsEnd,
} from 'mastodon/api/attachments';
import { apiUpdateAttachmentAudience } from 'mastodon/api/attachments';
import { AttachmentPicker } from 'mastodon/components/attachment_picker';
import {
  AUDIENCE_FOLLOWERS,
  AudienceMarker,
  audienceMismatch,
  audienceText,
  krewNames,
} from 'mastodon/components/audience_marker';
import { Icon } from 'mastodon/components/icon';
import { KonnectedCard, hasCard } from 'mastodon/components/konnected_card';
import { useAttachTargets } from 'mastodon/hooks/useAttachTargets';
import { useAttachments } from 'mastodon/hooks/useAttachments';
import { useConfirmThen } from 'mastodon/hooks/useConfirmDialog';
import { useKorner } from 'mastodon/hooks/useKorner';
import { useKornerIcon } from 'mastodon/hooks/useKornerIcon';
import { useRecordName } from 'mastodon/hooks/useRecordName';
import { serverError } from 'mastodon/utils/api_error';

// AttachmentSection — the "Konnected" block on every korner detail page
// (docs/korners/adding_a_korner.md (Korner attachments) §4.2): what this
// record is Konnected to, both ways, each as the other record's korner icon
// over its title in the shared space tiles (`_space_tiles.scss`, the Krew
// page's Spaces look). One tile per record, however many links join the
// two. A record with something to show is a card instead, above the tiles
// (`<KonnectedCard>`: a Place's map, an album's photos, an event's date;
// decisions.md, 2026-10-26). `<KornerDetail attached={…}>` mounts it. In the code a Konnection is
// still an attachment (`korner_attachments`); Konnect is its name on screen
// (decisions.md, 2026-10-22), as froth is a favourite's.
//
// Whoever looks after the record (`canManage`, the caller's call) gets a
// Konnect tile at the end of the grid and a × on each tile. A page can let a
// wider circle Konnect (`canKonnect`: anyone in a projekt, Tal, 2026-12-13);
// they get the × only on the links they made (`mine`), and no Same as.
//
// Audience (docs/design.md, Konnect, "Same as"; decisions.md, 2026-10-25):
// every tile says who sees its record, and the one this record's audience
// follows says "Same as". Whoever looks after a record that can follow
// gets a link button beside the × on each tile it could follow ("Make
// audience the same") or does ("Stop following"), each confirmed with what
// changes, and a line under the grid for each Konnected record whose
// people can't open this one ("Growers can't open Harvest photos"), with
// "Make it Same as …" where that would mend it. Every record is named with
// what it is ("the Ember event"), since a situation's records often share a
// title (hooks/useRecordName; decisions.md, 2026-10-26). Pages of records that
// can't follow (an event, a Krew) get the markers only.
//
// The picker it opens leaves out what is Konnected already. A Diskonnect or
// a Same as change that fails says why, under the grid. A page that shows
// the record's own audience passes `onAudienceChange` to fetch it again
// after Same as is set or cleared here.
//
// Renders nothing when there is nothing to show and nothing to add, so a
// detail page with no Konnections stays clean.
//
// `squares` draws it under a page's title instead (Tal, 2026-11-26: "as
// smaller soft edged squares with the icon of the konnected space", the way
// a page's people are a row of faces): no heading, each record a square with
// its space's icon, named on hover and to screen readers, and Konnect a +
// square at the end. Whoever looks after the record gets a pencil square
// that shows the × and Same as on each square, and the notes, while it's on;
// a square has no room for its audience marker. Records with a card are
// squares too; `cardsOnly` is a second instance in the page's body that
// shows just their sections (`cardsApart`), so a Place's map keeps its own.

const messages = defineMessages({
  konnect: { id: 'attachment_section.konnect', defaultMessage: 'Konnect' },
  konnected: {
    id: 'attachment_section.heading_konnected',
    defaultMessage: 'Konnected',
  },
  edit: {
    id: 'attachment_section.edit',
    defaultMessage: 'Change what’s Konnected',
  },
  diskonnect: {
    id: 'attachment_section.diskonnect',
    defaultMessage: 'Diskonnect {title}',
  },
  follow: {
    id: 'attachment_section.follow',
    defaultMessage: 'Make audience the same as {title}',
  },
  unfollow: {
    id: 'attachment_section.unfollow',
    defaultMessage: 'Stop following {title}',
  },
  followConfirm: {
    id: 'attachment_section.follow_confirm',
    defaultMessage:
      '{own} will be seen by {audience}, the same as {other}, and change when it does.',
  },
  unfollowConfirm: {
    id: 'attachment_section.unfollow_confirm',
    defaultMessage:
      '{own} stops following {other}’s audience and keeps the one it has now: {audience}.',
  },
  followError: {
    id: 'attachment_section.follow_error',
    defaultMessage: 'Couldn’t change who sees it: {reason}',
  },
  diskonnectError: {
    id: 'attachment_section.diskonnect_error',
    defaultMessage: 'Couldn’t Diskonnect {title}: {reason}',
  },
  krewsCantOpen: {
    id: 'attachment_section.krews_cant_open',
    defaultMessage: '{krews} can’t open {own}.',
  },
  notEveryoneCanOpen: {
    id: 'attachment_section.not_everyone_can_open',
    defaultMessage: 'Not everyone who sees {other} can open {own}.',
  },
  makeSame: {
    id: 'attachment_section.make_same',
    defaultMessage: 'Make it Same as {other}',
  },
});

interface AttachmentSectionProps {
  korner: string;
  recordId: string | number | null | undefined;
  canManage?: boolean;
  // Who may open Konnect, when wider than `canManage` (anyone in a
  // projekt). Left out, it is `canManage`.
  canKonnect?: boolean;
  // Heading override. Defaults to "Konnected".
  heading?: React.ReactNode;
  // Records the page already shows in its own way (an emergence's event
  // card shows its Kalendar event), left out here so they don't show
  // twice. Each is the record's korner slug and id.
  exclude?: AttachmentExclude[];
  // Whole korners the page shows in its own way (a Krew's Albutts and
  // Kalendar tiles list its albums and events).
  excludeSlugs?: string[];
  // Tiles the page puts first in the same grid (a Krew's spaces), so a page
  // has one section of tiles rather than two.
  leading?: React.ReactNode;
  // Replaces the Konnect tile: given the function that opens the picker.
  // The Krew page's Konnect opens its tray of spaces first.
  renderKonnect?: (openPicker: () => void) => React.ReactNode;
  // This record's audience changed here (Same as set or cleared), for a
  // page that shows it: fetch the record again so its audience label is
  // current. Left out, only the tiles here update.
  onAudienceChange?: () => void;
  // Every Konnection this record has, both ways, whenever they change: for
  // a page that shows some of them in its own way (a projekt's Kuddle as
  // a call frame) and needs to know as soon as one is made.
  onKonnections?: (rows: ApiAttachmentJSON[]) => void;
  // A space that is this record's own (the Konnect grid says `space`, and
  // it's in `turnOnSlugs`) picked in Konnect: the page turns it on (a
  // Krew's Kuestions).
  onTurnOnSpace?: (slug: string) => Promise<void>;
  turnOnSlugs?: readonly string[];
  // Each record with something to show (a Place's map) in a section of its
  // own under this one, headed with its space's name, rather than as a
  // card above the tiles: a Krew's and a projekt's pages, whose spaces are
  // each a section (Tal, 2026-11-09: "a map being connected, but not in its
  // own section").
  cardsApart?: boolean;
  squares?: boolean;
  // With `squares`: the id of a section on this page that shows a
  // Konnected record live, so its square scrolls there rather than leaving
  // the page (the event page's Krew, projekt and Kuddle, 2026-12-22).
  jumpTo?: (slug: string, id: string) => string | undefined;
  cardsOnly?: boolean;
  // Under the grid, inside the section (the Krew page's tray). A function
  // gets the one that opens the picker.
  children?: React.ReactNode | ((openPicker: () => void) => React.ReactNode);
  className?: string;
}

export interface AttachmentExclude {
  slug: string;
  id: string | number;
}

export const AttachmentSection: React.FC<AttachmentSectionProps> = ({
  korner,
  recordId,
  canManage = false,
  canKonnect: canKonnectHere,
  heading,
  exclude,
  excludeSlugs,
  leading,
  renderKonnect,
  onAudienceChange,
  onKonnections,
  jumpTo,
  onTurnOnSpace,
  turnOnSlugs,
  cardsApart = false,
  squares = false,
  cardsOnly = false,
  children,
  className,
}) => {
  const intl = useIntl();
  const names = useRecordName();
  const { attached, attachedFrom, loading, removeLink, refresh } =
    useAttachments(korner, recordId);
  const [confirmDialog, confirmThen] = useConfirmThen();
  useEffect(() => {
    onKonnections?.([...attached, ...attachedFrom]);
  }, [attached, attachedFrom, onKonnections]);
  // A Same as change or a Diskonnect that failed.
  const [linkError, setLinkError] = useState<string | null>(null);
  const targets = useAttachTargets(korner);
  const [pickerOpen, setPickerOpen] = useState(false);

  // Whoever looks after the record, or the page's wider circle, can
  // Konnect it, when its korner can Konnect to anything (spawns are the
  // framework's, never offered).
  const canKonnect =
    (canKonnectHere ?? canManage) && targets.length > 0 && recordId != null;
  // Whoever looks after the record takes off any link; someone else only
  // the ones they made.
  const canRemove = (link: KonnectedLink) =>
    canManage || link.attachment.mine === true;

  // Each link as the record at its other end. The same record can sit at
  // both (a link each way): it gets one tile. What `exclude` names counts
  // as already seen, so it gets none.
  const excludeKey = (exclude ?? []).map((e) => `${e.slug}/${e.id}`).join(' ');
  const excludeSlugKey = (excludeSlugs ?? []).join(' ');
  const links = useMemo(() => {
    const seen = new Set<string>(excludeKey ? excludeKey.split(' ') : []);
    const skipSlugs = new Set(excludeSlugKey ? excludeSlugKey.split(' ') : []);
    const rows: KonnectedLink[] = [];
    const add = (
      attachment: ApiAttachmentJSON,
      otherEnd: AudienceFollowsEnd,
    ) => {
      const other =
        otherEnd === 'target' ? attachment.target : attachment.source;
      const otherSlug =
        otherEnd === 'target' ? attachment.target_slug : attachment.source_slug;
      const own = otherEnd === 'target' ? attachment.source : attachment.target;
      if (skipSlugs.has(otherSlug)) return;
      const key = `${otherSlug}/${other.id ?? attachment.id}`;
      if (seen.has(key)) return;
      seen.add(key);
      rows.push({ attachment, other, otherSlug, own, otherEnd });
    };
    attached.forEach((a) => {
      add(a, 'target');
    });
    attachedFrom.forEach((a) => {
      add(a, 'source');
    });
    return rows;
  }, [attached, attachedFrom, excludeKey, excludeSlugKey]);

  // Everything Konnected already, either way, for the picker to leave
  // out: what the page shows in its own way included.
  const linked = useMemo(
    () => [
      ...attached.map((a) => ({ slug: a.target_slug, id: a.target_id })),
      ...attachedFrom.map((a) => ({ slug: a.source_slug, id: a.source_id })),
    ],
    [attached, attachedFrom],
  );

  // This record can take another's audience: its korner can follow, and
  // whoever looks after it is here.
  const canFollow = canManage && AUDIENCE_FOLLOWERS.includes(korner);

  // Set or clear Same as on one link, once confirmed.
  const changeFollow = useCallback(
    (link: KonnectedLink, follow: boolean) => {
      const own = names.The(link.own);
      const other = names.the({ ...link.other, slug: link.otherSlug });
      const question = follow
        ? intl.formatMessage(messages.followConfirm, {
            own,
            other,
            audience: audienceText(
              intl,
              link.other.audience,
              link.otherSlug,
              'long',
            ),
          })
        : intl.formatMessage(messages.unfollowConfirm, {
            own,
            other,
            audience: audienceText(intl, link.own.audience, korner, 'long'),
          });
      confirmThen(question, 'confirm', () => {
        setLinkError(null);
        apiUpdateAttachmentAudience(
          link.attachment.id,
          follow ? link.otherEnd : null,
        )
          .then(() => {
            refresh();
            onAudienceChange?.();
            return undefined;
          })
          .catch((e: unknown) => {
            const reason = serverError(e) ?? '';
            setLinkError(intl.formatMessage(messages.followError, { reason }));
          });
      });
    },
    [confirmThen, intl, names, korner, refresh, onAudienceChange],
  );

  // Diskonnect one, saying so if it fails.
  const diskonnect = useCallback(
    (link: KonnectedLink) => {
      setLinkError(null);
      removeLink(link.attachment.id).catch((e: unknown) => {
        setLinkError(
          intl.formatMessage(messages.diskonnectError, {
            title: names.the({ ...link.other, slug: link.otherSlug }),
            reason: serverError(e) ?? '',
          }),
        );
      });
    },
    [removeLink, intl, names],
  );

  // Honest notes: Konnected records whose people can't open this one. Only
  // on a record that could take another's audience, where its owner can do
  // something about it (an event leads and never follows).
  const notes = useMemo(() => {
    if (!canFollow) return [];
    return links.flatMap((link) => {
      const mismatch = audienceMismatch(link.own.audience, link.other.audience);
      return mismatch ? [{ link, mismatch }] : [];
    });
  }, [canFollow, links]);

  const openPicker = useCallback(() => {
    setPickerOpen(true);
  }, []);
  // The squares' pencil: their × and Same as, and the notes, while on.
  const [editing, setEditing] = useState(false);
  const toggleEditing = useCallback(() => {
    setEditing((was) => !was);
  }, []);
  const closePicker = useCallback(() => {
    setPickerOpen(false);
  }, []);

  // Records with something to show are cards, above the tiles.
  const cards = links.filter((link) =>
    hasCard(link.otherSlug, link.other.preview),
  );
  const tiles = links.filter(
    (link) => !hasCard(link.otherSlug, link.other.preview),
  );

  const hasLeading = Boolean(leading);
  const empty = links.length === 0 && !hasLeading;
  if (empty && !canKonnect) return null;
  // No flash of an empty heading while the first load is out.
  if (empty && loading) return null;

  const cardSlugs =
    cardsApart || cardsOnly
      ? [...new Set(cards.map((link) => link.otherSlug))]
      : [];
  const cardSections = cardSlugs.map((slug) => (
    <CardSection key={slug} slug={slug}>
      {cards
        .filter((link) => link.otherSlug === slug)
        .map((link) => (
          <KonnectedTile
            key={link.attachment.id}
            link={link}
            canRemove={canRemove(link)}
            canFollow={canFollow && followable(link)}
            onRemove={diskonnect}
            onFollow={changeFollow}
          />
        ))}
    </CardSection>
  ));
  if (cardsOnly) return cardSections;

  const noteLines = notes.map(({ link, mismatch }) => {
    const own = names.the(link.own);
    const other = names.the({ ...link.other, slug: link.otherSlug });
    return (
      <p className='attachment-section__note' key={link.attachment.id}>
        {mismatch.everyone
          ? intl.formatMessage(messages.notEveryoneCanOpen, {
              own,
              other,
            })
          : intl.formatMessage(messages.krewsCantOpen, {
              krews: krewNames(intl, mismatch.krews),
              own,
            })}
        {canFollow && followable(link) && !leads(link) && (
          <NoteFix link={link} other={other} onFollow={changeFollow} />
        )}
      </p>
    );
  });
  const errorLine = linkError && (
    <p
      className='attachment-section__note attachment-section__note--error'
      role='alert'
    >
      {linkError}
    </p>
  );
  const picker = pickerOpen && recordId != null && (
    <AttachmentPicker
      sourceSlug={korner}
      sourceId={recordId}
      onClose={closePicker}
      onAttached={refresh}
      onTurnOnSpace={onTurnOnSpace}
      turnOnSlugs={turnOnSlugs}
      exclude={linked}
    />
  );

  if (squares)
    return (
      <section
        className={['konnected-squares', className].filter(Boolean).join(' ')}
        aria-label={intl.formatMessage(messages.konnected)}
      >
        <ul className='konnected-squares__row'>
          {leading}
          {links.map((link) => (
            <KonnectedSquare
              key={link.attachment.id}
              link={link}
              jumpTarget={
                link.other.id
                  ? jumpTo?.(link.otherSlug, link.other.id)
                  : undefined
              }
              editing={editing}
              canRemove={canRemove(link)}
              canFollow={canFollow && followable(link)}
              onRemove={diskonnect}
              onFollow={changeFollow}
            />
          ))}
          {canKonnect && (
            <li>
              <button
                type='button'
                className='konnected-square konnected-square--action'
                onClick={openPicker}
                aria-label={intl.formatMessage(messages.konnect)}
                title={intl.formatMessage(messages.konnect)}
              >
                <Icon
                  id='add'
                  icon={AddIcon}
                  className='konnected-square__icon'
                />
              </button>
            </li>
          )}
          {links.some(canRemove) && (
            <li>
              <button
                type='button'
                className='konnected-square konnected-square--action'
                onClick={toggleEditing}
                aria-pressed={editing}
                aria-label={intl.formatMessage(messages.edit)}
                title={intl.formatMessage(messages.edit)}
              >
                <Icon
                  id='edit'
                  icon={EditIcon}
                  className='konnected-square__icon'
                />
              </button>
            </li>
          )}
        </ul>
        {editing && noteLines}
        {errorLine}
        {confirmDialog}
        {picker}
      </section>
    );

  return (
    <>
      <section
        className={['attachment-section', className].filter(Boolean).join(' ')}
      >
        <h3 className='korner-section-heading'>
          {heading ?? (
            <FormattedMessage
              id='attachment_section.heading_konnected'
              defaultMessage='Konnected'
            />
          )}
        </h3>

        {!cardsApart && cards.length > 0 && (
          <ul className='konnected-cards'>
            {cards.map((link) => (
              <KonnectedTile
                key={link.attachment.id}
                link={link}
                canRemove={canRemove(link)}
                canFollow={canFollow && followable(link)}
                onRemove={diskonnect}
                onFollow={changeFollow}
              />
            ))}
          </ul>
        )}

        <ul className='space-tiles'>
          {leading}

          {tiles.map((link) => (
            <KonnectedTile
              key={link.attachment.id}
              link={link}
              canRemove={canRemove(link)}
              canFollow={canFollow && followable(link)}
              onRemove={diskonnect}
              onFollow={changeFollow}
            />
          ))}

          {canKonnect &&
            (renderKonnect ? (
              renderKonnect(openPicker)
            ) : (
              <li>
                <button
                  type='button'
                  className='space-tile space-tile--action'
                  onClick={openPicker}
                >
                  <span className='space-tile__glyph' aria-hidden='true'>
                    <Icon id='add' icon={AddIcon} />
                  </span>
                  <span className='space-tile__name'>
                    {intl.formatMessage(messages.konnect)}
                  </span>
                </button>
              </li>
            ))}
        </ul>

        {noteLines}
        {errorLine}
        {confirmDialog}

        {typeof children === 'function' ? children(openPicker) : children}

        {picker}
      </section>
      {cardSections}
    </>
  );
};

// A space's cards in a section of their own (`cardsApart`), headed with
// the space's name: a Place's map under "Map".
const CardSection: React.FC<{ slug: string; children: React.ReactNode }> = ({
  slug,
  children,
}) => {
  const korner = useKorner(slug);
  return (
    <section className='attachment-section attachment-section--apart'>
      <h3 className='korner-section-heading'>{korner?.name ?? slug}</h3>
      <ul className='konnected-cards'>{children}</ul>
    </section>
  );
};

// One tile's link: the record at its far end from this page (`other`, at
// `otherEnd`), and this record's own end (`own`).
interface KonnectedLink {
  attachment: ApiAttachmentJSON;
  other: AttachmentEndpointPreview;
  otherSlug: string;
  own: AttachmentEndpointPreview;
  otherEnd: AudienceFollowsEnd;
}

// This record's audience follows the tile's.
const leads = (link: KonnectedLink) =>
  link.attachment.audience_follows === link.otherEnd;

// It does, or could: a link (not a reference) to a record whose audience
// can be followed.
const followable = (link: KonnectedLink) =>
  leads(link) ||
  (link.attachment.kind === 'link' && !!link.other.audience?.followable);

const NoteFix: React.FC<{
  link: KonnectedLink;
  other: string;
  onFollow: (link: KonnectedLink, follow: boolean) => void;
}> = ({ link, other, onFollow }) => {
  const intl = useIntl();
  const handleClick = useCallback(() => {
    onFollow(link, true);
  }, [link, onFollow]);
  return (
    <button
      type='button'
      className='attachment-section__note-fix'
      onClick={handleClick}
    >
      {intl.formatMessage(messages.makeSame, { other })}
    </button>
  );
};

interface KonnectedTileProps {
  link: KonnectedLink;
  // Offer Diskonnect on this tile.
  canRemove: boolean;
  // Offer Same as on this tile (make or stop).
  canFollow: boolean;
  onRemove: (link: KonnectedLink) => void;
  onFollow: (link: KonnectedLink, follow: boolean) => void;
}

// The other record as a space tile: its korner's icon, its title, who sees
// it, a way there. The × (either end can undo) sits in the corner, with
// Same as beside it. A record with something to show is a card, with the
// same marker and buttons.
const KonnectedTile: React.FC<KonnectedTileProps> = ({
  link,
  canRemove,
  canFollow,
  onRemove,
  onFollow,
}) => {
  const intl = useIntl();
  const names = useRecordName();
  const { other, otherSlug } = link;
  // The other korner's icon; a Kronk-purple circle for unmanifested slugs.
  const OtherIcon = useKornerIcon(otherSlug);
  // Untitled, it is "This album", never its korner's slug.
  const title = other.title ?? names.The({ ...other, slug: otherSlug });
  // What it is, under its title, and in full for the buttons' labels.
  const noun = names.noun(otherSlug, other.noun);
  const named = names.the({ ...other, slug: otherSlug });
  const following = leads(link);

  const handleRemove = useCallback(() => {
    onRemove(link);
  }, [link, onRemove]);
  const handleFollow = useCallback(() => {
    onFollow(link, !following);
  }, [link, following, onFollow]);

  const marker = (
    <AudienceMarker
      audience={other.audience}
      slug={otherSlug}
      leads={following}
    />
  );
  const body = (
    <>
      <OtherIcon className='space-tile__glyph' />
      <span className='space-tile__name'>{title}</span>
      {noun && <span className='space-tile__kind'>{noun}</span>}
      {marker}
    </>
  );
  const tileClass = `space-tile${following ? ' space-tile--leads' : ''}`;
  const followLabel = intl.formatMessage(
    following ? messages.unfollow : messages.follow,
    { title: named },
  );

  const controls = (
    <>
      {canFollow && (
        <button
          type='button'
          className={`space-tile__follow${following ? ' space-tile__follow--on' : ''}`}
          onClick={handleFollow}
          aria-label={followLabel}
          title={followLabel}
        >
          <Icon
            id={following ? 'link_off' : 'link'}
            icon={following ? LinkOffIcon : LinkIcon}
          />
        </button>
      )}

      {canRemove && (
        <button
          type='button'
          className='space-tile__remove'
          onClick={handleRemove}
          aria-label={intl.formatMessage(messages.diskonnect, { title: named })}
          title={intl.formatMessage(messages.diskonnect, { title: named })}
        >
          <Icon id='close' icon={CloseIcon} />
        </button>
      )}
    </>
  );

  if (other.preview && hasCard(otherSlug, other.preview))
    return (
      <KonnectedCard
        slug={otherSlug}
        title={title}
        noun={noun}
        url={other.url}
        preview={other.preview}
        leads={following}
        marker={marker}
        controls={controls}
      />
    );

  return (
    <li>
      {other.url ? (
        <Link to={other.url} className={tileClass}>
          {body}
        </Link>
      ) : (
        <span className={`${tileClass} space-tile--static`}>{body}</span>
      )}
      {controls}
    </li>
  );
};

// The other record as a square under the page's title: its space's icon, a
// way there, its name on hover and to screen readers. While editing, the ×
// and Same as sit on its corner, as on a tile.
const KonnectedSquare: React.FC<
  KonnectedTileProps & { editing: boolean; jumpTarget?: string }
> = ({
  link,
  editing,
  jumpTarget,
  canRemove,
  canFollow,
  onRemove,
  onFollow,
}) => {
  const intl = useIntl();
  const names = useRecordName();
  const { other, otherSlug } = link;
  const OtherIcon = useKornerIcon(otherSlug);
  const title = other.title ?? names.The({ ...other, slug: otherSlug });
  const noun = names.noun(otherSlug, other.noun);
  const label = noun ? `${title}, ${noun}` : title;
  const named = names.the({ ...other, slug: otherSlug });
  const following = leads(link);
  const handleRemove = useCallback(() => {
    onRemove(link);
  }, [link, onRemove]);
  const handleFollow = useCallback(() => {
    onFollow(link, !following);
  }, [link, following, onFollow]);
  const handleJump = useCallback(() => {
    if (!jumpTarget) return;
    document
      .getElementById(jumpTarget)
      ?.scrollIntoView({ behavior: 'smooth', block: 'start' });
  }, [jumpTarget]);
  const followLabel = intl.formatMessage(
    following ? messages.unfollow : messages.follow,
    { title: named },
  );
  const squareClass = `konnected-square${following ? ' konnected-square--leads' : ''}`;

  return (
    <li className='konnected-squares__item'>
      {jumpTarget ? (
        <button
          type='button'
          className={squareClass}
          onClick={handleJump}
          aria-label={label}
          title={label}
        >
          <OtherIcon className='konnected-square__icon' />
        </button>
      ) : other.url ? (
        <Link
          to={other.url}
          className={squareClass}
          aria-label={label}
          title={label}
        >
          <OtherIcon className='konnected-square__icon' />
        </Link>
      ) : (
        <span
          className={`${squareClass} konnected-square--static`}
          aria-label={label}
          title={label}
        >
          <OtherIcon className='konnected-square__icon' />
        </span>
      )}
      {editing && canFollow && (
        <button
          type='button'
          className={`space-tile__follow${following ? ' space-tile__follow--on' : ''}`}
          onClick={handleFollow}
          aria-label={followLabel}
          title={followLabel}
        >
          <Icon
            id={following ? 'link_off' : 'link'}
            icon={following ? LinkOffIcon : LinkIcon}
          />
        </button>
      )}
      {editing && canRemove && (
        <button
          type='button'
          className='space-tile__remove'
          onClick={handleRemove}
          aria-label={intl.formatMessage(messages.diskonnect, { title: named })}
          title={intl.formatMessage(messages.diskonnect, { title: named })}
        >
          <Icon id='close' icon={CloseIcon} />
        </button>
      )}
    </li>
  );
};
