import { useCallback, useState } from 'react';

import { defineMessages, FormattedMessage, useIntl } from 'react-intl';

import classNames from 'classnames';

import ChatBubbleIcon from '@/material-icons/400-24px/chat_bubble.svg?react';
import ConstructionIcon from '@/material-icons/400-24px/construction.svg?react';
import AttachFileIcon from '@/material-icons/400-24px/description.svg?react';
import api from 'mastodon/api';
import { Icon } from 'mastodon/components/icon';
import {
  StandardCard,
  CardBadge,
  CardTitle,
  CardBody,
  CardMeta,
  CardActions,
} from 'mastodon/components/standard_card';
import { WavingHandBadge } from 'mastodon/components/waving_hand_badge';
import { useKorner } from 'mastodon/hooks/useKorner';
import { useKornerIcon } from 'mastodon/hooks/useKornerIcon';
import { me } from 'mastodon/initial_state';
import { selectUnreadProposalIds } from 'mastodon/selectors/notifications';
import { useAppSelector } from 'mastodon/store';

import type { Proposal } from '../types';

// A proposal as a tile on the Kommons board (and on node / Space pages).
//
// Tile grid, 2026-10-10 (Tal: the old single column was "an endless list of
// hard-to-differentiate cards… it makes the eyes glaze over"). Every card
// had the same five things, four of them identical card to card (@tal, the
// avatar, "0 backers", "₭0 BACKED"), and nothing big enough to tell one from
// the next. Now each tile:
//
//   [space icon] SPACE                       ₭10
//                                         1 backer
//   Title
//   Summary — what's being asked (two lines)
//   │ @someone  the latest comment           (when there is one)
//   ⚒ @pargo is building this               (when claimed)
//   (P) @proposer                    💬 3  📎 1
//
// The big space icon is what makes the tiles different from each other —
// spaces differ by icon, never colour. Every extra line only appears when
// there's something real behind it; nothing reads "0". All tiles are the
// same size (Tal: no bento).
//
// One tile carries a button: your own proposal, once actioned, has **Close
// proposal** under it (Tal 2026-10-12, Kommons proposal "Closed actioned
// proposals"). A release can action a dozen at once, and opening each one to
// close it was a chore. It closes on the tap, with no outcome notes; the
// proposal page still has the form for anyone who wants to leave some. The
// button sits beside the tile, not inside it, because the tile is itself a
// button.

// A pull request's stage, in a member's words. `merged` is on shadow, where
// it is tried before a release; `ready` is marked to go in the next one.
const stageMessages = defineMessages({
  open: { id: 'governance.build.open', defaultMessage: 'Being built' },
  merged: {
    id: 'governance.build.merged',
    defaultMessage: 'Built, being tried out',
  },
  ready: {
    id: 'governance.build.ready',
    defaultMessage: 'In the next release',
  },
});

const STATUS_LABELS: Record<Proposal['status'], string> = {
  open: 'Open',
  claimed: 'Claimed',
  actioned: 'Actioned',
  closed: 'Closed',
  annulled: 'Annulled',
};

// node_id like "kommons.index" → the space (korner) it's about.
const spaceSlug = (nodeId: string | null): string | undefined =>
  nodeId?.split('.')[0];

export const ProposalCard: React.FC<{
  proposal: Proposal;
  onSelect: (id: string) => void;
}> = ({ proposal: listed, onSelect }) => {
  const intl = useIntl();
  // What the server sent back after acting from the tile (close, claim or
  // join); the list that rendered us still holds the proposal as it was.
  const [closed, setClosed] = useState<Proposal | null>(null);
  const [closing, setClosing] = useState(false);
  const [closeFailed, setCloseFailed] = useState(false);
  const proposal = closed?.id === listed.id ? closed : listed;

  const handleClick = useCallback(() => {
    onSelect(proposal.id);
  }, [onSelect, proposal.id]);

  // One tap on the button under the tile: close your own actioned proposal,
  // claim an open one, or join one somebody has claimed.
  const act = useCallback(
    (action: 'close' | 'claim' | 'join') => {
      setClosing(true);
      setCloseFailed(false);
      api()
        .post<Proposal>(`/api/v1/proposals/${proposal.id}/${action}`)
        .then((res) => {
          setClosed(res.data);
          return undefined;
        })
        .catch(() => {
          setCloseFailed(true);
        })
        .finally(() => {
          setClosing(false);
        });
    },
    [proposal.id],
  );
  const handleClose = useCallback(() => {
    act('close');
  }, [act]);
  const handleClaim = useCallback(() => {
    act('claim');
  }, [act]);
  const handleJoin = useCallback(() => {
    act('join');
  }, [act]);

  const canClose =
    proposal.status === 'actioned' && proposal.created_by_account.id === me;
  // Claiming is open to everyone signed in (there is no list of who is a
  // dev yet, Tal 2026-10-12). Once claimed, the button becomes Join for
  // everyone not already on it.
  const joined = proposal.joined_accounts;
  const canClaim = !!me && proposal.status === 'open';
  const canJoin =
    !!me &&
    proposal.status === 'claimed' &&
    proposal.claimed_by_account?.id !== me &&
    !joined.some((account) => account.id === me);

  const { backing } = proposal;
  const slug = spaceSlug(proposal.node_id);
  const korner = useKorner(slug);
  const spaceLabel = slug ? (korner?.name ?? slug) : null;
  const KornerIconComponent = useKornerIcon(slug);
  // Waving-hand alert when this proposal has an unread notification
  // (e.g. its work was just marked actioned).
  const hasAlert = useAppSelector(selectUnreadProposalIds).has(proposal.id);
  const builder =
    proposal.status === 'claimed' ? proposal.claimed_by_account : null;

  // How far the build has got, for a claimed proposal: the reason it is for
  // later, or where its pull request stands on the way to a release.
  const stage = proposal.build?.stage;
  const buildLine =
    proposal.horizon === 'later' && proposal.horizon_note
      ? proposal.horizon_note
      : stage && stage !== 'shipped'
        ? intl.formatMessage(stageMessages[stage])
        : null;

  const tile = (
    <StandardCard
      as='button'
      variant='flow'
      className={classNames(
        'kommons-proposal',
        `kommons-proposal--${proposal.status}`,
      )}
      onClick={handleClick}
    >
      <CardBadge className='kommons-proposal__badge'>
        <span className='kommons-proposal__icon'>
          <Icon id={`space-${slug ?? 'unknown'}`} icon={KornerIconComponent} />
        </span>
        <span className='kommons-proposal__space'>{spaceLabel}</span>
      </CardBadge>

      {backing.total > 0 && (
        <CardActions className='kommons-proposal__backing'>
          <span className='kommons-proposal__backing-num'>
            ₭{backing.total}
          </span>
          <span className='kommons-proposal__backing-label'>
            {backing.my_stake > 0 ? (
              <FormattedMessage
                id='governance.card.my_stake'
                defaultMessage='you backed ₭{stake}'
                values={{ stake: backing.my_stake }}
              />
            ) : (
              <FormattedMessage
                id='governance.card.backers'
                defaultMessage='{count, plural, one {# backer} other {# backers}}'
                values={{ count: backing.backers }}
              />
            )}
          </span>
        </CardActions>
      )}

      <CardTitle className='kommons-proposal__title'>
        {hasAlert && (
          <WavingHandBadge
            className='kommons-proposal__alert'
            label='New activity'
          />
        )}
        {proposal.title}
      </CardTitle>

      <CardBody className='kommons-proposal__body'>
        {proposal.summary && (
          <p className='kommons-proposal__summary'>{proposal.summary}</p>
        )}
        {proposal.latest_comment && (
          <p className='kommons-proposal__quote'>
            <span className='kommons-proposal__quote-who'>
              @{proposal.latest_comment.username}
            </span>{' '}
            {proposal.latest_comment.body}
          </p>
        )}
        {builder && (
          <span className='kommons-proposal__builder'>
            <Icon id='construction' icon={ConstructionIcon} />
            {joined.length > 0 ? (
              <FormattedMessage
                id='governance.card.building_with'
                defaultMessage='@{name} and {count, plural, one {# other} other {# others}} are building this'
                values={{ name: builder.username, count: joined.length }}
              />
            ) : (
              <FormattedMessage
                id='governance.card.building'
                defaultMessage='@{name} is building this'
                values={{ name: builder.username }}
              />
            )}
          </span>
        )}
        {proposal.status === 'claimed' && buildLine && (
          <span className='kommons-proposal__state'>{buildLine}</span>
        )}
        {proposal.status !== 'open' && proposal.status !== 'claimed' && (
          <span className='kommons-proposal__state'>
            {STATUS_LABELS[proposal.status]}
          </span>
        )}
      </CardBody>

      <CardMeta className='kommons-proposal__meta'>
        <span className='kommons-proposal__proposer'>
          {proposal.created_by_account.avatar && (
            <img
              className='kommons-proposal__avatar'
              src={proposal.created_by_account.avatar}
              alt=''
              aria-hidden='true'
            />
          )}
          @{proposal.created_by_account.username}
        </span>
        {proposal.comments_count > 0 && (
          <span className='kommons-proposal__signal'>
            <Icon id='chat_bubble' icon={ChatBubbleIcon} />
            {proposal.comments_count}
          </span>
        )}
        {proposal.attachments_count > 0 && (
          <span className='kommons-proposal__signal'>
            <Icon id='attach_file' icon={AttachFileIcon} />
            {proposal.attachments_count}
          </span>
        )}
      </CardMeta>
    </StandardCard>
  );

  if (!canClose && !canClaim && !canJoin) return tile;

  return (
    <div className='kommons-proposal-closable'>
      {tile}
      {/* Inside the card's frame, under what it says (Kommons
          #117429941393735831). Siblings of the tile, which is itself a
          button, but drawn as one card with it. */}
      <div className='kommons-proposal-closable__actions'>
        {canClose && (
          <button
            type='button'
            className='kommons-proposal-closable__btn'
            onClick={handleClose}
            disabled={closing}
          >
            <FormattedMessage
              id='governance.action.close'
              defaultMessage='Close proposal'
            />
          </button>
        )}
        {canClaim && (
          <button
            type='button'
            className='kommons-proposal-closable__btn kommons-proposal-closable__btn--quiet'
            onClick={handleClaim}
            disabled={closing}
          >
            <FormattedMessage
              id='governance.action.claim'
              defaultMessage='Claim'
            />
          </button>
        )}
        {canJoin && (
          <button
            type='button'
            className='kommons-proposal-closable__btn kommons-proposal-closable__btn--quiet'
            onClick={handleJoin}
            disabled={closing}
          >
            <FormattedMessage
              id='governance.action.join'
              defaultMessage='Join'
            />
          </button>
        )}
      </div>
      {closeFailed && (
        <p className='kommons-proposal-closable__error' role='alert'>
          <FormattedMessage
            id='governance.card.action_failed'
            defaultMessage='That didn’t work. Try again.'
          />
        </p>
      )}
    </div>
  );
};
