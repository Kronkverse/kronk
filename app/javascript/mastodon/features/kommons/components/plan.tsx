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
//
// On a wide screen the middle of it becomes a timeline read left to right:
// Shipped behind, Now, Next, and Later ahead, side by side and all open, with
// the Directions across the top and what is only proposed underneath.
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

// The same breakpoint as `.kommons-plan__timeline` in _kommons.scss.
const WIDE = '(min-width: 1200px)';

const useWide = () => {
  const [wide, setWide] = useState(() => window.matchMedia(WIDE).matches);

  useEffect(() => {
    const query = window.matchMedia(WIDE);
    const update = () => {
      setWide(query.matches);
    };
    query.addEventListener('change', update);
    return () => {
      query.removeEventListener('change', update);
    };
  }, []);

  return wide;
};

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
  const wide = useWide();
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

  const tiles = (key: SectionKey) => {
    const rows = proposals.filter((p) => sectionOf(p) === key);
    if (rows.length === 0) return null;

    return (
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
  };

  const shipped = releases.length > 0 && (
    <>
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
    </>
  );

  // A section with its heading; nothing when it has no content, unless it
  // is a stop on the timeline, which keeps its place.
  const section = (
    key: SectionKey | 'shipped',
    content: React.ReactNode,
    { folded = false, keep = false } = {},
  ) => {
    if (!content && !keep) return null;

    const heading =
      key === 'shipped'
        ? intl.formatMessage(shippedMessage.shipped)
        : intl.formatMessage(messages[key]);

    return folded ? (
      <details key={key} className='kommons-plan__folded'>
        <summary className='korner-section-heading'>{heading}</summary>
        {content}
      </details>
    ) : (
      <section key={key} className={`kommons-plan__${key}`}>
        <h3 className='korner-section-heading'>{heading}</h3>
        {content}
      </section>
    );
  };

  if (wide) {
    return (
      <div className='kommons-plan'>
        {section('close', tiles('close'))}
        {section('ongoing', tiles('ongoing'))}
        <div className='kommons-plan__timeline'>
          {section('shipped', shipped, { keep: true })}
          {section('now', tiles('now'), { keep: true })}
          {section('next', tiles('next'), { keep: true })}
          {section('later', tiles('later'), { keep: true })}
        </div>
        {section('proposed', tiles('proposed'))}
      </div>
    );
  }

  return (
    <div className='kommons-plan'>
      {section('close', tiles('close'))}
      {section('ongoing', tiles('ongoing'))}
      {section('now', tiles('now'))}
      {section('next', tiles('next'))}
      {section('proposed', tiles('proposed'))}
      {section('later', tiles('later'), { folded: true })}
      {section('shipped', shipped, { folded: true })}
    </div>
  );
};
