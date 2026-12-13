import { defineMessages, useIntl } from 'react-intl';

import MenuBookIcon from '@/material-icons/400-24px/menu_book.svg?react';
import type { ChronicleKind } from 'mastodon/api_types/kronikles';
import {
  CardTitle,
  CardMeta,
  CardBody,
} from 'mastodon/components/standard_card';
import { StatusKornerCard } from 'mastodon/components/status_korner_card';

const messages = defineMessages({
  badge: {
    id: 'status_kronikles_card.badge',
    defaultMessage: 'KRONIKLE',
  },
});

// Display copy for each kind. Matches Chronicle#kind in the Ruby
// model; capitalised for the card meta row.
const KIND_LABELS: Record<KronikleSummary['kind'], string> = {
  essay: 'Essay',
  short_story: 'Short story',
  poetry: 'Poetry',
  letter: 'Letter',
  journal: 'Journal',
  constitution: 'Constitution',
  legal: 'Legal document',
  other: 'Piece',
};

interface KronikleSummary {
  id: string;
  // Its page's name in the address (Kronk::NamedLink).
  slug: string;
  title: string;
  kind: ChronicleKind;
  visibility: 'public' | 'mates' | 'orbit' | 'self_only';
  excerpt: string;
  owner_acct: string;
  cover_url?: string | null;
}

export const StatusKroniklesCard: React.FC<{ chronicle: KronikleSummary }> = ({
  chronicle,
}) => {
  const intl = useIntl();

  return (
    <StatusKornerCard
      korner='Kronikles'
      variant='kronikle'
      className='status-kronikles-card'
      to={`/hub/kronikles/${chronicle.slug}`}
      badge={{
        icon: MenuBookIcon,
        iconId: 'menu_book',
        label: intl.formatMessage(messages.badge),
      }}
    >
      {chronicle.cover_url && (
        <div
          className='status-kronikles-card__cover'
          style={{ backgroundImage: `url(${chronicle.cover_url})` }}
          aria-hidden
        />
      )}

      <div className='status-korner-card__body status-kronikles-card__body'>
        <CardTitle className='status-kronikles-card__title'>
          {chronicle.title}
        </CardTitle>
        <CardMeta className='status-kronikles-card__kind'>
          {KIND_LABELS[chronicle.kind]}
        </CardMeta>
        <CardBody className='status-kronikles-card__excerpt'>
          {chronicle.excerpt}
        </CardBody>
      </div>
    </StatusKornerCard>
  );
};
