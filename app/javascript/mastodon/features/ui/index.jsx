import PropTypes from 'prop-types';
import { PureComponent } from 'react';

import { defineMessages, injectIntl } from 'react-intl';

import classNames from 'classnames';
import { Redirect, Route, withRouter } from 'react-router-dom';

import { connect } from 'react-redux';

import { debounce } from 'lodash';

import { focusApp, unfocusApp, changeLayout } from 'mastodon/actions/app';
import { fetchKorners } from 'mastodon/actions/korners';
import { synchronouslySubmitMarkers, submitMarkers, fetchMarkers } from 'mastodon/actions/markers';
import { fetchNotifications } from 'mastodon/actions/notification_groups';
import { fetchProfileSections } from 'mastodon/actions/profile_sections';
import { INTRODUCTION_VERSION } from 'mastodon/actions/onboarding';
import { AlertsController } from 'mastodon/components/alerts_controller';
import { Hotkeys } from 'mastodon/components/hotkeys';
import { HoverCardController } from 'mastodon/components/hover_card_controller';
import { BoothPlaybackProvider } from 'mastodon/features/booth/booth_playback_context';
import { NudgeArrivalToast } from 'mastodon/components/nudge_arrival_toast';
import { BoothMiniPlayer } from 'mastodon/features/booth/components/booth_mini_player';
import { HuddlePip } from 'mastodon/features/huddle_pip';
import { PictureInPicture } from 'mastodon/features/picture_in_picture';
import { HubSwitcher } from './components/hub_switcher';
import { KornerSidebar } from './components/korner_sidebar';
import { KronkFrame } from 'mastodon/components/kronk_frame';
import { KronkKosmos } from 'mastodon/features/kosmos/kronk_kosmos';
import { KronkMenu } from './components/kronk_menu';
import { KronkWordmark } from './components/kronk_wordmark';
import { TopSearch } from './components/top_search';
import { WalkthroughRunner } from 'mastodon/components/walkthrough/runner';
import { PageActionProvider } from './components/page_action_context';
import { identityContextPropShape, withIdentity } from 'mastodon/identity_context';
import { layoutFromWindow } from 'mastodon/is_mobile';
import { WithRouterPropTypes } from 'mastodon/utils/react_router';

import { uploadCompose, resetCompose, changeComposeSpoilerness } from '../../actions/compose';
import { clearHeight } from '../../actions/height_cache';
import { fetchServer, fetchServerTranslationLanguages } from '../../actions/server';
import { expandHomeTimeline } from '../../actions/timelines';
import { initialState, me, owner, singleUserMode, trendsEnabled, landingPage, localLiveFeedAccess, disableHoverCards } from '../../initial_state';

import BundleColumnError from './components/bundle_column_error';
import { UploadArea } from './components/upload_area';
import { HashtagMenuController } from './components/hashtag_menu_controller';
import PwaInstallPrompt from '../../components/pwa_install_prompt';
import ColumnsAreaContainer from './containers/columns_area_container';
import LoadingBarContainer from './containers/loading_bar_container';
import ModalContainer from './containers/modal_container';
import {
  Compose,
  Status,
  GettingStarted,
  KeyboardShortcuts,
  Firehose,
  AccountTimeline,
  HomeTimeline,
  Reblogs,
  Favourites,
  HashtagTimeline,
  NotificationRequests,
  NotificationRequest,
  FollowRequests,
  MateRequests,
  MeHub,
  KronkOrgSpace,
  Awawb,
  FavouritedStatuses,
  BookmarkedStatuses,
  FollowedTags,
  LinkTimeline,
  Blocks,
  DomainBlocks,
  Mutes,
  PinnedStatuses,
  OnboardingProfile,
  Explore,
  Quotes,
  Live,
  LiveRoom,
  EventDetail,
  Kalendar,
  Hub,
  Booth,
  Wachuneed,
  WachuneedBrand,
  WachuneedListingDetail,
  WachuneedNew,
  WachuneedShop,
  WachuneedShopEdit,
  InflowVeil,
  FreeTheDream,
  MapV2,
  Nudges,
  NudgesConversationSettings,
  Kommons,
  KommonsProposal,
  KommonsSpace,
  KommonsNodeMeta,
  KommonsProposePicker,
  KronkSearch,
  Kollection,
  KollectionAppPage,
  KollectionSettings,
  Library,
  LibraryBookPage,
  Questions,
  BoothSetPage,
  BoothSamplePage,
  BoothSamplePackPage,
  ProfileSectionsSettings,
  ProfileSpace,
  ProfileSettingsPer,
  Mateship,
  Verified,
  NudgesLegacyArchive,
  Krews,
  KrewDetail,
  KrewSettings,
  SacredMoon,
  InflowSettings,
  Kommunity,
  KommonsSettings,
  KuestionsSettings,
  Moments,
  MomentViewer,
  Albutts,
  Art,
  Kronikles,
  Cinema,
  Karporn,
  Rose,
  KornerSettings,
  FeedSettings,
  StyleGuide,
  SettingsHub,
  SettingsYou,
  SettingsKorners,
  AppearanceSettings,
  Setup,
  PostingSettings,
  NotificationsSettings,
  PrivacySettings,
  AccountSettings,
  DataSettings,
} from './util/async-components';
import { ColumnsContextProvider } from './util/columns_context';
import { focusColumn, getFocusedItemIndex, focusItemSibling } from './util/focusUtils';
import { WrappedSwitch, WrappedRoute } from './util/react_router_helpers';

// Dummy import, to make sure that <Status /> ends up in the application bundle.
// Without this it ends up in ~8 very commonly used bundles.
import '../../components/status';

const messages = defineMessages({
  beforeUnload: { id: 'ui.beforeunload', defaultMessage: 'Your draft will be lost if you leave Kronk.' },
});

const mapStateToProps = state => ({
  layout: state.getIn(['meta', 'layout']),
  isComposing: state.getIn(['compose', 'is_composing']),
  hasComposingContents: state.getIn(['compose', 'text']).trim().length !== 0 || state.getIn(['compose', 'media_attachments']).size > 0 || state.getIn(['compose', 'poll']) !== null || state.getIn(['compose', 'quoted_status_id']) !== null,
  canUploadMore: !state.getIn(['compose', 'media_attachments']).some(x => ['audio', 'video'].includes(x.get('type'))) && state.getIn(['compose', 'media_attachments']).size < state.getIn(['server', 'server', 'configuration', 'statuses', 'max_media_attachments']),
  firstLaunch: state.getIn(['settings', 'introductionVersion'], 0) < INTRODUCTION_VERSION,
  newAccount: !state.getIn(['accounts', me, 'note']) && !state.getIn(['accounts', me, 'bot']) && state.getIn(['accounts', me, 'following_count'], 0) === 0 && state.getIn(['accounts', me, 'statuses_count'], 0) === 0,
  username: state.getIn(['accounts', me, 'username']),
});

class SwitchingColumnsArea extends PureComponent {
  static propTypes = {
    identity: identityContextPropShape,
    children: PropTypes.node,
    location: PropTypes.object,
    singleColumn: PropTypes.bool,
    forceOnboarding: PropTypes.bool,
  };

  UNSAFE_componentWillMount () {
    document.body.classList.toggle('layout-single-column', this.props.singleColumn);
    document.body.classList.toggle('layout-multiple-columns', !this.props.singleColumn);
  }

  componentDidUpdate (prevProps) {
    if (![this.props.location.pathname, '/'].includes(prevProps.location.pathname)) {
      this.node.handleChildrenContentChange();
    }

    if (prevProps.singleColumn !== this.props.singleColumn) {
      document.body.classList.toggle('layout-single-column', this.props.singleColumn);
      document.body.classList.toggle('layout-multiple-columns', !this.props.singleColumn);
    }

  }

  setRef = c => {
    if (c) {
      this.node = c;
    }
  };

  render () {
    const { children, singleColumn, forceOnboarding } = this.props;
    const { signedIn } = this.props.identity;
    const pathName = this.props.location.pathname;

    let redirect;

    if (signedIn) {
      if (forceOnboarding) {
        redirect = <Redirect from='/' to='/start' exact />;
      } else if (singleColumn) {
        redirect = <Redirect from='/' to='/home' exact />;
      } else {
        redirect = <Redirect from='/' to='/deck/getting-started' exact />;
      }
    } else if (singleUserMode && owner && initialState?.accounts[owner]) {
      redirect = <Redirect from='/' to={`/@${initialState.accounts[owner].username}`} exact />;
    } else if (trendsEnabled && landingPage === 'trends') {
      redirect = <Redirect from='/' to='/explore' exact />;
    } else if (localLiveFeedAccess === 'public' && landingPage === 'local_feed') {
      redirect = <Redirect from='/' to='/public/local' exact />;
    } else {
      // The old fallback was `/about`, but About / Privacy / Terms
      // moved to Rails-served /kronk/*; they no longer exist as SPA
      // routes. Land on Explore so a signed-out visitor with no
      // trends/local-feed configured still sees something.
      redirect = <Redirect from='/' to='/explore' exact />;
    }

    return (
      <ColumnsContextProvider multiColumn={!singleColumn}>
        <ColumnsAreaContainer ref={this.setRef} singleColumn={singleColumn}>
          <WrappedSwitch>
            {redirect}

            {singleColumn ? <Redirect from='/deck' to='/home' exact /> : null}
            {singleColumn && pathName.startsWith('/deck/') ? <Redirect from={pathName} to={{...this.props.location, pathname: pathName.slice(5)}} /> : null}
            {/* Redirect old bookmarks (without /deck) with home-like routes to the advanced interface */}
            {!singleColumn && pathName === '/home' ? <Redirect from='/home' to='/deck/getting-started' exact /> : null}
            {pathName === '/getting-started' ? <Redirect from='/getting-started' to={singleColumn ? '/home' : '/deck/getting-started'} exact /> : null}

            <WrappedRoute path='/getting-started' component={GettingStarted} content={children} />
            <WrappedRoute path='/keyboard-shortcuts' component={KeyboardShortcuts} content={children} />
            {/* /about, /privacy-policy, /terms-of-service redirect to
                /kronk/* (301, in config/routes.rb). /kronk/* is a real
                SPA route now — the Rails controller boots the shell
                and this component fetches from /api/v1/kronk_pages
                (2026-09-14, retiring the Haml chrome mirror). */}
            <WrappedRoute path={['/kronk', '/kronk/:page']} exact component={KronkOrgSpace} content={children} />

            {signedIn && <WrappedRoute path='/home/settings' exact component={FeedSettings} content={children} />}
            <WrappedRoute path={['/home', '/timelines/home']} exact component={HomeTimeline} content={children} />
            <Redirect from='/timelines/public' to='/public' exact />
            <Redirect from='/timelines/public/local' to='/public/local' exact />
            <WrappedRoute path='/public' exact component={Firehose} componentParams={{ feedType: 'public' }} content={children} />
            <WrappedRoute path='/public/local' exact component={Firehose} componentParams={{ feedType: 'community' }} content={children} />
            <WrappedRoute path='/public/remote' exact component={Firehose} componentParams={{ feedType: 'public:remote' }} content={children} />
            {/* DMs live in the Nudges messenger — the classic direct-timeline is retired. */}
            <Redirect from='/conversations' to='/nudges' />
            <Redirect from='/timelines/direct' to='/nudges' />
            <WrappedRoute path='/tags/:id' component={HashtagTimeline} content={children} />
            <WrappedRoute path='/links/:url' component={LinkTimeline} content={children} />
            {/* Nudges activity feed retired 2026-07-21 in favour of the Signal-shaped
                messenger surface. Legacy /notifications and /nudges/activity
                URLs redirect to /nudges. See docs/spaces/nudges.md (Nudges spec). */}
            <Redirect from='/notifications' to='/nudges' exact />
            <Redirect from='/nudges/activity' to='/nudges' exact />
            <WrappedRoute path='/notifications/requests' component={NotificationRequests} content={children} exact />
            <WrappedRoute path='/notifications/requests/:id' component={NotificationRequest} content={children} exact />
            <WrappedRoute path='/favourites' component={FavouritedStatuses} content={children} />

            <WrappedRoute path='/bookmarks' component={BookmarkedStatuses} content={children} />
            <WrappedRoute path='/pinned' component={PinnedStatuses} content={children} />

            <WrappedRoute path={['/start', '/start/profile']} exact component={OnboardingProfile} content={children} />
            {/* `/start/follows` retired 2026-09-05 — Kronk has no
                follows, and invited users become mates with their
                inviter automatically (AutoGrooveInviterWorker).
                Onboarding now ends at /start/profile → /home. */}
            {/* Legacy Mastodon `/directory` — retired 2026-08-05 in
                favour of Kommunity (its first page has the Discover
                row and the A to Z list since 2026-11-17;
                docs/decisions.md). Any inbound link — federation
                mail, third-party embed, cached bookmark — lands there
                instead of a dead SPA route. The `/api/v1/directory` endpoint stays intact
                for federation-facing external consumers. */}
            <Redirect from='/directory' to='/hub/kommunity' />
            <WrappedRoute path='/explore' component={Explore} content={children} />
            {/* /me — signed-in radial hub of self actions (Profile
                / Timeline / Mates / Switch / Invite / Sign out).
                See features/me_hub. */}
            {signedIn && <WrappedRoute path='/me' exact component={MeHub} content={children} />}
            {/* /awawb — a still page. Reached from the middle pillar
                of the top Membrane. See features/awawb. */}
            <WrappedRoute path='/awawb' exact component={Awawb} content={children} />
            {/* Per-korner settings MUST come before any specific
                /hub/<slug> route — otherwise non-exact korner routes
                (e.g. /hub/krew) swallow /hub/<slug>/settings and the
                korner's default view renders instead of the settings
                page. Standard L12 (docs/korners/korner_standard.md)
                requires every korner reach its settings via this
                route; placing it first here is what makes that
                promise real. Regressed silently before this pass
                because it originally sat after /hub/krew
                / /hub/huddle. */}
            {/* Bespoke settings pages MUST sit before the generic
                `/hub/:slug/settings` mount below so they win the
                match for their slug. Standard §L8 (revised alpha.254)
                permits bespoke pages when the korner has live state
                to render alongside its options. */}
            {signedIn && <WrappedRoute path='/hub/inflow/settings' exact component={InflowSettings} content={children} />}
            {/* Klot folded into Inflow as Your sacred moon (decisions.md,
                2026-12-09). The server 301s these too; these catch in-app links. */}
            <Redirect from='/hub/klot/settings' to='/hub/inflow/settings' exact />
            <Redirect from='/hub/klot/circle' to='/hub/inflow/moon/circle' exact />
            <Redirect from='/hub/klot' to='/hub/inflow/moon' />
            {signedIn && <WrappedRoute path='/hub/kommons/settings' exact component={KommonsSettings} content={children} />}
            {signedIn && <WrappedRoute path='/hub/kuestions/settings' exact component={KuestionsSettings} content={children} />}
            {signedIn && <WrappedRoute path='/hub/kollection/settings' exact component={KollectionSettings} content={children} />}
            {/* Projekts have no settings of their own: they live in Krews. */}
            <Redirect from='/hub/freethedream/settings' to='/hub/krew' exact />
            {signedIn && <WrappedRoute path='/hub/:slug/settings' exact component={KornerSettings} content={children} />}
            {/* Huddle is a korner surface at /hub/huddle; the legacy
                /huddle path forwards to it. `/hub/huddle` renders the
                Main Huddle lobby + the open Rooms discovery list
                (Phase 9.6). `/hub/huddle/kuddle/:id` goes straight into
                that Room's Jitsi call (Rooms are Kuddles to the people
                using them; the old `/hub/huddle/room/:id` forwards). `/hub/huddle/composer` opens the New
                Room composer over the lobby (`?krew=<id>` picks a Krew to
                Konnect it to); the old `/hub/huddle/new` forwards there,
                query and all. Krew Huddles come with Phase 9.1/9.2. */}
            <Redirect from='/huddle' to='/hub/huddle' exact />
            <Redirect from='/hub/huddle/room/:id' to='/hub/huddle/kuddle/:id' exact />
            {signedIn && <WrappedRoute path='/hub/huddle/kuddle/:id' exact component={LiveRoom} content={children} />}
            <Redirect from='/hub/huddle/new' to={{ ...this.props.location, pathname: '/hub/huddle/composer' }} exact />
            {signedIn && <WrappedRoute path='/hub/huddle/composer' exact component={Live} componentParams={{ autoOpenComposer: true }} content={children} />}
            {signedIn && <WrappedRoute path='/hub/huddle' exact component={Live} content={children} />}
            <WrappedRoute path={["/booth/sets/:id", "/hub/booth/sets/:id"]} component={BoothSetPage} content={children} />
            {/* A sample's page and a sample pack's (docs/spaces/booth.md, Samples). */}
            <WrappedRoute path='/hub/booth/samples/:id(\d+)' exact component={BoothSamplePage} content={children} />
            <WrappedRoute path='/hub/booth/packs/:id(\d+)' exact component={BoothSamplePackPage} content={children} />
            {/* Native Booth. The non-exact /hub/booth match also catches the
                lens sub-paths (/hub/booth/musik, /artists, …); the component
                reads the lens from the URL. Set detail is matched above. */}
            <WrappedRoute path={["/booth", "/hub/booth", "/hub/booth/live/:id"]} component={Booth} content={children} />
            {signedIn && <WrappedRoute path='/settings' exact stage component={SettingsHub} content={children} />}
            {signedIn && <WrappedRoute path='/settings/you' exact stage component={SettingsYou} content={children} />}
            {signedIn && <WrappedRoute path='/hub/settings' exact component={SettingsKorners} content={children} />}
            {signedIn && <WrappedRoute path='/settings/appearance' exact stage component={AppearanceSettings} content={children} />}
            {signedIn && <WrappedRoute path='/setup' exact stage component={Setup} content={children} />}
            {signedIn && <WrappedRoute path='/settings/posting' exact stage component={PostingSettings} content={children} />}
            {signedIn && <WrappedRoute path='/settings/notifications' exact stage component={NotificationsSettings} content={children} />}
            {signedIn && <WrappedRoute path='/settings/privacy' exact stage component={PrivacySettings} content={children} />}
            {signedIn && <WrappedRoute path='/settings/account' exact stage component={AccountSettings} content={children} />}
            {signedIn && <WrappedRoute path='/settings/data' exact stage component={DataSettings} content={children} />}
            {signedIn && <WrappedRoute path="/settings/profile_sections" component={ProfileSectionsSettings} content={children} />}
            {/* `/@:acct` is the shelved profile's one canonical URL. `/profile`
                and `/shelves` were aliases for the same component, which meant
                three spellings of one page and a nav pillar that lit on only
                one of them. They redirect now (2026-09-04, plan Stage 3). */}
            <Redirect from='/@:acct/profile' to='/@:acct' exact />
            <Redirect from='/@:acct/shelves' to='/@:acct' exact />
            {/* Kalendar (Rebuild proposal #116969253949249128) — the Spiral,
                Events and Me are faces of one rotator korner (Tal
                2026-08-13). Bare `/hub/kalendar` renders the Spiral;
                `/hub/kalendar/events` and `/hub/kalendar/me` render the
                other two. All are the `Kalendar` component, which resolves
                the current URL segment to a face internally.

                `/hub/kalendar/:idOrSlug` opens EventDetail — accepts
                either a numeric id (legacy `/hub/kalendar/12345`
                URLs from bookmarks / older invitation nudges) or a
                slug (`/hub/kalendar/cold-plunge`, generated from the
                event title 2026-08-14). The controller's `set_event`
                disambiguates by regex. Reserved static segments
                (`composer`, `new`, `list`) match their own routes
                below because those `exact`-flagged routes come
                first in the list; react-router's first-match wins. */}
            {signedIn && <WrappedRoute path='/hub/kalendar/composer' exact component={Kalendar} componentParams={{ autoOpenComposer: true }} content={children} />}
            {signedIn && <WrappedRoute path='/hub/kalendar/new' exact component={Kalendar} componentParams={{ autoOpenComposer: true }} content={children} />}
            {/* Face segments — each matched as its own `exact` route
                (rather than as part of the pattern array on the bare
                Kalendar match below) so the detail `/:idOrSlug` route
                on the next line doesn't swallow them first. Kept in
                sync with Event::RESERVED_SLUGS so a title slugified to
                one of these gets a `-1` suffix and never shadows the
                page.

                `list` and `birthdays` are the names these faces had
                before 2026-09-08. They stay routed so an old link
                still lands on the face it was renamed to — the
                component maps them. Note `birthdays` never had a route
                of its own before this, so that face was only ever
                reachable by rotating to it: a direct URL fell through
                to the event-detail route. */}
            {signedIn && <WrappedRoute path={['/hub/kalendar/events', '/hub/kalendar/me', '/hub/kalendar/list', '/hub/kalendar/birthdays']} exact component={Kalendar} content={children} />}
            {signedIn && <WrappedRoute path={["/kalendar/:id", "/hub/kalendar/:id"]} exact component={EventDetail} content={children} />}
            {signedIn && <WrappedRoute path={["/kalendar", "/hub/kalendar"]} component={Kalendar} content={children} />}
            {/* Your sacred moon — the cycle tracker inside Inflow (was Klot).
                Before /hub/inflow, which is not exact. Signed-in only: it
                reads /api/v1/klot/self straight away. */}
            {signedIn && <WrappedRoute path='/hub/inflow/moon' component={SacredMoon} content={children} />}
            {signedIn && <WrappedRoute path="/hub/inflow" component={InflowVeil} content={children} />}
            {signedIn && <WrappedRoute path="/nudges/legacy" component={NudgesLegacyArchive} content={children} />}
            {/* Krews (docs/spaces/krew.md). Route order matters: /hub/krew/composer,
                /hub/krew/new (legacy alias), and /hub/krew/discover (the
                Discover SpaceNav view) must resolve before /hub/krew/:id or
                they get treated as a krew id lookup. Detail accepts either
                the numeric id or the slug (controller#set_krew disambiguates).
                The composer is a `<ComposeShell>` overlay mounted by the
                Krews directory — matches the Albutts + Moments pattern
                (docs/decisions.md 2026-08-12). /hub/krew/new is
                preserved as a legacy alias for pre-shell bookmarks. */}
            {signedIn && <WrappedRoute path='/hub/krew/composer' exact component={Krews} componentParams={{ autoOpenComposer: true }} content={children} />}
            {signedIn && <WrappedRoute path='/hub/krew/new' exact component={Krews} componentParams={{ autoOpenComposer: true }} content={children} />}
            {signedIn && <WrappedRoute path={['/hub/krew/discover', '/hub/krew']} exact component={Krews} content={children} />}
            {/* Projekts live inside Krews (docs/spaces/freethedream.md):
                their composer, then their pages, before /hub/krew/:id. */}
            {signedIn && <WrappedRoute path='/hub/krew/composer/projekt' exact component={Krews} componentParams={{ autoOpenProjekt: true }} content={children} />}
            {signedIn && <WrappedRoute path={['/hub/krew/:krew/p/:id', '/hub/krew/:krew/i/:id']} component={FreeTheDream} content={children} />}
            {signedIn && <WrappedRoute path='/hub/krew/:id/settings' exact component={KrewSettings} content={children} />}
            {signedIn && <WrappedRoute path='/hub/krew/:id' component={KrewDetail} content={children} />}
            {/* Kommunity — whole-graph 3D orb view (docs/spaces/kommunity.md).
                Reads the same Mates data the Kosmos background layer uses;
                bundled synthesised edges until the Mates endpoint lands. */}
            <WrappedRoute path='/hub/kommunity' component={Kommunity} content={children} />
            <WrappedRoute path='/hub' exact component={Hub} content={children} />
            <WrappedRoute path='/styleguide' exact component={StyleGuide} content={children} />
            {/* The welcome page is gone (Tal 2026-10-21): the app opens on the feed. */}
            <Redirect from='/welcome' to='/home' exact />
            {/* Order matters: /composer must precede /:id (or the viewer
                reads "composer" as a Moment id and shows "This Moment is
                gone."), and /:id must precede the bare /hub/moments so the
                viewer takes precedence over the grid. */}
            <WrappedRoute path='/hub/moments/composer' exact component={Moments} content={children} />
            <WrappedRoute path='/hub/moments/:id' component={MomentViewer} content={children} />
            <WrappedRoute path='/hub/moments' exact component={Moments} content={children} />
            <WrappedRoute path='/hub/albutts' component={Albutts} content={children} />
            <WrappedRoute path='/hub/art' component={Art} content={children} />
            <WrappedRoute path='/hub/kronikles' component={Kronikles} content={children} />
            <WrappedRoute path='/hub/cinema' component={Cinema} content={children} />
            <WrappedRoute path='/hub/karporn' component={Karporn} content={children} />
            <WrappedRoute path='/hub/rose' component={Rose} content={children} />
            <Redirect from='/hub/kompass' to='/hub/map' />
            <WrappedRoute path='/hub/map' component={MapV2} content={children} />
            {/* /new must sit before the wildcard so the composer route
                wins over the KornerShell's fallback-to-default view. */}
            {signedIn && <WrappedRoute path='/hub/wachuneed/new' exact component={WachuneedNew} content={children} />}
            {/* The owner's edit form is the composer, prefilled. */}
            {signedIn && <WrappedRoute path='/hub/wachuneed/listings/:id/edit' exact component={WachuneedNew} content={children} />}
            {/* Listing detail — must sit before the /hub/wachuneed
                wildcard so the wildcard doesn't swallow it into the
                default (browse) view. */}
            <WrappedRoute path='/hub/wachuneed/listings/:id' exact component={WachuneedListingDetail} content={children} />
            {signedIn && <WrappedRoute path='/hub/wachuneed/my-shop' exact component={WachuneedShopEdit} content={children} />}
            <WrappedRoute path='/hub/wachuneed/shop/:acct' exact component={WachuneedShop} content={children} />
            {/* One brand (docs/spaces/wachuneed.md, Brands); the list is
                the brands view of the route below. */}
            <WrappedRoute path='/hub/wachuneed/brands/:id' exact component={WachuneedBrand} content={children} />
            <WrappedRoute path={['/hub/wachuneed/mine', '/hub/wachuneed']} component={Wachuneed} content={children} />
            {/* Connections retired with them — it listed follow requests
                alongside followers and following. Requests keep their own
                page at /follow_requests; the rest is now just Mates. */}
            <Redirect from='/@:acct/connections' to='/@:acct' exact />
            {/* Nudges is one space: the list of chats led by Notifications,
                and whatever is open beside it. /nudges is the list (with
                Notifications open on a wide screen), /nudges/notifications
                has Notifications open, /nudges/:conversationId that chat,
                and /nudges/with/:accountId resolves a person to their Mate
                chat. /nudges/messages, the old Messages face, is the list.
                All the same component. See docs/spaces/nudges.md (Nudges
                spec) § Surfaces. */}
            {/* Per-conversation settings — the "chat info" screen a Signal
                user opens by tapping the chat's header. Declared BEFORE the
                bare :conversationId route so the settings suffix wins the
                path match. */}
            {signedIn && <WrappedRoute path="/nudges/:conversationId(\d+)/settings" component={NudgesConversationSettings} content={children} />}
            {signedIn && <WrappedRoute path="/nudges/:conversationId(\d+)" component={Nudges} content={children} />}
            {signedIn && <WrappedRoute path="/nudges/with/:accountId(\d+)" component={Nudges} content={children} exact />}
            {signedIn && <WrappedRoute path="/nudges/messages" component={Nudges} content={children} exact />}
            {signedIn && <WrappedRoute path="/nudges/notifications" component={Nudges} content={children} exact />}
            {/* The pinned "Kronk" system chat is gone; its notices are in
                Notifications. */}
            <Redirect from='/nudges/kronk' to='/nudges' exact />
            {signedIn && <WrappedRoute path="/nudges" component={Nudges} content={children} exact />}
            {signedIn && <Redirect from="/hub/kommons/skeleton" to="/hub/kommons" />}
            {/* The Directory (Lattice) used to live at /hub/kommons/lattice
                with its own route + component. It's now a face of the
                Kommons rotator (`/hub/kommons/directory`; the proposal list
                is the landing face since 2026-10-12), embedded inline in
                the Kommons component so the FeedDrum rotation carries
                Directory ↔ proposal faces as one spindle. Redirect kept for
                links that still point at /lattice. */}
            {signedIn && <Redirect from="/hub/kommons/lattice" to="/hub/kommons/directory" exact />}
            {signedIn && <WrappedRoute path="/hub/kommons/p/:proposalId" component={KommonsProposal} content={children} />}
            {signedIn && <WrappedRoute path="/hub/kommons/space/:slug" component={KommonsSpace} content={children} />}
            {signedIn && <WrappedRoute path="/hub/kommons/node/:nodeId" component={KommonsNodeMeta} content={children} />}
            {signedIn && <WrappedRoute path="/hub/kommons/pick" component={KommonsProposePicker} content={children} />}
            {/* Composer lives in the Ж bubble → picker → shell flow. Canonical
                URL is `/hub/kommons/composer`; `/hub/kommons/propose` is
                preserved as a legacy alias for pre-shell links. Both mount
                <Kommons autoOpenComposer /> so the directory sits behind the
                overlay (docs/decisions.md 2026-08-12). */}
            {signedIn && <WrappedRoute path="/hub/kommons/composer" component={Kommons} componentParams={{ autoOpenComposer: true }} content={children} />}
            {signedIn && <WrappedRoute path="/hub/kommons/propose" component={Kommons} componentParams={{ autoOpenComposer: true }} content={children} />}
            {signedIn && <Redirect from="/governance" to="/hub/kommons" exact />}
            {signedIn && <WrappedRoute path="/hub/kommons" component={Kommons} content={children} />}
            {signedIn && <WrappedRoute path={["/questions/:id", "/hub/kuestions/:id", "/questions", "/hub/kuestions"]} component={Questions} content={children} />}
            <WrappedRoute path='/hub/search' component={KronkSearch} content={children} />
            {/* Kollection (docs/spaces/kollection.md), members only. YOU
                folded into it (decisions.md, 2026-11-23); /hub/you 301s on
                a full load and redirects here inside the app. */}
            {signedIn && <Redirect from='/hub/you' to='/hub/kollection' />}
            {signedIn && <WrappedRoute path='/hub/kollection/composer' exact component={Kollection} componentParams={{ autoOpenComposer: true }} content={children} />}
            {signedIn && <WrappedRoute path={['/hub/kollection/:id/edit', '/hub/kollection/:id/sign-in', '/hub/kollection/:id']} exact component={KollectionAppPage} content={children} />}
            {signedIn && <WrappedRoute path='/hub/kollection' exact component={Kollection} content={children} />}
            {/* Library (docs/spaces/library.md), members only: the faces,
                the composer over them, and a book's page. */}
            {signedIn && <WrappedRoute path='/hub/library/composer' exact component={Library} componentParams={{ autoOpenComposer: true }} content={children} />}
            {signedIn && <WrappedRoute path={['/hub/library', '/hub/library/all', '/hub/library/mine', '/hub/library/mates']} exact component={Library} content={children} />}
            {signedIn && <WrappedRoute path='/hub/library/:id' exact component={LibraryBookPage} content={children} />}
            {signedIn && <WrappedRoute path='/hub/freethedream' component={FreeTheDream} content={children} />}
            <WrappedRoute path={['/publish', '/statuses/new']} component={Compose} content={children} />

            {/* Per-person settings — mute, block, remove Mate, report,
                the Signal-shaped "info screen" for a profile. Declared
                BEFORE the generic /@:acct routes so 'settings' isn't
                matched as an :acct value. Signed-in only; anonymous
                visitors have nothing to configure. */}
            {signedIn && <WrappedRoute path='/@:acct/settings' exact component={ProfileSettingsPer} content={children} />}
            {/* What you and one Mate share; the two Mates only (docs/spaces/profile.md, Mateship). */}
            {signedIn && <WrappedRoute path='/@:acct/mateship' exact component={Mateship} content={children} />}
            {/* Who has verified someone, from the tick on their profile (docs/spaces/profile.md, Verification). */}
            {signedIn && <WrappedRoute path='/@:acct/verified' exact component={Verified} content={children} />}
            {/* The profile space — one identity block, three faces turned
                on the drum (Profile / Timeline / Mates). All three URLs
                mount the same component; the face comes from the path.
                See docs/spaces/profile.md § The profile block. */}
            <WrappedRoute path={['/@:acct', '/accounts/:id']} exact component={ProfileSpace} content={children} />
            {/* The standalone /@:acct/edit composer is retired — identity
                editing is now Arrange mode on the Profile face. Bounce
                old /edit links (and the settings-nav entry) to it. */}
            <Redirect from='/@:acct/edit' to='/@:acct' exact />
            {/* The timeline sits under the profile now (Tal 2026-10-18). */}
            <Redirect from='/@:acct/posts' to='/@:acct' exact />
            <Redirect from='/accounts/:id/posts' to='/accounts/:id' exact />
            {/* Media, Featured, Posts-and-replies and the per-person Nudges
                thread retired 2026-09-15: the profile has three faces and
                these are not among them (docs/spaces/profile.md § Deleted,
                not relocated). Redirects rather than deletions, same as the
                followers / following retirement above — the REST API and the
                AP collections are untouched. */}
            <Redirect from='/@:acct/featured' to='/@:acct' />
            <Redirect from='/accounts/:id/featured' to='/@:id' />
            <Redirect from='/@:acct/with_replies' to='/@:acct' />
            <Redirect from='/accounts/:id/with_replies' to='/@:id' />
            <Redirect from='/@:acct/media' to='/@:acct' />
            <Redirect from='/accounts/:id/media' to='/@:id' />
            <Redirect from='/@:acct/nudges' to='/nudges' />
            {/* A tag-filtered timeline is still its own thing — it is not a
                face, so it keeps the standalone route (and draws the block
                itself). */}
            <WrappedRoute path='/@:acct/tagged/:tagged?' exact component={AccountTimeline} content={children} />
            {/* Followers / following retired 2026-09-04 — Mates (a mutual
                follow) is the only relationship Kronk shows, and a one-way
                connection gets no surface (see docs/spaces/profile.md).
                Redirects rather than deletions because links to these paths
                exist in the wild. The ActivityPub collections and the REST
                API keep serving both, untouched: this retires the pages, not
                the underlying graph. */}
            <Redirect from='/@:acct/followers' to='/@:acct' />
            <Redirect from='/@:acct/following' to='/@:acct' />
            <Redirect from='/accounts/:id/followers' to='/@:id' />
            <Redirect from='/accounts/:id/following' to='/@:id' />
            <Redirect from='/users/:acct/followers' to='/@:acct' />
            <Redirect from='/users/:acct/following' to='/@:acct' />
            {/* The Mates list, under the profile block, for the member and
                their Mates only (Tal 2026-10-26; docs/spaces/profile.md).
                Must sit before the /@:acct/:statusId wildcard so `mates`
                isn't a status id. */}
            <WrappedRoute path='/@:acct/mates' exact component={ProfileSpace} content={children} />
            <WrappedRoute path='/@:acct/:statusId' exact component={Status} content={children} />
            <WrappedRoute path='/@:acct/:statusId/reblogs' component={Reblogs} content={children} />
            {/* Who frothed a post: /froths, Kronk's word (Tal, 2026-11-12,
                Kommons "Froths"); /favourites still opens it for old links. */}
            <WrappedRoute path={['/@:acct/:statusId/froths', '/@:acct/:statusId/favourites']} component={Favourites} content={children} />
            <WrappedRoute path='/@:acct/:statusId/quotes' component={Quotes} content={children} />

            {/* Legacy routes, cannot be easily factored with other routes because they share a param name */}
            <WrappedRoute path='/timelines/tag/:id' component={HashtagTimeline} content={children} />
            <WrappedRoute path='/statuses/:statusId' exact component={Status} content={children} />
            <WrappedRoute path='/statuses/:statusId/reblogs' component={Reblogs} content={children} />
            <WrappedRoute path={['/statuses/:statusId/froths', '/statuses/:statusId/favourites']} component={Favourites} content={children} />

            <WrappedRoute path='/follow_requests' component={FollowRequests} content={children} />
            <WrappedRoute path='/mate_requests' component={MateRequests} content={children} />
            <WrappedRoute path='/blocks' component={Blocks} content={children} />
            <WrappedRoute path='/domain_blocks' component={DomainBlocks} content={children} />
            <WrappedRoute path='/followed_tags' component={FollowedTags} content={children} />
            <WrappedRoute path='/mutes' component={Mutes} content={children} />

            <Route component={BundleColumnError} />
          </WrappedSwitch>
        </ColumnsAreaContainer>
      </ColumnsContextProvider>
    );
  }

}

class UI extends PureComponent {
  static propTypes = {
    identity: identityContextPropShape,
    dispatch: PropTypes.func.isRequired,
    children: PropTypes.node,
    isComposing: PropTypes.bool,
    hasComposingContents: PropTypes.bool,
    canUploadMore: PropTypes.bool,
    intl: PropTypes.object.isRequired,
    layout: PropTypes.string.isRequired,
    firstLaunch: PropTypes.bool,
    newAccount: PropTypes.bool,
    username: PropTypes.string,
    ...WithRouterPropTypes,
  };

  state = {
    draggingOver: false,
  };

  handleBeforeUnload = e => {
    const { intl, dispatch, isComposing, hasComposingContents } = this.props;

    dispatch(synchronouslySubmitMarkers());

    if (isComposing && hasComposingContents) {
      e.preventDefault();
      // Setting returnValue to any string causes confirmation dialog.
      // Many browsers no longer display this text to users,
      // but we set user-friendly message for other browsers, e.g. Edge.
      e.returnValue = intl.formatMessage(messages.beforeUnload);
    }
  };

  handleWindowFocus = () => {
    this.props.dispatch(focusApp());
    this.props.dispatch(submitMarkers({ immediate: true }));
  };

  handleWindowBlur = () => {
    this.props.dispatch(unfocusApp());
  };

  handleDragEnter = (e) => {
    e.preventDefault();

    if (!this.dragTargets) {
      this.dragTargets = [];
    }

    if (this.dragTargets.indexOf(e.target) === -1) {
      this.dragTargets.push(e.target);
    }

    // Over a place that takes photos itself (usePhotoDrop), the "drop to
    // post" overlay steps aside so you can see where they're going.
    const overOwnDrop = e.target instanceof Element && !!e.target.closest('[data-photo-drop]');

    if (e.dataTransfer && Array.from(e.dataTransfer.types).includes('Files') && this.props.canUploadMore && this.props.identity.signedIn) {
      this.setState({ draggingOver: !overOwnDrop });
    }
  };

  handleDragOver = (e) => {
    if (this.dataTransferIsText(e.dataTransfer)) return false;

    e.preventDefault();
    e.stopPropagation();

    try {
      e.dataTransfer.dropEffect = 'copy';
    } catch {
      // do nothing
    }

    return false;
  };

  handleDrop = (e) => {
    if (this.dataTransferIsText(e.dataTransfer)) return;

    // A drop zone of its own (an album, a listing) has already taken these
    // files and said so by preventing the default. Without this they were
    // uploaded a second time into the main composer, and sat there as a
    // draft post (Kommons #117430521590092139).
    const handledElsewhere = e.defaultPrevented;

    e.preventDefault();

    this.setState({ draggingOver: false });
    this.dragTargets = [];

    if (handledElsewhere) return;

    if (e.dataTransfer && e.dataTransfer.files.length >= 1 && this.props.canUploadMore && this.props.identity.signedIn) {
      this.props.dispatch(uploadCompose(e.dataTransfer.files));
    }
  };

  handleDragLeave = (e) => {
    e.preventDefault();
    e.stopPropagation();

    this.dragTargets = this.dragTargets.filter(el => el !== e.target && this.node.contains(el));

    if (this.dragTargets.length > 0) {
      return;
    }

    this.setState({ draggingOver: false });
  };

  dataTransferIsText = (dataTransfer) => {
    return (dataTransfer && Array.from(dataTransfer.types).filter((type) => type === 'text/plain').length === 1);
  };

  closeUploadModal = () => {
    this.setState({ draggingOver: false });
  };

  handleServiceWorkerPostMessage = ({ data }) => {
    if (data.type === 'navigate') {
      this.props.history.push(data.path);
    } else {
      console.warn('Unknown message type:', data.type);
    }
  };

  handleLayoutChange = debounce(() => {
    this.props.dispatch(clearHeight()); // The cached heights are no longer accurate, invalidate
  }, 500, {
    trailing: true,
  });

  handleResize = () => {
    const layout = layoutFromWindow();

    if (layout !== this.props.layout) {
      this.handleLayoutChange.cancel();
      this.props.dispatch(changeLayout({ layout }));
    } else {
      this.handleLayoutChange();
    }
  };

  handleDonate = () => {
    location.href = 'https://joinmastodon.org/sponsors#donate'
  }

  componentDidMount () {
    const { signedIn } = this.props.identity;

    window.addEventListener('focus', this.handleWindowFocus, false);
    window.addEventListener('blur', this.handleWindowBlur, false);
    window.addEventListener('beforeunload', this.handleBeforeUnload, false);
    window.addEventListener('resize', this.handleResize, { passive: true });

    document.addEventListener('dragenter', this.handleDragEnter, false);
    document.addEventListener('dragover', this.handleDragOver, false);
    document.addEventListener('drop', this.handleDrop, false);
    document.addEventListener('dragleave', this.handleDragLeave, false);
    document.addEventListener('dragend', this.handleDragEnd, false);

    if ('serviceWorker' in  navigator) {
      navigator.serviceWorker.addEventListener('message', this.handleServiceWorkerPostMessage);
    }

    // Korner manifests are public — fetch unconditionally so /kronk,
    // /hub, and unauthenticated feed cards have display data.
    this.props.dispatch(fetchKorners());

    if (signedIn) {
      this.props.dispatch(fetchMarkers());
      this.props.dispatch(expandHomeTimeline());
      this.props.dispatch(fetchNotifications());
      this.props.dispatch(fetchServerTranslationLanguages());
      this.props.dispatch(fetchProfileSections());

      setTimeout(() => this.props.dispatch(fetchServer()), 3000);
    }
  }

  componentWillUnmount () {
    window.removeEventListener('focus', this.handleWindowFocus);
    window.removeEventListener('blur', this.handleWindowBlur);
    window.removeEventListener('beforeunload', this.handleBeforeUnload);
    window.removeEventListener('resize', this.handleResize);

    document.removeEventListener('dragenter', this.handleDragEnter);
    document.removeEventListener('dragover', this.handleDragOver);
    document.removeEventListener('drop', this.handleDrop);
    document.removeEventListener('dragleave', this.handleDragLeave);
    document.removeEventListener('dragend', this.handleDragEnd);
  }

  setRef = c => {
    this.node = c;
  };

  handleHotkeyNew = e => {
    e.preventDefault();

    const element = this.node.querySelector('.autosuggest-textarea__textarea');

    if (element) {
      element.focus();
    }
  };

  handleHotkeySearch = e => {
    e.preventDefault();

    const element = this.node.querySelector('.search__input');

    if (element) {
      element.focus();
    }
  };

  handleHotkeyForceNew = e => {
    this.handleHotkeyNew(e);
    this.props.dispatch(resetCompose());
  };

  handleHotkeyToggleComposeSpoilers = e => {
    e.preventDefault();
    this.props.dispatch(changeComposeSpoilerness());
  };

  handleHotkeyFocusColumn = e => {
    focusColumn({index: e.key * 1});
  };

  handleHotkeyLoadMore = () => {
    document.querySelector('.load-more')?.focus();
  };

  handleMoveUp = () => {
    const currentItemIndex = getFocusedItemIndex();
    if (currentItemIndex === -1) {
      focusColumn({
        index: 1,
        focusItem: 'first-visible',
      });
    } else {
      focusItemSibling(currentItemIndex, -1);
    }
  };

  handleMoveDown = () => {
    const currentItemIndex = getFocusedItemIndex();
    if (currentItemIndex === -1) {
      focusColumn({
        index: 1,
        focusItem: 'first-visible',
      });
    } else {
      focusItemSibling(currentItemIndex, 1);
    }
  };

  handleHotkeyBack = e => {
    e.preventDefault();

    const { history } = this.props;

    if (history.location?.state?.fromMastodon) {
      history.goBack();
    } else {
      history.push('/');
    }
  };

  handleHotkeyToggleHelp = () => {
    if (this.props.location.pathname === '/keyboard-shortcuts') {
      this.props.history.goBack();
    } else {
      this.props.history.push('/keyboard-shortcuts');
    }
  };

  handleHotkeyGoToHome = () => {
    this.props.history.push('/home');
  };

  handleHotkeyGoToNotifications = () => {
    // Notifications hotkey routes to Nudges (activity feed retired
    // 2026-07-21 for the messenger surface — see docs/spaces/nudges.md (Nudges spec)).
    this.props.history.push('/nudges');
  };

  handleHotkeyGoToLocal = () => {
    this.props.history.push('/public/local');
  };

  handleHotkeyGoToFederated = () => {
    this.props.history.push('/public');
  };

  handleHotkeyGoToDirect = () => {
    this.props.history.push('/nudges');
  };

  handleHotkeyGoToStart = () => {
    this.props.history.push('/getting-started');
  };

  handleHotkeyGoToFavourites = () => {
    this.props.history.push('/favourites');
  };

  handleHotkeyGoToPinned = () => {
    this.props.history.push('/pinned');
  };

  handleHotkeyGoToProfile = () => {
    this.props.history.push(`/@${this.props.username}`);
  };

  handleHotkeyGoToBlocked = () => {
    this.props.history.push('/blocks');
  };

  handleHotkeyGoToMuted = () => {
    this.props.history.push('/mutes');
  };

  handleHotkeyGoToRequests = () => {
    this.props.history.push('/follow_requests');
  };

  render () {
    const { draggingOver } = this.state;
    const { children, isComposing, location, layout, firstLaunch, newAccount } = this.props;

    const handlers = {
      help: this.handleHotkeyToggleHelp,
      new: this.handleHotkeyNew,
      search: this.handleHotkeySearch,
      forceNew: this.handleHotkeyForceNew,
      toggleComposeSpoilers: this.handleHotkeyToggleComposeSpoilers,
      focusColumn: this.handleHotkeyFocusColumn,
      focusLoadMore: this.handleHotkeyLoadMore,
      moveDown: this.handleMoveDown,
      moveUp: this.handleMoveUp,
      back: this.handleHotkeyBack,
      goToHome: this.handleHotkeyGoToHome,
      goToNotifications: this.handleHotkeyGoToNotifications,
      goToLocal: this.handleHotkeyGoToLocal,
      goToFederated: this.handleHotkeyGoToFederated,
      goToDirect: this.handleHotkeyGoToDirect,
      goToStart: this.handleHotkeyGoToStart,
      goToFavourites: this.handleHotkeyGoToFavourites,
      goToPinned: this.handleHotkeyGoToPinned,
      goToProfile: this.handleHotkeyGoToProfile,
      goToBlocked: this.handleHotkeyGoToBlocked,
      goToMuted: this.handleHotkeyGoToMuted,
      goToRequests: this.handleHotkeyGoToRequests,
      cheat: this.handleDonate,
    };

    return (
      <Hotkeys global handlers={handlers}>
        <BoothPlaybackProvider>
        <PageActionProvider>
        <div className={classNames('ui', { 'is-composing': isComposing })} ref={this.setRef}>
          {/* KronkKosmos — ambient background layer (docs/design.md (Frame)
              § Kosmos). Full-viewport canvas at z-0, deliberately outside
              the Frame grid so it spans regardless of slot geometry. The
              one Frame-parasite exception the Standard L11 doctor
              allow-lists by class name. */}
          <KronkKosmos />
          {/* KronkFrame — foundational page layout (docs/design.md (Frame)).
              Chrome components render inside their named slots as flow
              children instead of self-anchoring with position: fixed.
              KronkMenu (Ж) is the OVERLAY layer — deliberately outside
              the grid. */}
          <KronkFrame>
            <KronkFrame.TopBand>
              <KronkWordmark />
              {/* HubSwitcher pillars (Me / Home / Hub / Nudges) are
                  useless for a signed-out visitor — Me/Nudges are
                  auth-only, Home/Hub bounce to /about or the login
                  page. Hide the whole thing when signed out. The
                  top-band SCSS uses `:has(.hub-switcher)` to recentre
                  the wordmark when the switcher isn't rendered. */}
              {this.props.identity.signedIn && layout !== 'mobile' && <HubSwitcher variant='top' currentAccountUsername={this.props.username} />}
              {this.props.identity.signedIn && layout !== 'mobile' && <TopSearch />}
            </KronkFrame.TopBand>
            {/* Frame-provided per-space nav lives inline via
                <SpaceHeaderRow> inside Stage now (see
                docs/design.md (Frame) § SpaceNav). The old fixed pills
                overlay is retired so the pills scroll with the rest
                of the page. The SpaceNav grid slot stays emitted for
                backwards compat but renders empty. */}
            <KronkFrame.SpaceNav />
            <KronkFrame.RightBand>
              {this.props.identity.signedIn && <KornerSidebar />}
            </KronkFrame.RightBand>
            <KronkFrame.BottomBand>
              {layout === 'mobile' && <HubSwitcher variant='bottom' currentAccountUsername={this.props.username} />}
            </KronkFrame.BottomBand>
            <KronkFrame.Stage>
              <SwitchingColumnsArea identity={this.props.identity} location={location} singleColumn={layout === 'mobile' || layout === 'single-column'} forceOnboarding={firstLaunch && newAccount}>
                {children}
              </SwitchingColumnsArea>
            </KronkFrame.Stage>
          </KronkFrame>

          {layout !== 'mobile' && <PictureInPicture />}
          <BoothMiniPlayer />
          <HuddlePip />
          <NudgeArrivalToast />
          <AlertsController />

          {/* Top-right Invite button retired 2026-08-05 — /me hub
              carries the Invite spoke now (features/me_hub/index.tsx),
              so the persistent chrome affordance is redundant. Rails-
              served pages still emit their static twin from
              _kronk_static_chrome.html.haml (its own concern; kept
              until the same retirement pass reaches Rails chrome). */}
          {this.props.identity.signedIn && <KronkMenu />}
          {this.props.identity.signedIn && <WalkthroughRunner />}
          {!disableHoverCards && <HoverCardController />}
          <HashtagMenuController />
          <PwaInstallPrompt />
          <LoadingBarContainer className='loading-bar' />
          <ModalContainer />
          <UploadArea active={draggingOver} onClose={this.closeUploadModal} />
        </div>
        </PageActionProvider>
        </BoothPlaybackProvider>
      </Hotkeys>
    );
  }

}

export default connect(mapStateToProps)(injectIntl(withRouter(withIdentity(UI))));
