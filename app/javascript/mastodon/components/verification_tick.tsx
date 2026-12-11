import { useEffect, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { Link } from 'react-router-dom';

import VerifiedIcon from '@/material-icons/400-24px/verified-fill.svg?react';
import { apiGetVerification } from 'mastodon/api/verifications';
import type { VerificationLayer } from 'mastodon/api/verifications';

import { Icon } from './icon';

// The verification tick beside a name on a profile, and only there
// (docs/spaces/profile.md, Verification; Tal, 2026-12-11): purple when a
// Mate has verified them on Kronk, glaucous when someone has bumped Anthemos
// phones with them, which replaces the purple. Nothing when neither. It
// opens /@acct/verified, who verified them.

const messages = defineMessages({
  kronk: { id: 'verification.tick.kronk', defaultMessage: 'Verified on Kronk' },
  anthemos: {
    id: 'verification.tick.anthemos',
    defaultMessage: 'Verified with Anthemos',
  },
});

export const VerificationTick: React.FC<{
  accountId: string;
  acct: string;
}> = ({ accountId, acct }) => {
  const intl = useIntl();
  const [tick, setTick] = useState<VerificationLayer | null>(null);

  useEffect(() => {
    let cancelled = false;
    setTick(null);
    apiGetVerification(accountId)
      .then((v) => {
        if (!cancelled) setTick(v.tick);
        return undefined;
      })
      .catch(() => undefined);
    return () => {
      cancelled = true;
    };
  }, [accountId]);

  if (!tick) return null;

  const label = intl.formatMessage(messages[tick]);
  return (
    <Link
      to={`/@${acct}/verified`}
      className={`verification-tick verification-tick--${tick}`}
      title={label}
      aria-label={label}
    >
      <Icon id='verified' icon={VerifiedIcon} />
    </Link>
  );
};
