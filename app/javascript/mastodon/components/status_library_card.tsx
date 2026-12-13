import { defineMessages, useIntl } from 'react-intl';

import ImportContactsIcon from '@/material-icons/400-24px/import_contacts.svg?react';
import {
  CardBody,
  CardMedia,
  CardMeta,
  CardTitle,
} from 'mastodon/components/standard_card';
import { StatusKornerCard } from 'mastodon/components/status_korner_card';

// Feed card for a Library reflection (docs/spaces/library.md, Feed
// projection): its first photo, the book's title and author, and the start
// of what was written. The whole card opens the book's page.

const messages = defineMessages({
  badge: { id: 'status_library_card.badge', defaultMessage: 'BOOK' },
  by: { id: 'status_library_card.by', defaultMessage: 'by {author}' },
});

interface LibraryReflectionSummary {
  id: string;
  book_id: string;
  // The book's page is reached by its name (Kronk::NamedLink).
  book_slug: string;
  title: string;
  author: string;
  excerpt: string | null;
  cover_url: string | null;
  lendable: boolean;
}

export const StatusLibraryCard: React.FC<{
  reflection: LibraryReflectionSummary;
}> = ({ reflection }) => {
  const intl = useIntl();

  return (
    <StatusKornerCard
      korner='Library'
      variant='library'
      className='status-library-card'
      to={`/hub/library/${reflection.book_slug}`}
      badge={{
        icon: ImportContactsIcon,
        iconId: 'import_contacts',
        label: intl.formatMessage(messages.badge),
      }}
    >
      {reflection.cover_url && (
        <CardMedia className='status-library-card__cover'>
          <img src={reflection.cover_url} alt='' loading='lazy' />
        </CardMedia>
      )}

      <div className='status-korner-card__body'>
        <CardTitle>{reflection.title}</CardTitle>
        <CardMeta>
          {intl.formatMessage(messages.by, { author: reflection.author })}
        </CardMeta>
        {reflection.excerpt && <CardBody>{reflection.excerpt}</CardBody>}
      </div>
    </StatusKornerCard>
  );
};
