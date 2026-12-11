import { useEffect, useState } from 'react';

import { defineMessages, useIntl } from 'react-intl';

import { Link } from 'react-router-dom';

import api from 'mastodon/api';

import type { Proposal } from '../types';

import { ProposalCard } from './proposal_card';

// The Plan: the Kommons home, laid out by where each proposal stands
// (docs/spaces/kommons.md, The Plan). Order carries the meaning, so there
// are no counts or ranks: what you are asked to close, the Directions, what
// is being built now and next, what has been proposed and nobody is on yet,
// and, folded away, what is for later and what each release has shipped.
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

const shippedMessage = defineMessages({
  shipped: { id: 'governance.plan.shipped', defaultMessage: 'Shipped' },
});

// What each release took to main, newest first (`/api/v1/kommons/shipped`).
interface Release {
  version: string;
  proposals: { id: string; title: string }[];
}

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
  const [releases, setReleases] = useState<Release[]>([]);

  useEffect(() => {
    let active = true;
    api()
      .get<Release[]>('/api/v1/kommons/shipped')
      .then((res) => {
        if (active) setReleases(res.data);
        return res;
      })
      .catch(() => undefined);
    return () => {
      active = false;
    };
  }, []);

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
          <details key={key} className='kommons-plan__folded'>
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
      {releases.length > 0 && (
        <details className='kommons-plan__folded'>
          <summary className='korner-section-heading'>
            {intl.formatMessage(shippedMessage.shipped)}
          </summary>
          {releases.map((release) => (
            <div key={release.version} className='kommons-plan__release'>
              <span className='kommons-plan__version'>{release.version}</span>
              <ul>
                {release.proposals.map((proposal) => (
                  <li key={proposal.id}>
                    <Link
                      to={{
                        pathname: `/hub/kommons/p/${proposal.id}`,
                        state: { backTo: '/hub/kommons' },
                      }}
                    >
                      {proposal.title}
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </details>
      )}
    </div>
  );
};
