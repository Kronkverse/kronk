import PropTypes from 'prop-types';
import { PureComponent, createRef } from 'react';
import { defineMessages, injectIntl, FormattedMessage } from 'react-intl';
import { Link } from 'react-router-dom';
import ImmutablePropTypes from 'react-immutable-proptypes';
import { connect } from 'react-redux';

import ArrowIcon from '@/material-icons/400-24px/arrow_right_alt.svg?react';
import HeartIcon from '@/material-icons/400-24px/favorite-fill.svg?react';
import HeartBorderIcon from '@/material-icons/400-24px/favorite.svg?react';
import { Icon } from 'mastodon/components/icon';
import { CaptionTextarea } from 'mastodon/features/albutts/components/caption_textarea';
import { Avatar } from './avatar';
import { RelativeTimestamp } from './relative_timestamp';
import { IconButton } from './icon_button';
import api from '../api';
import { importFetchedStatuses } from '../actions/importer';
import { showAlertForError } from '../actions/alerts';
import { deleteFromTimelines } from '../actions/timelines';
import { CommentMenu } from './status/comment_menu';

const messages = defineMessages({
  replyPlaceholder: { id: 'status.reply_placeholder', defaultMessage: 'Write a reply...' },
  send: { id: 'status.send_reply', defaultMessage: 'Send' },
  reply: { id: 'status.reply_inline', defaultMessage: 'Reply' },
  favourite: { id: 'status.favourite', defaultMessage: 'Froth' },
  removeFavourite: { id: 'status.remove_favourite', defaultMessage: 'Remove froth' },
  save: { id: 'status_replies.save', defaultMessage: 'Save' },
  cancel: { id: 'status_replies.cancel', defaultMessage: 'Cancel' },
  edited: { id: 'status_replies.edited', defaultMessage: 'edited' },
  removed: { id: 'status_replies.removed', defaultMessage: 'This comment has been removed' },
});

const mapStateToProps = (state) => ({
  currentAccount: state.getIn(['accounts', state.getIn(['meta', 'me'])]),
});

// Feed cards unmount and remount as you scroll, and each one with replies
// fetched its whole thread again every time. A thread fetched in the last
// minute is reused while its reply count is unchanged; a new reply, or
// posting one here, refetches. The oldest threads are dropped past
// MAX_CACHED_THREADS so a long scroll doesn't keep every thread it passed.
const contextCache = new Map();
const CONTEXT_TTL_MS = 60 * 1000;
const MAX_CACHED_THREADS = 200;

function cacheThread(statusId, count, descendants) {
  contextCache.delete(statusId);
  contextCache.set(statusId, { at: Date.now(), count, descendants });
  if (contextCache.size > MAX_CACHED_THREADS) {
    contextCache.delete(contextCache.keys().next().value);
  }
}

const MAX_DEPTH = 4;
const MAX_DIRECT_REPLIES = 5;
const MAX_NESTED_REPLIES = 3;

// Count all descendants in a reply tree node
function countDescendants(node) {
  if (!node.children || node.children.length === 0) return 0;
  return node.children.reduce((sum, child) => sum + 1 + countDescendants(child), 0);
}

// Whether a comment further down this one's branch is `id`.
function hasDescendant(node, id) {
  return !!id && (node.children || []).some(child => child.id === id || hasDescendant(child, id));
}

// Build a recursive reply tree from a flat list of descendants. A feed card
// shows the first few; `all` (the post's own page) shows every reply.
function buildReplyTree(descendants, parentId, all = false, depth = 0) {
  if (!all && depth >= MAX_DEPTH) return [];

  const limit = depth === 0 ? MAX_DIRECT_REPLIES : MAX_NESTED_REPLIES;
  const directReplies = descendants
    .filter(s => s.in_reply_to_id === parentId)
    .sort((a, b) => new Date(a.created_at) - new Date(b.created_at))
    .slice(0, all ? undefined : limit);

  return directReplies.map(reply => ({
    ...reply,
    children: buildReplyTree(descendants, reply.id, all, depth + 1),
  }));
}

class ReplyItem extends PureComponent {
  static propTypes = {
    reply: PropTypes.object.isRequired,
    depth: PropTypes.number,
    // The post the comments are on: a comment's time links to the comment
    // there, never to a page of its own.
    rootId: PropTypes.string.isRequired,
    rootAcct: PropTypes.string.isRequired,
    // A comment to pick out (the post page's `?comment=`): it is marked and
    // scrolled to, and the branches above it start open.
    highlightId: PropTypes.string,
    currentAccount: ImmutablePropTypes.map,
    onReplySubmit: PropTypes.func.isRequired,
    onFrothToggle: PropTypes.func.isRequired,
    // Your own comment's ⋯ menu (Kommons "Edit comment", 2026-12-21).
    onLoadSource: PropTypes.func.isRequired,
    onEditSave: PropTypes.func.isRequired,
    onDelete: PropTypes.func.isRequired,
    intl: PropTypes.object.isRequired,
  };

  static defaultProps = {
    depth: 0,
  };

  state = {
    showReplyInput: false,
    replyText: '',
    submitting: false,
    childrenExpanded: hasDescendant(this.props.reply, this.props.highlightId),
    // Replies here are plain API objects held in local state, not the
    // Redux store, so froth is tracked locally (optimistically) too.
    frothed: !!this.props.reply.favourited,
    frothCount: this.props.reply.favourites_count || 0,
    frothing: false,
    // Editing your own comment in place: its text, from the server.
    editing: false,
    editText: '',
    saving: false,
  };

  itemRef = createRef();

  componentDidMount() {
    if (this.props.highlightId === this.props.reply.id) {
      this.itemRef.current?.scrollIntoView({ block: 'center' });
    }
  }

  handleToggleFroth = () => {
    const { reply, onFrothToggle } = this.props;
    const { frothed, frothCount, frothing } = this.state;

    if (frothing) return;

    const next = !frothed;
    this.setState({ frothed: next, frothCount: Math.max(0, frothCount + (next ? 1 : -1)), frothing: true });

    onFrothToggle(reply.id, next).then((status) => {
      this.setState({ frothed: !!status.favourited, frothCount: status.favourites_count || 0, frothing: false });
    }).catch(() => {
      this.setState({ frothed, frothCount, frothing: false });
    });
  };

  handleEdit = () => {
    const { reply, onLoadSource } = this.props;
    onLoadSource(reply.id).then((text) => {
      this.setState({ editing: true, editText: text, showReplyInput: false });
    }).catch(() => {});
  };

  handleEditChange = (editText) => {
    this.setState({ editText });
  };

  handleEditCancel = () => {
    this.setState({ editing: false, editText: '' });
  };

  handleEditKeyDown = (e) => {
    if (e.key === 'Enter' && !e.shiftKey) {
      e.preventDefault();
      this.handleEditSave();
    }
    if (e.key === 'Escape') {
      this.handleEditCancel();
    }
  };

  handleEditSave = () => {
    const { reply, onEditSave } = this.props;
    const { editText, saving } = this.state;
    if (editText.trim().length === 0 || saving) return;
    this.setState({ saving: true });
    onEditSave(reply.id, editText).then(() => {
      this.setState({ editing: false, editText: '', saving: false });
    }).catch(() => {
      this.setState({ saving: false });
    });
  };

  handleDelete = () => {
    this.props.onDelete(this.props.reply.id);
  };

  handleToggleReply = () => {
    this.setState(state => ({ showReplyInput: !state.showReplyInput, replyText: '' }));
  };

  handleToggleChildren = () => {
    this.setState(state => ({ childrenExpanded: !state.childrenExpanded }));
  };

  handleReplyChange = (replyText) => {
    this.setState({ replyText });
  };

  handleReplyKeyDown = (e) => {
    if (e.key === 'Enter' && !e.shiftKey) {
      e.preventDefault();
      this.handleSubmit();
    }
    if (e.key === 'Escape') {
      this.setState({ showReplyInput: false, replyText: '' });
    }
  };

  handleSubmit = () => {
    const { reply, onReplySubmit } = this.props;
    const { replyText } = this.state;

    if (replyText.trim().length === 0 || this.state.submitting) return;

    this.setState({ submitting: true });

    // No "@name" put in front (Kommons #117430526030347476): the person
    // answered is told by the reply itself (`status.replied`), the same as
    // from the main composer. Only a direct message still needs the
    // mention, because the mention is what delivers it.
    const acct = reply.account.acct;
    let text = replyText;
    if (reply.visibility === 'direct' && !text.includes(`@${acct}`)) {
      text = `@${acct} ${text}`;
    }

    onReplySubmit(reply.id, text, reply.visibility).then(() => {
      this.setState({ replyText: '', submitting: false, showReplyInput: false });
    }).catch(() => {
      this.setState({ submitting: false });
    });
  };

  render() {
    const { reply, depth, rootId, rootAcct, highlightId, currentAccount, onReplySubmit, onFrothToggle, onLoadSource, onEditSave, onDelete, intl } = this.props;
    const { showReplyInput, replyText, submitting, childrenExpanded, frothed, frothCount, editing, editText, saving } = this.state;
    const account = reply.account;
    const mine = !!currentAccount && currentAccount.get('id') === account.id;
    // Removed while it had replies: a placeholder that keeps their place.
    const removed = !!reply.comment_removed;
    const avatarSize = depth === 0 ? 28 : 24;
    const childCount = reply.children ? reply.children.length : 0;
    const totalDescendants = countDescendants(reply);

    return (
      <div ref={this.itemRef} className={`status-replies__item status-replies__item--depth-${Math.min(depth, MAX_DEPTH)}${reply.id === highlightId ? ' status-replies__item--highlighted' : ''}`}>
        <div className='status-replies__item__main'>
          <Link to={`/@${account.acct}`} className='status-replies__item__avatar'>
            <img src={account.avatar} alt='' width={avatarSize} height={avatarSize} />
          </Link>
          <div className='status-replies__item__content'>
            <div className='status-replies__item__header'>
              <Link to={`/@${account.acct}`} className='status-replies__item__name'>
                {account.display_name || account.username}
              </Link>
              <span className='status-replies__item__acct'>@{account.acct}</span>
              <span className='status-replies__item__dot'>&middot;</span>
              <Link to={`/@${rootAcct}/${rootId}?comment=${reply.id}`} className='status-replies__item__time'>
                <RelativeTimestamp timestamp={reply.created_at} />
              </Link>
              {reply.edited_at && !removed && (
                <span className='status-replies__item__edited'>
                  &middot; {intl.formatMessage(messages.edited)}
                </span>
              )}
            </div>
            {removed ? (
              <div className='status-replies__item__text status-replies__item__text--removed'>
                {intl.formatMessage(messages.removed)}
              </div>
            ) : editing ? (
              <div className='status-replies__item__edit'>
                <div className='status-replies__item__inline-reply__input-wrapper'>
                  <CaptionTextarea
                    rows={1}
                    value={editText}
                    onChange={this.handleEditChange}
                    onKeyDown={this.handleEditKeyDown}
                    disabled={saving}
                    autoFocus
                  />
                </div>
                <div className='status-replies__item__actions'>
                  <button onClick={this.handleEditSave} disabled={saving || editText.trim().length === 0}>
                    {intl.formatMessage(messages.save)}
                  </button>
                  <button onClick={this.handleEditCancel} disabled={saving}>
                    {intl.formatMessage(messages.cancel)}
                  </button>
                </div>
              </div>
            ) : (
              <div
                className='status-replies__item__text'
                dangerouslySetInnerHTML={{ __html: reply.content }}
              />
            )}
            <div className='status-replies__item__actions'>
              {currentAccount && !removed && (
                <button onClick={this.handleToggleReply}>
                  {intl.formatMessage(messages.reply)}
                </button>
              )}
              {currentAccount && !removed && (
                <button
                  onClick={this.handleToggleFroth}
                  className={`status-replies__item__actions__froth${frothed ? ' status-replies__item__actions__froth--active' : ''}`}
                  title={intl.formatMessage(frothed ? messages.removeFavourite : messages.favourite)}
                  aria-label={intl.formatMessage(frothed ? messages.removeFavourite : messages.favourite)}
                  aria-pressed={frothed}
                >
                  <Icon id='star' icon={frothed ? HeartIcon : HeartBorderIcon} />
                  {frothCount > 0 && <span>{frothCount}</span>}
                </button>
              )}
              {childCount > 0 && (
                <button onClick={this.handleToggleChildren} className='status-replies__item__actions__child-count'>
                  {childrenExpanded ? (
                    <FormattedMessage id='status.hide_replies' defaultMessage='Hide replies' />
                  ) : (
                    <FormattedMessage
                      id='status.child_replies_count'
                      defaultMessage='{count, plural, one {# reply} other {# replies}}'
                      values={{ count: totalDescendants }}
                    />
                  )}
                </button>
              )}
              {mine && !editing && !removed && (
                <CommentMenu
                  hasReplies={childCount > 0}
                  onEdit={this.handleEdit}
                  onDelete={this.handleDelete}
                />
              )}
            </div>
            {showReplyInput && (
              <div className='status-replies__item__inline-reply'>
                <div className='status-replies__item__inline-reply__input-wrapper'>
                  <CaptionTextarea
                    rows={1}
                    placeholder={intl.formatMessage(messages.replyPlaceholder)}
                    value={replyText}
                    onChange={this.handleReplyChange}
                    onKeyDown={this.handleReplyKeyDown}
                    disabled={submitting}
                    autoFocus
                  />
                  {replyText.length > 0 && (
                    <IconButton
                      icon='send'
                      iconComponent={ArrowIcon}
                      title={intl.formatMessage(messages.send)}
                      onClick={this.handleSubmit}
                      disabled={submitting || replyText.trim().length === 0}
                    />
                  )}
                </div>
              </div>
            )}
          </div>
        </div>
        {childCount > 0 && childrenExpanded && (
          <div className='status-replies__item__nested'>
            {reply.children.map(child => (
              <ReplyItem
                key={child.id}
                reply={child}
                depth={depth + 1}
                rootId={rootId}
                rootAcct={rootAcct}
                highlightId={highlightId}
                currentAccount={currentAccount}
                onReplySubmit={onReplySubmit}
                onFrothToggle={onFrothToggle}
                onLoadSource={onLoadSource}
                onEditSave={onEditSave}
                onDelete={onDelete}
                intl={intl}
              />
            ))}
          </div>
        )}
      </div>
    );
  }
}

class StatusReplies extends PureComponent {
  static propTypes = {
    statusId: PropTypes.string.isRequired,
    statusAcct: PropTypes.string.isRequired,
    statusVisibility: PropTypes.string,
    repliesCount: PropTypes.number,
    all: PropTypes.bool,
    highlightId: PropTypes.string,
    currentAccount: ImmutablePropTypes.map,
    dispatch: PropTypes.func.isRequired,
    intl: PropTypes.object.isRequired,
  };

  static defaultProps = {
    repliesCount: 0,
    all: false,
    statusVisibility: 'public',
  };

  state = {
    expanded: true,
    loading: false,
    replies: [],
    replyText: '',
    submitting: false,
  };

  componentDidMount() {
    if (this.props.repliesCount > 0) {
      this.fetchReplies();
    }
  }

  componentDidUpdate(prevProps) {
    if (prevProps.repliesCount !== this.props.repliesCount && this.props.repliesCount > 0) {
      this.fetchReplies(true);
    }
  }

  fetchReplies = (force = false) => {
    const { statusId, repliesCount, dispatch } = this.props;

    const cached = contextCache.get(statusId);
    if (!force && cached && cached.count === repliesCount && Date.now() - cached.at < CONTEXT_TTL_MS) {
      this.setState({ loading: false, replies: buildReplyTree(cached.descendants, statusId, this.props.all) });
      return;
    }

    this.setState({ loading: true });

    api().get(`/api/v1/statuses/${statusId}/context`).then(response => {
      const descendants = response.data.descendants || [];
      cacheThread(statusId, repliesCount, descendants);

      // Import statuses to Redux store
      dispatch(importFetchedStatuses(descendants));

      // Build recursive reply tree
      const tree = buildReplyTree(descendants, statusId, this.props.all);

      this.setState({
        loading: false,
        replies: tree,
      });
    }).catch(() => {
      this.setState({ loading: false });
    });
  };

  handleReplyChange = (replyText) => {
    this.setState({ replyText });
  };

  handleReplyKeyDown = (e) => {
    if (e.key === 'Enter' && !e.shiftKey) {
      e.preventDefault();
      this.handleReplySubmit();
    }
  };

  handleReplySubmit = () => {
    const { statusId, statusAcct, statusVisibility, dispatch } = this.props;
    const { replyText } = this.state;

    if (replyText.trim().length === 0 || this.state.submitting) {
      return;
    }

    this.setState({ submitting: true });

    // As for a reply to a comment above: no automatic "@name".
    let text = replyText;
    if (statusVisibility === 'direct' && !text.includes(`@${statusAcct}`)) {
      text = `@${statusAcct} ${text}`;
    }

    api().post('/api/v1/statuses', {
      status: text,
      in_reply_to_id: statusId,
      visibility: statusVisibility,
    }).then(response => {
      this.setState({ replyText: '', submitting: false });
      dispatch(importFetchedStatuses([response.data]));
      this.fetchReplies(true);
    }).catch(error => {
      this.setState({ submitting: false });
      dispatch(showAlertForError(error));
    });
  };

  // Handler for inline reply on any comment in the tree
  handleInlineReplySubmit = (inReplyToId, text, visibility) => {
    const { dispatch } = this.props;

    return api().post('/api/v1/statuses', {
      status: text,
      in_reply_to_id: inReplyToId,
      visibility: visibility || this.props.statusVisibility,
    }).then(response => {
      dispatch(importFetchedStatuses([response.data]));
      this.fetchReplies(true);
    }).catch(error => {
      dispatch(showAlertForError(error));
      throw error;
    });
  };

  // Froth (favourite) a reply in the tree. Resolves with the updated status
  // so the reply can settle its count; keeps the Redux copy in step too.
  handleFrothToggle = (id, frothed) => {
    const { dispatch } = this.props;

    return api().post(`/api/v1/statuses/${id}/${frothed ? 'favourite' : 'unfavourite'}`).then(response => {
      dispatch(importFetchedStatuses([response.data]));
      return response.data;
    }).catch(error => {
      dispatch(showAlertForError(error));
      throw error;
    });
  };

  // Your own comment: its text as written, to edit in place.
  handleLoadSource = (id) => {
    const { dispatch } = this.props;

    return api().get(`/api/v1/statuses/${id}/source`).then(response => response.data.text).catch(error => {
      dispatch(showAlertForError(error));
      throw error;
    });
  };

  handleEditSave = (id, text) => {
    const { dispatch } = this.props;

    return api().put(`/api/v1/statuses/${id}`, { status: text }).then(response => {
      dispatch(importFetchedStatuses([response.data]));
      this.fetchReplies(true);
    }).catch(error => {
      dispatch(showAlertForError(error));
      throw error;
    });
  };

  // Asked first, in the menu. One with replies stays as removed, so they
  // keep their place; the server decides (Statuses::CommentsController).
  handleDelete = (id) => {
    const { dispatch } = this.props;

    return api().delete(`/api/v1/statuses/${id}/comment`).then(response => {
      if (response.data.comment_removed) dispatch(importFetchedStatuses([response.data]));
      else dispatch(deleteFromTimelines(id));
      this.fetchReplies(true);
    }).catch(error => {
      dispatch(showAlertForError(error));
    });
  };

  render() {
    const { repliesCount, currentAccount, intl, statusId, statusAcct, all, highlightId } = this.props;
    const { loading, replies, replyText, submitting } = this.state;

    // Don't show anything if no replies and not signed in
    if (repliesCount === 0 && !currentAccount) {
      return null;
    }

    return (
      <div className='status-replies'>
        <div className='status-replies__content'>
          {loading ? (
            <div className='status-replies__loading'>
              <FormattedMessage id='status.loading_replies' defaultMessage='Loading replies...' />
            </div>
          ) : (
            <>
              {replies.length > 0 && (
                <div className='status-replies__list'>
                  {replies.map(reply => (
                    <ReplyItem
                      key={reply.id}
                      reply={reply}
                      depth={0}
                      rootId={statusId}
                      rootAcct={statusAcct}
                      highlightId={highlightId}
                      currentAccount={currentAccount}
                      onReplySubmit={this.handleInlineReplySubmit}
                      onFrothToggle={this.handleFrothToggle}
                      onLoadSource={this.handleLoadSource}
                      onEditSave={this.handleEditSave}
                      onDelete={this.handleDelete}
                      intl={intl}
                    />
                  ))}
                </div>
              )}
              {!all && repliesCount > replies.length && replies.length > 0 && (
                <Link
                  to={`/statuses/${statusId}`}
                  className='status-replies__view-all'
                >
                  <FormattedMessage
                    id='status.view_all_replies'
                    defaultMessage='View all {count} replies'
                    values={{ count: repliesCount }}
                  />
                </Link>
              )}
            </>
          )}
        </div>

        {currentAccount && (
          <div className='status-replies__quick-reply'>
            <div className='status-replies__quick-reply__avatar'>
              <img src={currentAccount.get('avatar')} alt='' width={28} height={28} />
            </div>
            <div className='status-replies__quick-reply__input-wrapper'>
              <CaptionTextarea
                rows={1}
                placeholder={intl.formatMessage(messages.replyPlaceholder)}
                value={replyText}
                onChange={this.handleReplyChange}
                onKeyDown={this.handleReplyKeyDown}
                disabled={submitting}
              />
              {replyText.length > 0 && (
                <IconButton
                  icon='send'
                  iconComponent={ArrowIcon}
                  title={intl.formatMessage(messages.send)}
                  onClick={this.handleReplySubmit}
                  disabled={submitting || replyText.trim().length === 0}
                />
              )}
            </div>
          </div>
        )}
      </div>
    );
  }
}

export default connect(mapStateToProps)(injectIntl(StatusReplies));
