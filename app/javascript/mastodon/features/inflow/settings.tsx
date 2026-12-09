import { SacredMoonSettings } from 'mastodon/features/klot/settings';
import { KornerSettings } from 'mastodon/features/korner_settings';

// /hub/inflow/settings — Inflow's settings (tune-in, preferences) with
// Your sacred moon's below them: what your log says about your cycle,
// who sees your phase, and clearing your log. Klot folded into Inflow
// on 2026-12-09 (decisions.md); its settings came with it.

export const InflowSettings: React.FC<{ multiColumn?: boolean }> = () => (
  <KornerSettings slug='inflow'>
    <SacredMoonSettings />
  </KornerSettings>
);

// eslint-disable-next-line import/no-default-export
export default InflowSettings;
