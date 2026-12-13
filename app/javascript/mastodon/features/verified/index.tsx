import { useCallback, useEffect, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { Helmet } from 'react-helmet';
import { useParams } from 'react-router-dom';

import { apiRequestGet } from 'mastodon/api';
import {
  apiGetVerification,
  apiWithdrawVerification,
} from 'mastodon/api/verifications';
import type {
  ApiVerificationJSON,
  VerificationLayer,
} from 'mastodon/api/verifications';
import type { ApiAccountJSON } from 'mastodon/api_types/accounts';
import { EmptyState } from 'mastodon/components/empty_state';
import { KornerActionBar } from 'mastodon/components/korner_action_bar';
import { KornerDetail } from 'mastodon/components/korner_detail';
import { KornerPill } from 'mastodon/components/korner_pill';
import { LoadingState } from 'mastodon/components/loading_state';
import { PersonList } from 'mastodon/components/person_row';
import { Stage } from 'mastodon/components/stage';
import { useConfirmDialog } from 'mastodon/hooks/useConfirmDialog';

// /@:acct/verified — who has verified someone (docs/spaces/profile.md,
// Verification), opened from the tick on their profile. Two short lists:
// with Anthemos (a bump between two phones) and on Kronk (a Mate's Verify).
// Open to every member, as names and pictures are. A verification you gave
// them can be withdrawn here; Verify itself is on the Mateship page, since
// only a Mate can.

const messages = defineMessages({
  title: { id: 'verification.page.title', defaultMessage: 'Verified' },
  loading: { id: 'verification.page.loading', defaultMessage: 'Loading…' },
  missing: {
    id: 'verification.page.missing',
    defaultMessage: 'Nobody has verified {name} yet.',
  },
  anthemos: {
    id: 'verification.page.anthemos',
    defaultMessage: 'With Anthemos',
  },
  anthemosHint: {
    id: 'verification.page.anthemos_hint',
    defaultMessage: 'They touched phones with {name}.',
  },
  kronk: { id: 'verification.page.kronk', defaultMessage: 'On Kronk' },
  kronkHint: {
    id: 'verification.page.kronk_hint',
    defaultMessage: 'Mates who know {name} is really them.',
  },
  withdraw: {
    id: 'verification.page.withdraw',
    defaultMessage: 'Withdraw yours',
  },
  withdrawTitle: {
    id: 'verification.page.withdraw_title',
    defaultMessage: 'Withdraw your verification of {name}?',
  },
  withdrawBody: {
    id: 'verification.page.withdraw_body',
    defaultMessage: 'You can verify them again later.',
  },
  error: {
    id: 'verification.page.error',
    defaultMessage: 'That didn’t work. Try again?',
  },
});

const LAYERS: VerificationLayer[] = ['anthemos', 'kronk'];

const Layer: React.FC<{
  layer: VerificationLayer;
  verification: ApiVerificationJSON;
  name: string;
  onWithdraw: (layer: VerificationLayer) => void;
}> = ({ layer, verification, name, onWithdraw }) => {
  const intl = useIntl();
  const handleWithdraw = useCallback(() => {
    onWithdraw(layer);
  }, [layer, onWithdraw]);
  const { verifiers } = verification[layer];
  if (verifiers.length === 0) return null;

  return (
    <section className='verified__layer'>
      <h2 className='korner-section-heading'>
        <span className={`verification-tick verification-tick--${layer}`} />
        {intl.formatMessage(messages[layer])}
      </h2>
      <p className='verified__hint'>
        {intl.formatMessage(
          layer === 'anthemos' ? messages.anthemosHint : messages.kronkHint,
          { name },
        )}
      </p>
      <PersonList people={verifiers} />
      {verification.verified_by_you[layer] && (
        <KornerActionBar>
          <KornerPill
            label={intl.formatMessage(messages.withdraw)}
            variant='destructive'
            onClick={handleWithdraw}
          />
        </KornerActionBar>
      )}
    </section>
  );
};

const Verified: React.FC<{ multiColumn?: boolean }> = () => {
  const intl = useIntl();
  const { acct } = useParams<{ acct: string }>();
  const [account, setAccount] = useState<ApiAccountJSON | null>(null);
  const [verification, setVerification] = useState<ApiVerificationJSON | null>(
    null,
  );
  const [error, setError] = useState(false);
  const [confirmDialog, confirm] = useConfirmDialog();

  const load = useCallback(async () => {
    const found = await apiRequestGet<ApiAccountJSON>('v1/accounts/lookup', {
      acct,
    });
    setAccount(found);
    setVerification(await apiGetVerification(found.id));
  }, [acct]);

  useEffect(() => {
    load().catch(() => {
      setError(true);
    });
  }, [load]);

  const name = account ? account.display_name || account.username : acct;

  const handleWithdraw = useCallback(
    (layer: VerificationLayer) => {
      if (!account) return;
      void confirm({
        title: intl.formatMessage(messages.withdrawTitle, { name }),
        message: intl.formatMessage(messages.withdrawBody),
        confirmLabel: intl.formatMessage(messages.withdraw),
        destructive: true,
      }).then((ok) =>
        ok
          ? apiWithdrawVerification(account.id, layer)
              .then(load)
              .catch(() => {
                setError(true);
              })
          : undefined,
      );
    },
    [account, confirm, intl, load, name],
  );

  const back = { href: `/@${acct}`, label: name };

  let body: React.ReactNode;
  if (error) body = <EmptyState title={intl.formatMessage(messages.error)} />;
  else if (!verification)
    body = <LoadingState label={intl.formatMessage(messages.loading)} />;
  else if (!verification.tick)
    body = (
      <EmptyState title={intl.formatMessage(messages.missing, { name })} />
    );
  else
    body = LAYERS.map((layer) => (
      <Layer
        key={layer}
        layer={layer}
        verification={verification}
        name={name}
        onWithdraw={handleWithdraw}
      />
    ));

  return (
    <Stage>
      <Helmet>
        <title>{intl.formatMessage(messages.title)}</title>
      </Helmet>
      <KornerDetail
        className='verified'
        back={back}
        title={intl.formatMessage(messages.title)}
        subtitle={name}
      >
        {body}
      </KornerDetail>
      {confirmDialog}
    </Stage>
  );
};

// eslint-disable-next-line import/no-default-export
export default Verified;
