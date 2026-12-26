import { useCallback, useState } from 'react';

import classNames from 'classnames';

import type { ApiAttachmentJSON } from 'mastodon/api/attachments';

import { AttachmentSection } from './attachment_section';
import type { AttachmentExclude } from './attachment_section';
import { useSpaceBadgeSlug } from './auto_space_badge';
import { BackToKorner } from './back_to_korner';
import type { IconProp } from './icon';
import { Icon } from './icon';
import { PartOf, partOfHomes } from './part_of';
import { useSpaceBack } from './space_back';

// KornerDetail — the shell every korner's detail page mounts inside.
// Provides the outer structure (back-to-parent affordance, hero
// image, standard title typography, meta line slot, actions bar
// slot, body slot) so event_detail, krew_detail, album_detail,
// proposal_page, space_page, booth_set_page stop each rebuilding
// this scaffolding.
//
// Deliberately thin — the shell owns the outer skeleton, the body
// owns everything inside. If your korner needs custom sections
// (attendees, member requirements, proposal comments), those live
// inside the body slot as children. The shell only prescribes:
// mount onto the `.stage-column` archetype (centred reading column,
// vertical scroll only), a back link (Tal 2026-08-17), a hero
// above the title, a title with optional glyph, a subtitle under,
// a meta line and actions row under that. Body starts underneath.
//
// The header is a Krew page's (Tal, 2026-12-22: "standardise the title
// section for such pages, to match what we have for krews"; docs/design.md,
// The detail header): title, its sub-line, Part of (the Krews and projekts
// it's Konnected to), the description, the faces, the facts line, then the
// squares, all centred.

interface KornerDetailProps {
  title: React.ReactNode;
  // Optional glyph rendered inline before the title text — same slot
  // EventCard / EventDetail use for the type indicator (calendar_month
  // for in-person, videocam for huddle).
  titleIcon?: IconProp;
  titleIconId?: string;
  subtitle?: React.ReactNode;
  // What it is about, centred under the title, as a Krew's is.
  description?: React.ReactNode;
  // Who is in it, as a Krew's faces: an event's people going, a projekt's.
  faces?: React.ReactNode;
  // "Part of …" (components/part_of.tsx), for a page that draws its own
  // squares (`konnected`); with `attached` it comes from those.
  partOf?: React.ReactNode;
  hero?: React.ReactNode;
  meta?: React.ReactNode;
  // What the page is Konnected to, as small squares under its title, meta
  // and faces (`<AttachmentSection squares>`; Tal, 2026-11-26).
  konnected?: React.ReactNode;
  actions?: React.ReactNode;
  // Banner strip rendered above the title (LIVE NOW pip, etc.).
  banner?: React.ReactNode;
  // Back-to-parent affordance rendered at the top of the column
  // (Tal 2026-08-17 — "every page to have a button that takes the
  // user back to the previous platform"). Semantic back, not
  // browser back: always pushes to `href`. Callers pass the natural
  // parent (typically the korner root or a specific face — e.g. an
  // event detail points at `/hub/kalendar/list`, the "all events"
  // face). Optional so shells without a natural parent (top-level
  // korner landing) can omit it. On a korner page the Frame's space
  // badge already is the back button, so there `back` sets where the
  // badge goes (useSpaceBack) and no second chip is drawn; the chip is
  // only for pages with no badge, like a profile's.
  back?: { href: string; label: React.ReactNode };
  // The record this page shows: what it's Konnected to both ways, as
  // small squares under its title, with Konnect for whoever looks after it
  // (`canManage`), and a Konnected record with something to show (a
  // Place's map) as a card under the body (Tal, 2026-12-15: every page as
  // a projekt's). Every detail page passes it, so a Konnection shows
  // wherever either end is (decisions.md, 2026-10-21). `exclude` leaves
  // out records the page already shows in its own way.
  attached?: {
    korner: string;
    id: string | number;
    canManage?: boolean;
    exclude?: AttachmentExclude[];
    excludeSlugs?: string[];
    onKonnections?: (rows: ApiAttachmentJSON[]) => void;
  };
  children?: React.ReactNode;
  className?: string;
}

// The badge takes a parent inside its own korner, named in words.
const badgeTakes = (
  back: KornerDetailProps['back'],
  slug: string | null,
): back is { href: string; label: string } =>
  !!back &&
  !!slug &&
  typeof back.label === 'string' &&
  (back.href === `/hub/${slug}` || back.href.startsWith(`/hub/${slug}/`));

export const KornerDetail: React.FC<KornerDetailProps> = ({
  title,
  titleIcon,
  titleIconId,
  subtitle,
  description,
  faces,
  partOf,
  hero,
  meta,
  konnected,
  actions,
  banner,
  back,
  attached,
  children,
  className,
}) => {
  const badgeSlug = useSpaceBadgeSlug();
  const toBadge = badgeTakes(back, badgeSlug);
  useSpaceBack(toBadge ? back : null);

  // What it's Konnected to, for Part of, from the squares' own list.
  const [links, setLinks] = useState<ApiAttachmentJSON[]>([]);
  const passOn = attached?.onKonnections;
  const handleKonnections = useCallback(
    (rows: ApiAttachmentJSON[]) => {
      setLinks(rows);
      passOn?.(rows);
    },
    [passOn],
  );
  const homes = attached
    ? partOfHomes(links, attached.korner, attached.id)
    : [];

  return (
    <div className='stage-column'>
      <div className={classNames('korner-detail', className)}>
        {back && !toBadge && (
          <BackToKorner href={back.href} label={back.label} />
        )}
        {hero && <div className='korner-detail__hero'>{hero}</div>}
        {banner && <div className='korner-detail__banner'>{banner}</div>}
        <h1 className='korner-detail__title'>
          {titleIcon && titleIconId && (
            <Icon
              id={titleIconId}
              icon={titleIcon}
              className='korner-detail__title-icon'
            />
          )}
          <span className='korner-detail__title-text'>{title}</span>
        </h1>
        {subtitle && <p className='korner-detail__subtitle'>{subtitle}</p>}
        {partOf ?? <PartOf homes={homes} />}
        {description && (
          <div className='korner-detail__description'>{description}</div>
        )}
        {faces && <div className='korner-detail__faces'>{faces}</div>}
        {meta && <div className='korner-detail__meta'>{meta}</div>}
        {konnected}
        {!konnected && attached && (
          <AttachmentSection
            korner={attached.korner}
            recordId={attached.id}
            canManage={attached.canManage}
            exclude={attached.exclude}
            excludeSlugs={attached.excludeSlugs}
            onKonnections={handleKonnections}
            squares
          />
        )}
        {actions && <div className='korner-detail__actions'>{actions}</div>}
        {children && <div className='korner-detail__body'>{children}</div>}
        {attached && (
          <AttachmentSection
            korner={attached.korner}
            recordId={attached.id}
            canManage={attached.canManage}
            exclude={attached.exclude}
            excludeSlugs={attached.excludeSlugs}
            cardsOnly
          />
        )}
      </div>
    </div>
  );
};
