import { useCallback } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { Helmet } from 'react-helmet';
import { useHistory } from 'react-router-dom';

import { KornerActionBar } from 'mastodon/components/korner_action_bar';
import { KornerPill } from 'mastodon/components/korner_pill';
import { Stage } from 'mastodon/components/stage';

import { VeilScene } from './veil_scene';

// InFlow — the standalone veil page at /hub/inflow. The scene itself (the
// scroll-driven reveal) lives in <VeilScene>, shared with the home feed's veil
// gap; here it's wrapped in a Stage for the Hub tile / direct navigation.
// Above the sky, the Your sacred moon button opens the cycle tracker that
// was Klot (/hub/inflow/moon, decisions.md 2026-12-09). It is on this page
// only, not on the veil in the feed.

const messages = defineMessages({
  title: { id: 'inflow.title', defaultMessage: 'Inflow' },
  sacredMoon: { id: 'inflow.sacred_moon', defaultMessage: 'Your sacred moon' },
});

export const InflowVeil: React.FC<{ multiColumn?: boolean }> = () => {
  const intl = useIntl();
  const history = useHistory();

  const handleSacredMoon = useCallback(() => {
    history.push('/hub/inflow/moon');
  }, [history]);

  return (
    <Stage label={intl.formatMessage(messages.title)}>
      <Helmet>
        <title>{intl.formatMessage(messages.title)}</title>
        <meta name='robots' content='noindex' />
      </Helmet>
      <KornerActionBar className='inflow__actions' align='center'>
        <KornerPill
          variant='primary'
          label={intl.formatMessage(messages.sacredMoon)}
          onClick={handleSacredMoon}
        />
      </KornerActionBar>
      <VeilScene />
    </Stage>
  );
};

// eslint-disable-next-line import/no-default-export
export default InflowVeil;
