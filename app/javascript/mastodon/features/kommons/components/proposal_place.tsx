import { useCallback, useState } from 'react';

import { defineMessages, FormattedMessage, useIntl } from 'react-intl';

import api from 'mastodon/api';

import type { Proposal } from '../types';

type Horizon = NonNullable<Proposal['horizon']>;

const HORIZONS: Horizon[] = ['now', 'next', 'later', 'ongoing'];

const messages = defineMessages({
  now: { id: 'governance.plan.now', defaultMessage: 'Now' },
  next: { id: 'governance.plan.next', defaultMessage: 'Next' },
  later: { id: 'governance.plan.later', defaultMessage: 'Later' },
  ongoing: { id: 'governance.plan.ongoing', defaultMessage: 'Direction' },
  note: {
    id: 'governance.plan.note_placeholder',
    defaultMessage: 'Why? (big job, waiting on…)',
  },
});

// Where a claimed proposal sits on the Plan (docs/spaces/kommons.md, The
// Plan). Everyone reads it; the people building it set it.
export const ProposalPlace: React.FC<{
  proposal: Proposal;
  canPlace: boolean;
  onUpdate: (proposal: Proposal) => void;
}> = ({ proposal, canPlace, onUpdate }) => {
  const intl = useIntl();
  const [note, setNote] = useState(proposal.horizon_note ?? '');
  const [pending, setPending] = useState(false);
  const [failed, setFailed] = useState(false);

  const place = useCallback(
    (horizon: Horizon, withNote: string) => {
      setPending(true);
      setFailed(false);
      api()
        .post<Proposal>(`/api/v1/proposals/${proposal.id}/place`, {
          horizon,
          note: withNote,
        })
        .then((res) => {
          onUpdate(res.data);
          return res;
        })
        .catch(() => {
          setFailed(true);
        })
        .finally(() => {
          setPending(false);
        });
    },
    [proposal.id, onUpdate],
  );

  const handlePick = useCallback(
    (e: React.MouseEvent<HTMLButtonElement>) => {
      place(e.currentTarget.value as Horizon, note);
    },
    [place, note],
  );

  const handleNoteChange = useCallback(
    (e: React.ChangeEvent<HTMLInputElement>) => {
      setNote(e.target.value);
    },
    [],
  );

  const handleNoteSave = useCallback(() => {
    if (proposal.horizon && note !== (proposal.horizon_note ?? ''))
      place(proposal.horizon, note);
  }, [place, proposal.horizon, proposal.horizon_note, note]);

  if (proposal.status !== 'claimed' || !proposal.horizon) return null;

  if (!canPlace) {
    if (proposal.horizon === 'now') return null;
    return (
      <p className='kommons-detail__builder-note'>
        {intl.formatMessage(messages[proposal.horizon])}
        {proposal.horizon_note && `: ${proposal.horizon_note}`}
      </p>
    );
  }

  return (
    <div className='kommons-detail__place'>
      <span className='kommons-detail__builder-label'>
        <FormattedMessage
          id='governance.plan.label'
          defaultMessage='On the Plan'
        />
      </span>
      {HORIZONS.map((horizon) => (
        <button
          key={horizon}
          type='button'
          value={horizon}
          className='kommons-detail__link-btn'
          aria-pressed={proposal.horizon === horizon}
          onClick={handlePick}
          disabled={pending}
        >
          {intl.formatMessage(messages[horizon])}
        </button>
      ))}
      {proposal.horizon !== 'now' && (
        <input
          type='text'
          className='kommons-form__input'
          value={note}
          maxLength={140}
          placeholder={intl.formatMessage(messages.note)}
          aria-label={intl.formatMessage(messages.note)}
          onChange={handleNoteChange}
          onBlur={handleNoteSave}
        />
      )}
      {failed && (
        <p className='kommons-form__error'>
          <FormattedMessage
            id='governance.plan.failed'
            defaultMessage='Couldn’t move it. Refresh and try again.'
          />
        </p>
      )}
    </div>
  );
};
