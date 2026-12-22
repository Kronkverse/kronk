import { defineMessages, useIntl } from 'react-intl';

import { Link } from 'react-router-dom';

import type { ApiAttachmentJSON } from 'mastodon/api/attachments';

// "Part of Mayhem 2027 · Mayhem New Years": the Krews and projekts a record
// is Konnected to, named in its header so it reads at a glance which is a
// part of which (Tal, 2026-12-22; docs/design.md, the detail header). Only
// what the viewer can see: the Konnections come from the attachments API,
// which leaves out the rest.

const messages = defineMessages({
  partOf: { id: 'part_of.label', defaultMessage: 'Part of {homes}' },
});

export interface PartOfHome {
  slug: string;
  id: string;
  title: string;
  url: string | null;
}

const HOMES = new Set(['krew', 'freethedream']);

// The Krews and projekts at the far end of `links` from the record
// `korner`/`id`, once each, in the order they were Konnected.
export const partOfHomes = (
  links: ApiAttachmentJSON[],
  korner: string,
  id: string | number,
): PartOfHome[] => {
  const seen = new Set<string>();
  return links.flatMap((link) => {
    const other =
      link.source_slug === korner && link.source_id === String(id)
        ? link.target
        : link.source;
    if (!HOMES.has(other.slug) || !other.id || other.missing) return [];
    const key = `${other.slug}:${other.id}`;
    if (seen.has(key)) return [];
    seen.add(key);
    return [
      {
        slug: other.slug,
        id: other.id,
        title: other.title ?? '',
        url: other.url,
      },
    ];
  });
};

export const PartOf: React.FC<{ homes: PartOfHome[] }> = ({ homes }) => {
  const intl = useIntl();
  if (homes.length === 0) return null;

  const names = homes.map((home, i) => (
    <span key={`${home.slug}-${home.id}`}>
      {i > 0 && ' · '}
      {home.url ? (
        <Link to={home.url}>{home.title}</Link>
      ) : (
        <span>{home.title}</span>
      )}
    </span>
  ));

  return (
    <p className='korner-detail__part-of'>
      {intl.formatMessage(messages.partOf, { homes: names })}
    </p>
  );
};
