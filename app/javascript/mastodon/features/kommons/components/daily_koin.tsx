import { useCallback, useState } from 'react';

import { defineMessages, FormattedMessage, useIntl } from 'react-intl';

import api from 'mastodon/api';
import { SettingsSection } from 'mastodon/features/settings/section';

import type { Wallet } from './koin_wallet';

const messages = defineMessages({
  amount: {
    id: 'kommons.settings.give_back_amount',
    defaultMessage: 'Koin to give back',
  },
});

// The daily Koin (docs/spaces/kommons.md, Koin and backing): what is building
// up from your share of each day's release, and giving Koin back to Kronk to
// be shared out in the next one.
export const DailyKoin: React.FC<{
  wallet: Wallet;
  onWallet: (wallet: Wallet) => void;
}> = ({ wallet, onWallet }) => {
  const intl = useIntl();
  const [giving, setGiving] = useState(false);
  const [amount, setAmount] = useState('');
  const [pending, setPending] = useState(false);
  const [failed, setFailed] = useState(false);

  const handleOpen = useCallback(() => {
    setFailed(false);
    setGiving(true);
  }, []);

  const handleCancel = useCallback(() => {
    setGiving(false);
    setAmount('');
  }, []);

  const handleAmount = useCallback((e: React.ChangeEvent<HTMLInputElement>) => {
    setAmount(e.target.value);
  }, []);

  const handleGive = useCallback(() => {
    setPending(true);
    setFailed(false);
    api()
      .post<Wallet>('/api/v1/token_balance/give_back', { amount })
      .then((res) => {
        onWallet(res.data);
        setGiving(false);
        setAmount('');
        return res;
      })
      .catch(() => {
        setFailed(true);
      })
      .finally(() => {
        setPending(false);
      });
  }, [amount, onWallet]);

  return (
    <SettingsSection
      heading={
        <FormattedMessage
          id='kommons.settings.daily_title'
          defaultMessage='The daily ₭oin'
        />
      }
      hint={
        <FormattedMessage
          id='kommons.settings.daily_lead'
          defaultMessage='One ₭oin is released every day and shared among everyone, by how much ₭oin each of us holds. Your share builds up here and lands in your wallet a whole ₭oin at a time.'
        />
      }
    >
      <p className='kommons-settings__staked-detail'>
        <FormattedMessage
          id='kommons.settings.daily_accruing'
          defaultMessage='₭{amount} building up.'
          values={{ amount: wallet.accruing.toFixed(2) }}
        />{' '}
        {!giving && wallet.available > 0 && (
          <button
            type='button'
            className='kommons-detail__link-btn'
            onClick={handleOpen}
          >
            <FormattedMessage
              id='kommons.settings.give_back'
              defaultMessage='Give ₭oin back'
            />
          </button>
        )}
      </p>
      {giving && (
        <div className='kommons-detail__confirm'>
          <p className='kommons-detail__confirm-text'>
            <FormattedMessage
              id='kommons.settings.give_back_confirm'
              defaultMessage='What you give back leaves your wallet and is shared among everyone in tomorrow’s release. This can’t be undone.'
            />
          </p>
          <div className='kommons-form__actions'>
            <input
              type='number'
              min={1}
              max={wallet.available}
              step={1}
              className='kommons-form__input kommons-form__input--narrow'
              value={amount}
              placeholder='₭'
              aria-label={intl.formatMessage(messages.amount)}
              onChange={handleAmount}
            />
            <button
              type='button'
              className='kommons-form__cancel-btn'
              onClick={handleCancel}
              disabled={pending}
            >
              <FormattedMessage
                id='governance.form.cancel'
                defaultMessage='Cancel'
              />
            </button>
            <button
              type='button'
              className='kommons-form__submit-btn'
              onClick={handleGive}
              disabled={pending || !amount}
            >
              <FormattedMessage
                id='kommons.settings.give_back_submit'
                defaultMessage='Give back'
              />
            </button>
          </div>
          {failed && (
            <p className='kommons-form__error'>
              <FormattedMessage
                id='kommons.settings.give_back_failed'
                defaultMessage='Couldn’t give that back. Enter a whole number of ₭oin you have available.'
              />
            </p>
          )}
        </div>
      )}
    </SettingsSection>
  );
};
