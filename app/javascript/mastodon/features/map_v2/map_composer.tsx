import { useCallback, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { useHistory } from 'react-router-dom';

import ExploreIcon from '@/material-icons/400-24px/explore.svg?react';
import LocationIcon from '@/material-icons/400-24px/location_on.svg?react';
import { Icon } from 'mastodon/components/icon';
import { KonnectMap } from 'mastodon/components/konnect_map';
import type { KindChoice } from 'mastodon/features/wachuneed/offering_chooser';
import { KindChooser } from 'mastodon/features/wachuneed/offering_chooser';
import type { KonnectTarget } from 'mastodon/hooks/useKonnect';

import { TrekComposer } from './trek_composer';

// What the Map's + opens (Tal, 2026-12-22; decisions.md): first Trek or
// Place, as Wachuneed's + asks Buy or Sell and the schedule's Add asks
// Activity or Checkpoint. Trek is the trek composer; Place is the map the
// Konnect picker opens (`<KonnectMap making>`): the search takes the map to
// an area, the person taps where the Place is and names it, and the new
// Place's page opens.

type Kind = 'trek' | 'place';

const messages = defineMessages({
  label: { id: 'map.composer.label', defaultMessage: 'Add to the Map' },
  trek: { id: 'map.composer.trek', defaultMessage: 'Trek' },
  place: { id: 'map.composer.place', defaultMessage: 'Place' },
});

export const MapComposer: React.FC<{
  onCancel: () => void;
  onTrekCreated: () => void;
}> = ({ onCancel, onTrekCreated }) => {
  const intl = useIntl();
  const history = useHistory();
  const [kind, setKind] = useState<Kind | null>(null);

  const handlePlace = useCallback(
    (target: KonnectTarget) => {
      history.push(`/hub/map/places/${target.id}`);
      return Promise.resolve();
    },
    [history],
  );

  if (kind === 'trek')
    return <TrekComposer onCancel={onCancel} onCreated={onTrekCreated} />;
  if (kind === 'place')
    return (
      <KonnectMap
        onPicked={handlePlace}
        onCancel={onCancel}
        exclude={[]}
        making
      />
    );

  const choices: KindChoice<Kind>[] = [
    {
      key: 'trek',
      name: intl.formatMessage(messages.trek),
      glyph: <Icon id='explore' icon={ExploreIcon} />,
    },
    {
      key: 'place',
      name: intl.formatMessage(messages.place),
      glyph: <Icon id='location_on' icon={LocationIcon} />,
    },
  ];

  return (
    <KindChooser
      korner='map'
      label={intl.formatMessage(messages.label)}
      choices={choices}
      onPick={setKind}
      onCancel={onCancel}
    />
  );
};
