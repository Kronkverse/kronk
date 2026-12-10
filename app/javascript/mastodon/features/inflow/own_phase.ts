import { useEffect, useState } from 'react';

import { apiGetKlotSelf } from 'mastodon/api/klot';
import type { ApiKlotSelfJSON } from 'mastodon/api/klot';
import { useIdentity } from 'mastodon/identity_context';

// Your own phase, for the veil (mangobee's Kommons proposal, "Syncing inflow
// & klot together"). Only ever your own: the same owner-only
// /api/v1/klot/self that Your sacred moon reads. Asked once per page load;
// signed out, nothing logged, or an error, and the veil shows nothing.

export type OwnPhase = Pick<ApiKlotSelfJSON, 'phase' | 'day_of_cycle'>;

let loading: Promise<OwnPhase | null> | null = null;

export const useOwnPhase = (): OwnPhase | null => {
  const { signedIn } = useIdentity();
  const [own, setOwn] = useState<OwnPhase | null>(null);

  useEffect(() => {
    if (!signedIn) return;
    let live = true;
    loading ??= apiGetKlotSelf()
      .then((self) => (self.phase ? self : null))
      .catch(() => null);
    void loading.then((next) => {
      if (live) setOwn(next);
    });
    return () => {
      live = false;
    };
  }, [signedIn]);

  return own;
};
