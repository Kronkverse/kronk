import { useCallback, useState } from 'react';

import {
  FormattedMessage,
  FormattedDate,
  defineMessages,
  useIntl,
} from 'react-intl';

import { Link, useHistory } from 'react-router-dom';

import CampaignIcon from '@/material-icons/400-24px/campaign.svg?react';
import DeleteIcon from '@/material-icons/400-24px/delete.svg?react';
import EditIcon from '@/material-icons/400-24px/edit.svg?react';
import { showAlert } from 'mastodon/actions/alerts';
import api from 'mastodon/api';
import { AttachmentSection } from 'mastodon/components/attachment_section';
import { ConfirmDialog } from 'mastodon/components/confirm_dialog';
import { useRegisterPageAction } from 'mastodon/features/ui/components/page_action_context';
import { me } from 'mastodon/initial_state';
import { useAppDispatch } from 'mastodon/store';

import type { Proposal } from '../types';

import { ProposalAttachments } from './proposal_attachments';
import { ProposalBacking } from './proposal_backing';
import { ProposalComments } from './proposal_comments';
import { ProposalPlace } from './proposal_place';
import { ProposalShareForm } from './proposal_share_form';

const messages = defineMessages({
  editFromMenu: {
    id: 'governance.page_action.edit',
    defaultMessage: 'Edit proposal',
  },
  withdraw: {
    id: 'governance.page_action.withdraw',
    defaultMessage: 'Withdraw proposal',
  },
  withdrawTitle: {
    id: 'governance.withdraw.title',
    defaultMessage: 'Withdraw “{title}”?',
  },
  withdrawBody: {
    id: 'governance.withdraw.body',
    defaultMessage:
      'It comes off the board and anyone backing it gets their ₭ back. This can’t be undone.',
  },
  shareToFeed: {
    id: 'kommons.page_action.share_to_feed',
    defaultMessage: 'Share to feed',
  },
  shared: { id: 'kommons.share.shared', defaultMessage: 'Shared to your feed' },
  withdrawFailed: {
    id: 'governance.withdraw.failed',
    defaultMessage: 'Couldn’t withdraw it. Refresh and try again.',
  },
});

const statusLabels: Record<Proposal['status'], string> = {
  open: 'Open',
  claimed: 'Claimed',
  closed: 'Closed',
  annulled: 'Annulled',
  actioned: 'Actioned',
};

const TITLE_MAX = 240;

export const ProposalDetail: React.FC<{
  proposal: Proposal;
  onVoteUpdate: (updated: Proposal) => void;
}> = ({ proposal, onVoteUpdate }) => {
  const [editing, setEditing] = useState(false);
  const [editTitle, setEditTitle] = useState(proposal.title);
  const [editBody, setEditBody] = useState(proposal.body);
  const [saving, setSaving] = useState(false);
  const [editError, setEditError] = useState<string | null>(null);
  const [closing, setClosing] = useState(false);
  const [closeNotes, setCloseNotes] = useState('');
  const [closePending, setClosePending] = useState(false);
  const [closeError, setCloseError] = useState<string | null>(null);
  const [claimPending, setClaimPending] = useState(false);
  const [claimError, setClaimError] = useState<string | null>(null);

  const isProposer = proposal.created_by_account.id === me;
  const isClaimant = proposal.claimed_by_account?.id === me;
  // Anyone signed in can claim an open proposal; only the claimant can hand
  // it back. (docs/spaces/kommons.md, Dev workflow.)
  const canClaim = !!me && proposal.status === 'open';
  const canUnclaim = isClaimant && proposal.status === 'claimed';
  // Once it is claimed, anyone else can join the claimant on it, and leave
  // again.
  const joined = proposal.joined_accounts;
  const hasJoined = joined.some((account) => account.id === me);
  const canJoin =
    !!me && proposal.status === 'claimed' && !isClaimant && !hasJoined;
  const canLeave = proposal.status === 'claimed' && hasJoined;
  // The claimant marks it actioned once their work has merged — but never on
  // their own proposal: whoever closes (and gets paid) can't also say the work
  // is done. A steward does it for them.
  const canAction = canUnclaim && !isProposer;
  const [confirmingAction, setConfirmingAction] = useState(false);
  const [actionPending, setActionPending] = useState(false);
  const [actionError, setActionError] = useState<string | null>(null);

  const handleActionAsk = useCallback(() => {
    setActionError(null);
    setConfirmingAction(true);
  }, []);

  const handleActionCancel = useCallback(() => {
    setConfirmingAction(false);
  }, []);

  const handleActionConfirm = useCallback(async () => {
    setActionPending(true);
    setActionError(null);
    try {
      const res = await api().post<Proposal>(
        `/api/v1/proposals/${proposal.id}/action`,
      );
      onVoteUpdate(res.data);
      setConfirmingAction(false);
    } catch {
      setActionError('Couldn’t mark it actioned. Refresh and try again.');
    } finally {
      setActionPending(false);
    }
  }, [proposal.id, onVoteUpdate]);

  const handleActionConfirmClick = useCallback(() => {
    void handleActionConfirm();
  }, [handleActionConfirm]);

  const handleClaimToggle = useCallback(async () => {
    setClaimPending(true);
    setClaimError(null);
    const action = proposal.status === 'claimed' ? 'unclaim' : 'claim';
    try {
      const res = await api().post<Proposal>(
        `/api/v1/proposals/${proposal.id}/${action}`,
      );
      onVoteUpdate(res.data);
    } catch {
      setClaimError(
        action === 'claim'
          ? 'Couldn’t claim it. Someone may have just claimed it; refresh to see.'
          : 'Couldn’t unclaim it. Refresh and try again.',
      );
    } finally {
      setClaimPending(false);
    }
  }, [proposal.id, proposal.status, onVoteUpdate]);

  const handleClaimClick = useCallback(() => {
    void handleClaimToggle();
  }, [handleClaimToggle]);

  const handleJoinToggle = useCallback(() => {
    setClaimPending(true);
    setClaimError(null);
    api()
      .post<Proposal>(
        `/api/v1/proposals/${proposal.id}/${hasJoined ? 'leave' : 'join'}`,
      )
      .then((res) => {
        onVoteUpdate(res.data);
        return undefined;
      })
      .catch(() => {
        setClaimError('That didn’t work. Refresh and try again.');
      })
      .finally(() => {
        setClaimPending(false);
      });
  }, [proposal.id, hasJoined, onVoteUpdate]);

  const handleEditOpen = useCallback(() => {
    setEditTitle(proposal.title);
    setEditBody(proposal.body);
    setEditError(null);
    setEditing(true);
  }, [proposal.title, proposal.body]);

  // Edit lives in the Ж menu (docs/design.md): the proposer gets an Edit
  // proposal moon until the proposal is actioned. No inline Edit button.
  const intl = useIntl();
  useRegisterPageAction(
    {
      key: 'edit',
      label: intl.formatMessage(messages.editFromMenu),
      icon: EditIcon,
      iconId: 'edit',
    },
    handleEditOpen,
    isProposer && proposal.status !== 'actioned' && !editing && !closing,
  );

  // Withdraw, also in the Ж menu: the proposer taking back a proposal they no
  // longer want, while nobody else is on it (Kronk::ProposalStates.withdraw!).
  const history = useHistory();
  const [confirmingWithdraw, setConfirmingWithdraw] = useState(false);
  const [withdrawError, setWithdrawError] = useState<string | null>(null);
  const canWithdraw =
    isProposer &&
    (proposal.status === 'open' ||
      (proposal.status === 'claimed' && isClaimant && joined.length === 0));
  const askWithdraw = useCallback(() => {
    setWithdrawError(null);
    setConfirmingWithdraw(true);
  }, []);
  const cancelWithdraw = useCallback(() => {
    setConfirmingWithdraw(false);
  }, []);
  const handleWithdraw = useCallback(() => {
    setConfirmingWithdraw(false);
    api()
      .post<Proposal>(`/api/v1/proposals/${proposal.id}/withdraw`)
      .then(() => {
        history.push('/hub/kommons');
        return undefined;
      })
      .catch(() => {
        setWithdrawError(intl.formatMessage(messages.withdrawFailed));
      });
  }, [proposal.id, history, intl]);
  useRegisterPageAction(
    {
      key: 'withdraw',
      label: intl.formatMessage(messages.withdraw),
      icon: DeleteIcon,
      iconId: 'delete',
    },
    askWithdraw,
    canWithdraw && !editing && !closing,
  );

  // Share to feed, in the Ж menu for anyone signed in (Kommons "Add share
  // function to proposals"): a post with your note and the proposal's card.
  // Not for a withdrawn proposal.
  const dispatch = useAppDispatch();
  const [sharing, setSharing] = useState(false);
  const handleShareOpen = useCallback(() => {
    setSharing(true);
  }, []);
  const handleShareCancel = useCallback(() => {
    setSharing(false);
  }, []);
  const handleShared = useCallback(() => {
    setSharing(false);
    dispatch(showAlert({ message: messages.shared }));
  }, [dispatch]);
  useRegisterPageAction(
    {
      key: 'share-to-feed',
      label: intl.formatMessage(messages.shareToFeed),
      // A megaphone, not the share glyph: the Ж menu's own Share (send,
      // copy link) already wears that.
      icon: CampaignIcon,
      iconId: 'campaign',
    },
    handleShareOpen,
    !!me && proposal.status !== 'annulled' && !editing && !closing,
  );

  const handleEditCancel = useCallback(() => {
    setEditing(false);
  }, []);

  const handleEditTitleChange = useCallback(
    (e: React.ChangeEvent<HTMLInputElement>) => {
      setEditTitle(e.target.value);
    },
    [],
  );

  const handleEditBodyChange = useCallback(
    (e: React.ChangeEvent<HTMLTextAreaElement>) => {
      setEditBody(e.target.value);
    },
    [],
  );

  const handleEditSave = useCallback(
    async (e: React.FormEvent) => {
      e.preventDefault();
      setSaving(true);
      setEditError(null);
      try {
        const res = await api().patch<Proposal>(
          `/api/v1/proposals/${proposal.id}`,
          {
            proposal: { title: editTitle, body: editBody },
          },
        );
        onVoteUpdate(res.data);
        setEditing(false);
      } catch {
        setEditError('Failed to save changes.');
      } finally {
        setSaving(false);
      }
    },
    [proposal.id, editTitle, editBody, onVoteUpdate],
  );

  const handleEditSaveSubmit = useCallback(
    (e: React.FormEvent) => {
      void handleEditSave(e);
    },
    [handleEditSave],
  );

  const handleCloseOpen = useCallback(() => {
    setCloseNotes('');
    setCloseError(null);
    setClosing(true);
  }, []);

  const handleCloseCancel = useCallback(() => {
    setClosing(false);
  }, []);

  const handleCloseNotesChange = useCallback(
    (e: React.ChangeEvent<HTMLTextAreaElement>) => {
      setCloseNotes(e.target.value);
    },
    [],
  );

  const handleCloseSubmit = useCallback(
    async (e: React.FormEvent) => {
      e.preventDefault();
      setClosePending(true);
      setCloseError(null);
      try {
        const res = await api().post<Proposal>(
          `/api/v1/proposals/${proposal.id}/close`,
          {
            outcome_notes: closeNotes.trim() || null,
          },
        );
        onVoteUpdate(res.data);
        setClosing(false);
      } catch {
        setCloseError('Couldn’t close it. Refresh and try again.');
      } finally {
        setClosePending(false);
      }
    },
    [proposal.id, closeNotes, onVoteUpdate],
  );

  const handleCloseSubmitClick = useCallback(
    (e: React.FormEvent) => {
      void handleCloseSubmit(e);
    },
    [handleCloseSubmit],
  );

  return (
    <div className='kommons-detail'>
      <div className='kommons-detail__page'>
        {/* No local ← All proposals — the Frame's SpaceBadge in the
            SpaceNav slot returns to /hub/kommons (the korner root).
            Users who want the proposal list specifically can rotate
            at the root. (Tal 2026-08-12.) */}

        {closing ? (
          <form
            className='kommons-form kommons-form--inline'
            onSubmit={handleCloseSubmitClick}
          >
            <h3 className='kommons-form__heading'>
              <FormattedMessage
                id='governance.close.heading'
                defaultMessage='Close this proposal'
              />
            </h3>
            <p className='kommons-form__hint'>
              <FormattedMessage
                id='governance.close.hint'
                defaultMessage='Happy with the work? Backers already have their Koin back; closing pays you for proposing it. It closes by itself fourteen days after it was built. Optionally add outcome notes.'
              />
            </p>
            {closeError && <p className='kommons-form__error'>{closeError}</p>}
            <label className='kommons-form__label'>
              <span className='kommons-form__label-text'>
                <FormattedMessage
                  id='governance.close.notes_label'
                  defaultMessage='Outcome notes (optional)'
                />
              </span>
              <textarea
                className='kommons-form__textarea'
                value={closeNotes}
                onChange={handleCloseNotesChange}
                rows={4}
                placeholder='Describe the outcome…'
              />
            </label>
            <div className='kommons-form__actions'>
              <button
                type='button'
                className='kommons-form__cancel-btn'
                onClick={handleCloseCancel}
                disabled={closePending}
              >
                <FormattedMessage
                  id='governance.form.cancel'
                  defaultMessage='Cancel'
                />
              </button>
              <button
                type='submit'
                className='kommons-form__submit-btn kommons-form__submit-btn--deliver'
                disabled={closePending}
              >
                {closePending ? (
                  <FormattedMessage
                    id='governance.close.submitting'
                    defaultMessage='Closing…'
                  />
                ) : (
                  <FormattedMessage
                    id='governance.close.submit'
                    defaultMessage='Close proposal'
                  />
                )}
              </button>
            </div>
          </form>
        ) : editing ? (
          <form
            className='kommons-form kommons-form--inline'
            onSubmit={handleEditSaveSubmit}
          >
            <h3 className='kommons-form__heading'>
              <FormattedMessage
                id='governance.edit_proposal'
                defaultMessage='Edit proposal'
              />
            </h3>
            {editError && <p className='kommons-form__error'>{editError}</p>}
            <label className='kommons-form__label'>
              <span className='kommons-form__label-text'>
                <FormattedMessage
                  id='governance.form.title'
                  defaultMessage='Title'
                />
              </span>
              <input
                className='kommons-form__input'
                type='text'
                value={editTitle}
                onChange={handleEditTitleChange}
                maxLength={TITLE_MAX}
                required
              />
            </label>
            <label className='kommons-form__label'>
              <span className='kommons-form__label-text'>
                <FormattedMessage
                  id='governance.form.body'
                  defaultMessage='Description'
                />
              </span>
              <textarea
                className='kommons-form__textarea'
                value={editBody}
                onChange={handleEditBodyChange}
                rows={6}
                required
              />
            </label>
            <div className='kommons-form__actions'>
              <button
                type='button'
                className='kommons-form__cancel-btn'
                onClick={handleEditCancel}
                disabled={saving}
              >
                <FormattedMessage
                  id='governance.form.cancel'
                  defaultMessage='Cancel'
                />
              </button>
              <button
                type='submit'
                className='kommons-form__submit-btn'
                disabled={saving}
              >
                {saving ? (
                  <FormattedMessage
                    id='governance.form.saving'
                    defaultMessage='Saving…'
                  />
                ) : (
                  <FormattedMessage
                    id='governance.form.save'
                    defaultMessage='Save changes'
                  />
                )}
              </button>
            </div>
          </form>
        ) : (
          <>
            <div className='kommons-detail__topbar'>
              <div className='kommons-detail__title-row'>
                <h1 className='kommons-detail__title'>{proposal.title}</h1>
                {isProposer && proposal.status === 'actioned' && (
                  <button
                    type='button'
                    className='kommons-detail__action-btn kommons-detail__action-btn--deliver'
                    onClick={handleCloseOpen}
                  >
                    <FormattedMessage
                      id='governance.action.close'
                      defaultMessage='Close proposal'
                    />
                  </button>
                )}
              </div>
              {proposal.summary && (
                <p className='kommons-detail__summary'>{proposal.summary}</p>
              )}
            </div>

            {/* What it's Konnected to, as small squares under its title, as on a
                projekt (Tal, 2026-12-15). */}
            <AttachmentSection
              korner='kommons'
              recordId={proposal.id}
              canManage={isProposer || isClaimant}
              squares
            />

            {/* Stripped back (Tal 2026-10-10): no kind label, no size, no
                section boxes or headings, no how-it-works copy. What it is,
                who and where, support, then the conversation. Explaining
                how Kommons works is a job for a page-info moon, not
                paragraphs on every proposal. */}
            <div className='kommons-detail__body'>{proposal.body}</div>

            <p className='kommons-detail__meta'>
              <span>@{proposal.created_by_account.username}</span>
              <span>
                <FormattedDate
                  value={proposal.created_at}
                  day='numeric'
                  month='short'
                  year='numeric'
                />
              </span>
              {proposal.node_id && (
                <Link
                  to={`/hub/kommons/node/${proposal.node_id}`}
                  className='kommons-detail__node'
                >
                  {proposal.node_label ?? proposal.node_id}
                </Link>
              )}
              {/* Open is the normal state, so it goes unsaid. */}
              {proposal.status === 'claimed' && proposal.claimed_by_account ? (
                <span className='kommons-detail__state'>
                  {joined.length > 0 ? (
                    <FormattedMessage
                      id='governance.detail.claimed_by_with'
                      defaultMessage='claimed by @{name}, with {others}'
                      values={{
                        name: proposal.claimed_by_account.username,
                        others: joined
                          .map((account) => `@${account.username}`)
                          .join(', '),
                      }}
                    />
                  ) : (
                    <FormattedMessage
                      id='governance.detail.claimed_by'
                      defaultMessage='claimed by @{name}'
                      values={{ name: proposal.claimed_by_account.username }}
                    />
                  )}
                </span>
              ) : (
                proposal.status !== 'open' && (
                  <span className='kommons-detail__state'>
                    {statusLabels[proposal.status]}
                  </span>
                )
              )}
            </p>

            <ProposalBacking proposal={proposal} onUpdate={onVoteUpdate} />

            {/* A Konnected record with something to show (a Place's map) keeps a
                card of its own; its square is under the title. */}
            <AttachmentSection
              korner='kommons'
              recordId={proposal.id}
              cardsOnly
            />

            <ProposalComments proposalId={proposal.id} />

            {/* Builders are a minority of readers, so their tools sit at the
                foot of the page: claim / hand back / mark actioned, and the
                files for whoever builds it. */}
            <div className='kommons-detail__builder'>
              <ProposalAttachments proposalId={proposal.id}>
                {(canJoin || canLeave) && (
                  <>
                    {canJoin && (
                      <span className='kommons-detail__builder-label'>
                        <FormattedMessage
                          id='governance.detail.helping_build'
                          defaultMessage='Helping build this?'
                        />
                      </span>
                    )}
                    <button
                      type='button'
                      className='kommons-detail__link-btn'
                      onClick={handleJoinToggle}
                      disabled={claimPending}
                    >
                      {canJoin ? (
                        <FormattedMessage
                          id='governance.action.join'
                          defaultMessage='Join'
                        />
                      ) : (
                        <FormattedMessage
                          id='governance.action.leave'
                          defaultMessage='Leave'
                        />
                      )}
                    </button>
                  </>
                )}
                {(canClaim || canUnclaim) && !confirmingAction && (
                  <>
                    {canClaim && (
                      <>
                        <span className='kommons-detail__builder-label'>
                          <FormattedMessage
                            id='governance.detail.building_this'
                            defaultMessage='Building this?'
                          />
                        </span>
                        <button
                          type='button'
                          className='kommons-detail__link-btn'
                          onClick={handleClaimClick}
                          disabled={claimPending}
                        >
                          <FormattedMessage
                            id='governance.action.claim'
                            defaultMessage='Claim'
                          />
                        </button>
                      </>
                    )}
                    {canAction && (
                      <button
                        type='button'
                        className='kommons-detail__link-btn'
                        onClick={handleActionAsk}
                      >
                        <FormattedMessage
                          id='governance.action.mark_actioned'
                          defaultMessage='Mark actioned'
                        />
                      </button>
                    )}
                    {canUnclaim && (
                      <button
                        type='button'
                        className='kommons-detail__link-btn'
                        onClick={handleClaimClick}
                        disabled={claimPending}
                      >
                        <FormattedMessage
                          id='governance.action.unclaim'
                          defaultMessage='Unclaim'
                        />
                      </button>
                    )}
                  </>
                )}
              </ProposalAttachments>
              <ProposalPlace
                proposal={proposal}
                canPlace={isClaimant || hasJoined}
                onUpdate={onVoteUpdate}
              />
              {claimError && (
                <p className='kommons-form__error'>{claimError}</p>
              )}
              {withdrawError && (
                <p className='kommons-form__error'>{withdrawError}</p>
              )}
              {confirmingAction && (
                <div className='kommons-detail__confirm'>
                  <p className='kommons-detail__confirm-text'>
                    <FormattedMessage
                      id='governance.detail.action_confirm'
                      defaultMessage='Has your work merged to main? Marking it actioned returns backers’ Koin and asks @{name} to close it. This can’t be undone.'
                      values={{ name: proposal.created_by_account.username }}
                    />
                  </p>
                  <div className='kommons-form__actions'>
                    <button
                      type='button'
                      className='kommons-form__cancel-btn'
                      onClick={handleActionCancel}
                      disabled={actionPending}
                    >
                      <FormattedMessage
                        id='governance.form.cancel'
                        defaultMessage='Cancel'
                      />
                    </button>
                    <button
                      type='button'
                      className='kommons-form__submit-btn kommons-form__submit-btn--deliver'
                      onClick={handleActionConfirmClick}
                      disabled={actionPending}
                    >
                      <FormattedMessage
                        id='governance.action.mark_actioned_confirm'
                        defaultMessage='Yes, mark actioned'
                      />
                    </button>
                  </div>
                  {actionError && (
                    <p className='kommons-form__error'>{actionError}</p>
                  )}
                </div>
              )}
              {isClaimant && isProposer && proposal.status === 'claimed' && (
                <p className='kommons-detail__builder-note'>
                  <FormattedMessage
                    id='governance.detail.own_action_hint'
                    defaultMessage='When your work has merged, ask a steward to mark it actioned. You can’t action your own proposal.'
                  />
                </p>
              )}
            </div>
          </>
        )}
      </div>
      {sharing && (
        <ProposalShareForm
          proposal={proposal}
          onSuccess={handleShared}
          onCancel={handleShareCancel}
        />
      )}
      {confirmingWithdraw && (
        <ConfirmDialog
          title={intl.formatMessage(messages.withdrawTitle, {
            title: proposal.title,
          })}
          message={intl.formatMessage(messages.withdrawBody)}
          confirmLabel={intl.formatMessage(messages.withdraw)}
          destructive
          onConfirm={handleWithdraw}
          onCancel={cancelWithdraw}
        />
      )}
    </div>
  );
};
