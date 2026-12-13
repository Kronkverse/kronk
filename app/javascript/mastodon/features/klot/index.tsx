import { useCallback } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { Helmet } from 'react-helmet';
import { useHistory, useLocation } from 'react-router-dom';

import { SpaceViewPicker } from 'mastodon/components/space_view_picker';
import { Stage } from 'mastodon/components/stage';

import { KlotCircleView } from './circle_view';
import { KlotMineView } from './mine_view';
import { klotMessages } from './phases';

const messages = defineMessages({
  sovereignty: {
    id: 'klot.sovereignty',
    defaultMessage:
      'Your cycle lives with you. Kronk stores only what it must and never shares your log — recipients see the phase you allow, nothing beneath it.',
  },
  provisional: { id: 'klot.provisional', defaultMessage: 'provisional' },
});

// /hub/inflow/moon — Your sacred moon, the cycle tracker inside Inflow.
// It was the Klot korner at /hub/klot until it folded into Inflow
// (decisions.md, 2026-12-09); the Your sacred moon button on the Inflow
// page opens it. The data, the API (/api/v1/klot/*) and the code names
// kept `klot`.
//
// Inflow's manifest has no `views:`, so the Frame draws no tab row here;
// the two views are switched by this page's own SpaceViewPicker, still
// URL-driven:
//
//   /hub/inflow/moon         → mine   (your own log, the default)
//   /hub/inflow/moon/circle  → circle (the phases shared with you)

export const SACRED_MOON_PATH = '/hub/inflow/moon';

export const SacredMoon: React.FC<{ multiColumn?: boolean }> = () => {
  const intl = useIntl();
  const history = useHistory();
  const { pathname } = useLocation();
  const current = pathname.startsWith(`${SACRED_MOON_PATH}/circle`)
    ? 'circle'
    : 'mine';
  const title = intl.formatMessage(klotMessages.title);

  const handleChange = useCallback(
    (key: string) => {
      history.push(
        key === 'circle' ? `${SACRED_MOON_PATH}/circle` : SACRED_MOON_PATH,
      );
    },
    [history],
  );

  return (
    <Stage label={title}>
      <Helmet>
        <title>{title}</title>
      </Helmet>
      <div className='scrollable klot klot--moon'>
        <div className='klot__views'>
          <SpaceViewPicker
            views={[
              { key: 'mine', label: intl.formatMessage(klotMessages.tabMine) },
              {
                key: 'circle',
                label: intl.formatMessage(klotMessages.tabCircle),
              },
            ]}
            current={current}
            onChange={handleChange}
          />
        </div>
        {current === 'circle' ? <KlotCircleView /> : <KlotMineView />}
        <p className='klot__sovereignty'>
          {intl.formatMessage(messages.sovereignty)}
          <span className='klot__provisional'>
            {intl.formatMessage(messages.provisional)}
          </span>
        </p>
      </div>
    </Stage>
  );
};

// eslint-disable-next-line import/no-default-export
export default SacredMoon;
