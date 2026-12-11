import { defineMessages, useIntl } from 'react-intl';

import {
  CardBody,
  CardMedia,
  CardMeta,
  CardTitle,
} from 'mastodon/components/standard_card';
import { StatusKornerCard } from 'mastodon/components/status_korner_card';
import { kornerIcon } from 'mastodon/hooks/useKornerIcon';

import { Icon } from './icon';

// New on the Hub (docs/spaces/hub.md): the card on the post Kronk makes when
// a korner goes live. The korner's own icon, name, tagline and launch blurb;
// the whole card opens it. The post shows no author (`hideAuthor` in
// korner_cards.tsx), but takes froths and replies like any other.

const messages = defineMessages({
  badge: {
    id: 'status_korner_launch_card.badge',
    defaultMessage: 'NEW ON THE HUB',
  },
});

interface KornerLaunchSummary {
  slug: string;
  name: string;
  tagline: string | null;
  blurb: string | null;
  url: string;
}

export const StatusKornerLaunchCard: React.FC<{
  launch: KornerLaunchSummary;
}> = ({ launch }) => {
  const intl = useIntl();
  const icon = kornerIcon(launch.slug);

  return (
    <StatusKornerCard
      korner={launch.name}
      variant='korner-launch'
      className='status-korner-launch-card'
      to={launch.url}
      badge={{
        icon,
        iconId: launch.slug,
        label: intl.formatMessage(messages.badge),
      }}
    >
      <CardMedia className='status-korner-launch-card__glyph'>
        <Icon id={launch.slug} icon={icon} />
      </CardMedia>

      <div className='status-korner-card__body'>
        <CardTitle>{launch.name}</CardTitle>
        {launch.tagline && <CardMeta>{launch.tagline}</CardMeta>}
        {launch.blurb && <CardBody>{launch.blurb}</CardBody>}
      </div>
    </StatusKornerCard>
  );
};
