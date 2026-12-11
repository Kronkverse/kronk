import { defineMessages, useIntl } from 'react-intl';

import type { Proposal } from '../types';

import { ProposalCard } from './proposal_card';

// The Plan: the Kommons home, laid out by where each proposal stands
// (docs/spaces/kommons.md, The Plan). Order carries the meaning, so there
// are no counts or ranks: what you are asked to close, the Directions, what
// is being built now and next, what has been proposed and nobody is on yet,
// and, folded away, what is for later.
const messages = defineMessages({
  close: {
    id: 'governance.plan.yours_to_close',
    defaultMessage: 'Yours to close',
  },
  ongoing: { id: 'governance.plan.ongoing', defaultMessage: 'Direction' },
  now: { id: 'governance.plan.now', defaultMessage: 'Now' },
  next: { id: 'governance.plan.next', defaultMessage: 'Next' },
  proposed: { id: 'governance.plan.proposed', defaultMessage: 'Proposed' },
  later: { id: 'governance.plan.later', defaultMessage: 'Later' },
});

type SectionKey = keyof typeof messages;

const ORDER: SectionKey[] = [
  'close',
  'ongoing',
  'now',
  'next',
  'proposed',
  'later',
];

const sectionOf = (proposal: Proposal): SectionKey => {
  if (proposal.status === 'actioned') return 'close';
  if (proposal.status === 'claimed') return proposal.horizon ?? 'now';
  return 'proposed';
};

export const Plan: React.FC<{
  proposals: Proposal[];
  onSelect: (id: string) => void;
}> = ({ proposals, onSelect }) => {
  const intl = useIntl();

  return (
    <div className='kommons-plan'>
      {ORDER.map((key) => {
        const rows = proposals.filter((p) => sectionOf(p) === key);
        if (rows.length === 0) return null;

        const list = (
          <div className='kommons-page__list'>
            {rows.map((proposal) => (
              <ProposalCard
                key={proposal.id}
                proposal={proposal}
                onSelect={onSelect}
              />
            ))}
          </div>
        );

        return key === 'later' ? (
          <details key={key} className='kommons-plan__later'>
            <summary className='korner-section-heading'>
              {intl.formatMessage(messages[key])}
            </summary>
            {list}
          </details>
        ) : (
          <section key={key}>
            <h3 className='korner-section-heading'>
              {intl.formatMessage(messages[key])}
            </h3>
            {list}
          </section>
        );
      })}
    </div>
  );
};
