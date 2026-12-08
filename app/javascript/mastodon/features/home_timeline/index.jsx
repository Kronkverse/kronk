import PropTypes from 'prop-types';
import { PureComponent } from 'react';

import { defineMessages, injectIntl, FormattedMessage } from 'react-intl';

import classNames from 'classnames';
import { Helmet } from 'react-helmet';
import { Link } from 'react-router-dom';

import { connect } from 'react-redux';

import CampaignIcon from '@/material-icons/400-24px/campaign.svg?react';
import HomeIcon from '@/material-icons/400-24px/home-fill.svg?react';
import SettingsIcon from '@/material-icons/400-24px/settings.svg?react';
import { fetchAnnouncements, toggleShowAnnouncements } from 'mastodon/actions/announcements';
import { apiRequestGet } from 'mastodon/api';
import { IconWithBadge } from 'mastodon/components/icon_with_badge';
import { SymbolLogo } from 'mastodon/components/logo';
import { NotSignedInIndicator } from 'mastodon/components/not_signed_in_indicator';
import { ScopeTitle } from 'mastodon/components/scope_title';
import { FeedDrum } from 'mastodon/components/feed_drum';
import { VeilScene } from 'mastodon/features/inflow/veil_scene';
import { MomentsStrip } from 'mastodon/features/moments/home_strip';
import { withBreakpoint } from 'mastodon/features/ui/hooks/useBreakpoint';
import { identityContextPropShape, withIdentity } from 'mastodon/identity_context';
import { criticalUpdatesPending } from 'mastodon/initial_state';

import { addColumn, removeColumn, moveColumn } from '../../actions/columns';
import { expandHomeTimeline, expandCommunityTimeline } from '../../actions/timelines';
import Column from '../../components/column';
import ColumnHeader from '../../components/column_header';
import StatusListContainer from '../ui/containers/status_list_container';

import { Announcements } from './components/announcements';
import { ColumnSettings } from './components/column_settings';
import { CriticalUpdateBanner } from './components/critical_update_banner';
import { LiveBanner } from './components/live_banner';

const messages = defineMessages({
  title: { id: 'column.home', defaultMessage: 'Home' },
  show_announcements: { id: 'home.show_announcements', defaultMessage: 'Show announcements' },
  hide_announcements: { id: 'home.hide_announcements', defaultMessage: 'Hide announcements' },
  feedSettings: { id: 'home.feed_settings', defaultMessage: 'Feed settings' },
  scopeAria: { id: 'home.scope.aria', defaultMessage: 'Choose what you see' },
  scopeKronk: { id: 'home.scope.kronk', defaultMessage: 'Kronkverse' },
  scopeKronkDesc: { id: 'home.scope.kronk_desc', defaultMessage: 'Everything the whole place is saying.' },
  scopeOrbit: { id: 'home.scope.orbit', defaultMessage: 'Orbit' },
  scopeOrbitDesc: { id: 'home.scope.orbit_desc', defaultMessage: 'Your mates, and theirs.' },
  scopeMates: { id: 'home.scope.mates', defaultMessage: 'Mates' },
  scopeMatesDesc: { id: 'home.scope.mates_desc', defaultMessage: 'Only the people you’ve bonded with.' },
  scopeMe: { id: 'home.scope.me', defaultMessage: 'Me' },
  scopeMeDesc: { id: 'home.scope.me_desc', defaultMessage: 'Just your own posts.' },
});

const mapStateToProps = state => ({
  hasUnread: state.getIn(['timelines', 'home', 'unread']) > 0,
  isPartial: state.getIn(['timelines', 'home', 'isPartial']),
  hasAnnouncements: !state.getIn(['announcements', 'items']).isEmpty(),
  unreadAnnouncements: state.getIn(['announcements', 'items']).count(item => !item.get('read')),
  showAnnouncements: state.getIn(['announcements', 'show']),
  // Tuned out of InFlow → the veil is not inserted into the feed (the
  // korner tune-in gate). The /hub/inflow page itself stays reachable.
  inflowTunedOut: state.korners?.inflow?.tuned_in === false,
});

class HomeTimeline extends PureComponent {
  static propTypes = {
    identity: identityContextPropShape,
    dispatch: PropTypes.func.isRequired,
    intl: PropTypes.object.isRequired,
    hasUnread: PropTypes.bool,
    isPartial: PropTypes.bool,
    columnId: PropTypes.string,
    multiColumn: PropTypes.bool,
    hasAnnouncements: PropTypes.bool,
    unreadAnnouncements: PropTypes.number,
    showAnnouncements: PropTypes.bool,
    inflowTunedOut: PropTypes.bool,
    matchesBreakpoint: PropTypes.bool,
  };

  // The Home column shows one status feed at a time. It opens on the width
  // the member chose in feed settings (kronk.feed_opens_on), Orbit
  // unless they picked another (Tal, 2026-11-26); turning the title moves
  // between widths for this visit and isn't saved. Me / Mates / Orbit all ride the
  // mastodon home timeline — Me and Mates fetch it with a `?scope=` param into
  // their own cache, and the server narrows them behind
  // Kronk::FeatureFlags.feed_scope_enforced (until the flag is on, every tier
  // shows the same feed). Kommunity drives the local timeline.
  //
  // No width until the saved one has been read: Home used to draw Orbit
  // first and then turn to the saved width, so landing on Home turned the
  // feed by itself (Tal, 2026-12-08: "that initial rotation isnt
  // necessary"). The title and feed wait for it instead.
  state = {
    reach: null,
  };

  // Fetch a scope's timeline when it's shown. Orbit is pre-seeded and
  // streams live; Me, Mates and Kronkverse don't stream, so showing one
  // again fetches what's new since it was last read (expandTimeline asks
  // for posts after the newest one it holds). Before, they loaded once per
  // visit to Home, and a post made after that never appeared in them.
  ensureScopeLoaded = (scope) => {
    if (scope === 'kommunity') {
      this.props.dispatch(expandCommunityTimeline({}));
    } else if (scope === 'mates' || scope === 'me') {
      this.props.dispatch(expandHomeTimeline({ scope }));
    }
  };

  // Goes through apiRequestGet so the request carries the user's access
  // token. It used to be a bare `fetch` with only the session cookie,
  // which the API (doorkeeper) never accepts — every call 401'd and the
  // saved choice was silently never read.
  loadOpensOn = async () => {
    let scope = 'orbit';
    try {
      const data = await apiRequestGet('v1/kronk_settings');
      if (['me', 'mates', 'orbit', 'kommunity'].includes(data?.feed_opens_on)) {
        scope = data.feed_opens_on;
      }
    } catch {
      // Silent: open on Orbit.
    }
    this.ensureScopeLoaded(scope);
    this.setState({ reach: scope });
  };

  // Turning the scope title / drum: swap the feed for this visit. Where Home
  // opens is feed settings' choice, so a turn isn't saved.
  handleScopeChange = (key) => {
    if (key === this.state.reach) return;

    // Reset scroll so the feed's drum transition starts from the top of the
    // new scope (fires for both the selector and swipe paths).
    this.column?.scrollTop?.();

    this.ensureScopeLoaded(key);
    this.setState({ reach: key });
  };

  handlePin = () => {
    const { columnId, dispatch } = this.props;

    if (columnId) {
      dispatch(removeColumn(columnId));
    } else {
      dispatch(addColumn('HOME', {}));
    }
  };

  handleMove = (dir) => {
    const { columnId, dispatch } = this.props;
    dispatch(moveColumn(columnId, dir));
  };

  handleHeaderClick = () => {
    this.column.scrollTop();
  };

  setRef = c => {
    this.column = c;
  };

  handleLoadMoreHome = maxId => {
    this.props.dispatch(expandHomeTimeline({ maxId }));
  };

  handleLoadMoreKommunity = maxId => {
    this.props.dispatch(expandCommunityTimeline({ maxId }));
  };

  // Load-more for the scoped home feeds (Me / Mates) — carries the current
  // scope so pagination stays within the same narrowed timeline.
  handleLoadMoreScoped = maxId => {
    this.props.dispatch(expandHomeTimeline({ maxId, scope: this.state.reach }));
  };

  componentDidMount () {
    setTimeout(() => this.props.dispatch(fetchAnnouncements()), 700);
    this._checkIfReloadNeeded(false, this.props.isPartial);
    void this.loadOpensOn();
  }

  componentDidUpdate (prevProps) {
    this._checkIfReloadNeeded(prevProps.isPartial, this.props.isPartial);
  }

  componentWillUnmount () {
    this._stopPolling();
  }

  _checkIfReloadNeeded (wasPartial, isPartial) {
    const { dispatch } = this.props;

    if (wasPartial === isPartial) {
      return;
    } else if (!wasPartial && isPartial) {
      this.polling = setInterval(() => {
        dispatch(expandHomeTimeline());
      }, 3000);
    } else if (wasPartial && !isPartial) {
      this._stopPolling();
    }
  }

  _stopPolling () {
    if (this.polling) {
      clearInterval(this.polling);
      this.polling = null;
    }
  }

  handleToggleAnnouncementsClick = (e) => {
    e.stopPropagation();
    this.props.dispatch(toggleShowAnnouncements());
  };

  render () {
    const { intl, hasUnread, columnId, multiColumn, hasAnnouncements, unreadAnnouncements, showAnnouncements, matchesBreakpoint } = this.props;
    const { reach } = this.state;
    const pinned = !!columnId;
    const { signedIn } = this.props.identity;
    const banners = [];

    let announcementsButton;

    if (hasAnnouncements) {
      announcementsButton = (
        <button
          type='button'
          className={classNames('column-header__button', { 'active': showAnnouncements })}
          title={intl.formatMessage(showAnnouncements ? messages.hide_announcements : messages.show_announcements)}
          aria-label={intl.formatMessage(showAnnouncements ? messages.hide_announcements : messages.show_announcements)}
          onClick={this.handleToggleAnnouncementsClick}
        >
          <IconWithBadge id='bullhorn' icon={CampaignIcon} count={unreadAnnouncements} />
        </button>
      );
    }

    const feedSettingsButton = signedIn ? (
      <Link
        to='/home/settings'
        className='column-header__button'
        title={intl.formatMessage(messages.feedSettings)}
        aria-label={intl.formatMessage(messages.feedSettings)}
      >
        <SettingsIcon />
      </Link>
    ) : null;

    const extraButtons = (
      <>
        {announcementsButton}
        {feedSettingsButton}
      </>
    );

    banners.push(<LiveBanner key='live-banner' />);
    if (criticalUpdatesPending) {
      banners.push(<CriticalUpdateBanner key='critical-update-banner' />);
    }

    // Every width shows the same banners and the InFlow veil.
    const homeInsertNode = this.props.inflowTunedOut ? undefined : <VeilScene key='inflow-veil' />;

    let feedConfig;
    if (reach === 'kommunity') {
      feedConfig = {
        timelineId: 'community',
        onLoadMore: this.handleLoadMoreKommunity,
        emptyMessage: <FormattedMessage id='empty_column.community' defaultMessage='The local timeline is empty. Write something publicly to get the ball rolling!' />,
        prepend: banners,
        insertNode: homeInsertNode,
      };
    } else if (reach === 'mates' || reach === 'me') {
      // Me / Mates ride the home timeline narrowed by ?scope=, in their own
      // cache (home:me / home:mates) so switching keeps distinct feeds.
      feedConfig = {
        timelineId: `home:${reach}`,
        onLoadMore: this.handleLoadMoreScoped,
        emptyMessage: reach === 'me'
          ? <FormattedMessage id='empty_column.home_me' defaultMessage='You haven’t posted anything yet.' />
          : <FormattedMessage id='empty_column.home_mates' defaultMessage='None of your mates have posted lately.' />,
        prepend: banners,
        insertNode: homeInsertNode,
      };
    } else {
      feedConfig = {
        timelineId: 'home',
        onLoadMore: this.handleLoadMoreHome,
        emptyMessage: <FormattedMessage id='empty_column.home' defaultMessage='Nothing here yet. Make some Mates, or tune in to a korner.' />,
        prepend: banners,
        insertNode: homeInsertNode,
      };
    }

    // Feed-view faces for the scope title / drum (widest → narrowest). No Krews
    // face: feed_scope has no krews value yet (backend follow-up).
    const feedFaces = [
      { key: 'kommunity', label: intl.formatMessage(messages.scopeKronk), desc: intl.formatMessage(messages.scopeKronkDesc), mark: 'kronk' },
      { key: 'orbit', label: intl.formatMessage(messages.scopeOrbit), desc: intl.formatMessage(messages.scopeOrbitDesc), mark: 'orbit' },
      { key: 'mates', label: intl.formatMessage(messages.scopeMates), desc: intl.formatMessage(messages.scopeMatesDesc), mark: 'mates' },
      { key: 'me', label: intl.formatMessage(messages.scopeMe), desc: intl.formatMessage(messages.scopeMeDesc), mark: 'self' },
    ];

    return (
      <Column bindToDocument={!multiColumn} ref={this.setRef} label={intl.formatMessage(messages.title)}>
        <ColumnHeader
          icon='home'
          iconComponent={matchesBreakpoint ? SymbolLogo : HomeIcon}
          active={hasUnread}
          title={intl.formatMessage(messages.title)}
          onPin={this.handlePin}
          onMove={this.handleMove}
          onClick={this.handleHeaderClick}
          pinned={pinned}
          multiColumn={multiColumn}
          extraButton={extraButtons}
          appendContent={hasAnnouncements && showAnnouncements && <Announcements />}
        >
          <ColumnSettings />
        </ColumnHeader>

        {/* Scope title — the current feed scope's name + description, styled as
            a space header. The feed itself turns on scope change (FeedDrum), so
            this is just the label; tap / arrows / a swipe step the scope.
            Signed-in only. */}
        {signedIn && reach && (
          <ScopeTitle
            ariaLabel={intl.formatMessage(messages.scopeAria)}
            faces={feedFaces}
            value={reach}
            onChange={this.handleScopeChange}
          />
        )}

        {/* Moments Home strip — sits directly under the column header,
            above the feed. Signed-in only. */}
        {signedIn && <MomentsStrip />}

        {signedIn ? reach && (
          <FeedDrum
            reach={reach}
            order={feedFaces.map((f) => f.key)}
            onScopeChange={this.handleScopeChange}
          >
            <StatusListContainer
              prepend={feedConfig.prepend}
              alwaysPrepend={feedConfig.prepend.length > 0}
              insertAfter={feedConfig.insertNode ? 4 : undefined}
              insertNode={feedConfig.insertNode}
              trackScroll={!pinned}
              scrollKey={`home_timeline-${feedConfig.timelineId}-${columnId}`}
              onLoadMore={feedConfig.onLoadMore}
              timelineId={feedConfig.timelineId}
              emptyMessage={feedConfig.emptyMessage}
              bindToDocument={!multiColumn}
              withCounters
            />
          </FeedDrum>
        ) : <NotSignedInIndicator />}

        <Helmet>
          <title>{intl.formatMessage(messages.title)}</title>
          <meta name='robots' content='noindex' />
        </Helmet>
      </Column>
    );
  }

}

export default connect(mapStateToProps)(withBreakpoint(withIdentity(injectIntl(HomeTimeline))));
