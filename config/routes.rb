# frozen_string_literal: true

require 'sidekiq_unique_jobs/web' if ENV['ENABLE_SIDEKIQ_UNIQUE_JOBS_UI'] == true
require 'sidekiq-scheduler/web'

class RedirectWithVary < ActionDispatch::Routing::PathRedirect
  def build_response(req)
    super.tap do |response|
      response.headers['Vary'] = 'Origin, Accept'
    end
  end
end

def redirect_with_vary(path)
  RedirectWithVary.new(301, path, caller(1..1).first)
end

Rails.application.routes.draw do
  root 'home#index'

  mount LetterOpenerWeb::Engine, at: 'letter_opener' if Rails.env.development?

  get 'health', to: 'health#show'

  authenticate :user, ->(user) { user.role&.can?(:view_devops) } do
    mount Sidekiq::Web, at: 'sidekiq', as: :sidekiq
    mount PgHero::Engine, at: 'pghero', as: :pghero
  end

  use_doorkeeper do
    controllers authorizations: 'oauth/authorizations',
                authorized_applications: 'oauth/authorized_applications',
                tokens: 'oauth/tokens'
  end

  namespace :oauth do
    # As this is borrowed from OpenID, the specification says we must also support
    # POST for the userinfo endpoint:
    # https://openid.net/specs/openid-connect-core-1_0.html#UserInfo
    match 'userinfo', via: [:get, :post], to: 'userinfo#show', defaults: { format: 'json' }
  end

  scope path: '.well-known' do
    scope module: :well_known do
      get 'oauth-authorization-server', to: 'oauth_metadata#show', as: :oauth_metadata, defaults: { format: 'json' }
      get 'host-meta', to: 'host_meta#show', as: :host_meta
      get 'nodeinfo', to: 'node_info#index', as: :nodeinfo, defaults: { format: 'json' }
      get 'webfinger', to: 'webfinger#show', as: :webfinger, defaults: { format: 'json' }
    end
    get 'change-password', to: redirect('/auth/edit'), as: nil
    get 'proxy', to: redirect { |_, request| "/authorize_interaction?#{request.params.to_query}" }, as: nil
  end

  # Kronk: OpenID Connect discovery (/.well-known/openid-configuration) and
  # signing keys (/oauth/discovery/keys), so other sites can offer "Sign in
  # with Kronk". Declared after the block above so Mastodon's own
  # /.well-known/oauth-authorization-server keeps winning that path; the
  # library's userinfo is skipped because Mastodon's (above) already serves it.
  use_doorkeeper_openid_connect do
    skip_controllers :userinfo
  end

  get '/nodeinfo/2.0', to: 'well_known/node_info#show', as: :nodeinfo_schema

  get 'manifest', to: 'manifests#show', defaults: { format: 'json' }
  get 'intent', to: 'intents#show'
  get 'custom.css', to: 'custom_css#show'
  resources :custom_css, only: :show, path: :css

  get 'remote_interaction_helper', to: 'remote_interaction_helper#index'

  resource :instance_actor, path: 'actor', only: [:show] do
    scope module: :activitypub do
      resource :inbox, only: [:create]
      resource :outbox, only: [:show]
    end
  end

  get '/invite/:invite_code', constraints: ->(req) { req.format == :json }, to: 'api/v1/invites#show'

  devise_scope :user do
    get '/invite/:invite_code', to: 'auth/registrations#new', as: :public_invite

    resource :unsubscribe, only: [:show, :create], controller: :mail_subscriptions

    namespace :auth do
      resource :setup, only: [:show, :update], controller: :setup
      resource :challenge, only: [:create]
      resource :thresholds, only: [:show, :create], controller: :thresholds
      get 'username_available', to: 'username_availability#show'
      get 'sessions/security_key_options', to: 'sessions#webauthn_options'
      # Account switcher (server-side multi-session).
      get  'accounts', to: 'switches#index'
      post 'switch',   to: 'switches#create'
      post 'captcha_confirmation', to: 'confirmations#confirm_captcha', as: :captcha_confirmation
    end
  end

  # Connecting GitHub to a signed-in member (Kronk::GithubLink). Not a
  # devise provider: it never signs anyone in.
  get '/auth/github_link', to: 'auth/github_links#new', as: :auth_github_link
  get '/auth/github_link/callback', to: 'auth/github_links#callback', as: :auth_github_link_callback

  scope module: :auth do
    devise_for :users, path: 'auth', format: false
  end

  with_options constraints: ->(req) { req.format.nil? || req.format.html? } do
    get '/users/:username', to: redirect_with_vary('/@%{username}')
    get '/users/:username/following', to: redirect_with_vary('/@%{username}/following')
    get '/users/:username/followers', to: redirect_with_vary('/@%{username}/followers')
    get '/users/:username/statuses/:id', to: redirect_with_vary('/@%{username}/%{id}')
  end

  get '/authorize_follow', to: redirect { |_, request| "/authorize_interaction?#{request.params.to_query}" }

  concern :account_resources do
    resources :followers, only: [:index], controller: :follower_accounts
    resources :following, only: [:index], controller: :following_accounts

    scope module: :activitypub, defaults: { format: 'json' } do
      resource :outbox, only: [:show]
      resource :inbox, only: [:create]
      resources :collections, only: [:show]
      resource :followers_synchronization, only: [:show]
      resources :quote_authorizations, only: [:show]
    end
  end

  resources :accounts, path: 'users', only: [:show], param: :username, concerns: :account_resources do
    resources :statuses, only: [:show] do
      member do
        get :activity
        get :embed, defaults: { format: 'html' }
      end

      resources :replies, only: [:index], module: :activitypub
      resources :likes, only: [:index], module: :activitypub
      resources :shares, only: [:index], module: :activitypub
    end
  end

  scope path: 'ap', as: 'ap' do
    resources :accounts, path: 'users', only: [:show], param: :id, concerns: :account_resources do
      resources :statuses, only: [:show] do
        member do
          get :activity
        end

        resources :replies, only: [:index], module: :activitypub
        resources :likes, only: [:index], module: :activitypub
        resources :shares, only: [:index], module: :activitypub
      end
    end
  end

  resource :inbox, only: [:create], module: :activitypub
  resources :contexts, only: [:show], module: :activitypub, constraints: { id: /[0-9]+-[0-9]+/ } do
    member do
      get :items
    end
  end

  constraints(encoded_path: /%40.*/) do
    get '/:encoded_path', to: redirect { |params|
      "/#{params[:encoded_path].gsub('%40', '@')}"
    }
  end

  constraints(username: %r{[^@/.]+}) do
    with_options to: 'accounts#show' do
      get '/@:username', as: :short_account
      get '/@:username/featured'
      get '/@:username/with_replies', as: :short_account_with_replies
      get '/@:username/media', as: :short_account_media

      get '/@:username/nudges', as: :short_account_nudges
      get '/@:username/mates', as: :short_account_mates
      # The Timeline face. Missing until 2026-10-13, so opening or reloading
      # it directly answered with the error page.
      get '/@:username/posts', as: :short_account_posts
      get '/@:username/tagged/:tag', as: :short_account_tag
    end
  end

  constraints(account_username: %r{[^@/.]+}) do
    get '/@:account_username/following', to: 'following_accounts#index'
    get '/@:account_username/followers', to: 'follower_accounts#index'
    # Sectioned profile view — served by the SPA. Comes BEFORE the
    # generic /:id status route so 'profile' isn't matched as a status id.
    get '/@:account_username/profile', to: 'home#index'
    # `/shelves` is a retired spelling of the shelved profile that the client
    # redirects to `/@:user`. It needs a Rails-side mount all the same: without
    # one a direct hit — a bookmark, a pasted link, a hard reload — is a Rails
    # 404 and the client redirect never gets to run. It had no mount at all
    # before 2026-09-05, so the alias only ever worked from inside the SPA.
    # Same failure `/welcome` had (Tal 2026-08-31).
    get '/@:account_username/shelves', to: 'home#index'
    # Kronk-native Connections subview (follow requests + followers +
    # following) — SPA-served. Same reasoning re: ordering.
    get '/@:account_username/connections', to: 'home#index'
    # Profile composer (owner-only) — SPA-served. Same reasoning re:
    # ordering: 'edit' must not be matched as a status id.
    get '/@:account_username/edit', to: 'home#index'
    # Per-person settings (your private note, Unmate, Report, …) — SPA-served.
    # Without this mount a direct hit fell through to the /:id status route
    # and 404'd with id='settings' (found 2026-10-05 by the e2e suite).
    get '/@:account_username/settings', to: 'home#index'
    # What you and one Mate share (docs/spaces/profile.md, Mateship) — SPA-served.
    get '/@:account_username/mateship', to: 'home#index'
    # Pretty personal invite: /@tal/invite → looks up Tal's evergreen
    # personal invite (creating it if absent) and redirects to the
    # canonical /invite/<code>. Must sit BEFORE the generic /:id
    # status route so 'invite' isn't matched as a status id.
    get '/@:account_username/invite', to: 'pretty_invites#show', as: :pretty_invite
    get '/@:account_username/:id', to: 'statuses#show', as: :short_account_status
    get '/@:account_username/:id/embed', to: 'statuses#embed', as: :embed_short_account_status
  end

  get '/@:username_with_domain/(*any)', to: 'home#index', constraints: { username_with_domain: %r{([^/])+?} }, as: :account_with_domain, format: false
  # /settings is the SPA settings hub (settings rebuild §4.1) — a launchpad
  # for the personal "You" sections and every korner's settings. The classic
  # Devise/Doorkeeper settings pages below (draw :settings) still serve their
  # own sub-paths (e.g. /settings/profile, /settings/preferences/*).
  get '/settings', to: 'home#index'
  # SPA-served settings sub-pages that don't live in the Devise/Doorkeeper
  # settings module. Add here as new ones ship.
  get '/settings/profile_sections', to: 'home#index'
  get '/settings/you', to: 'home#index'
  get '/hub/settings', to: 'home#index'
  get '/settings/appearance', to: 'home#index'
  get '/settings/posting', to: 'home#index'
  get '/settings/notifications', to: 'home#index'
  get '/settings/privacy', to: 'home#index'
  get '/settings/account', to: 'home#index'
  get '/settings/data', to: 'home#index'
  # The steps after signup (features/setup).
  get '/setup', to: 'home#index'

  # /me — the "Me" hub (SPA, `features/me_hub/`, shipped in #1159).
  # Needs a Rails-side mount to `home#index` so the SPA shell renders
  # before React Router picks up the route; without this Rails 404s
  # before the SPA gets a chance to match.
  get '/me', to: 'home#index'

  # /welcome was the greeting page shown before the feed; it was removed
  # (Tal 2026-10-21) and the app now opens on the feed. Old links land there.
  # format: false so `/welcome.html` doesn't match here as format=html and
  # shadow the redirect below (found 2026-10-05 on shadow).
  get '/welcome', to: redirect('/home'), format: false

  # The account-approved landing (opens the Android app via its
  # `kronk-auth://` deep link) used to be `public/welcome.html`. As a
  # static file it shadowed the SPA's old `/welcome` wherever Rails serves
  # public files (dev/test), so it moved to `public/approved.html`.
  # Welcome emails already sent link to `/welcome.html`; keep them working.
  get '/welcome.html', to: redirect('/approved.html')

  draw(:settings)

  namespace :disputes do
    resources :strikes, only: [:show, :index] do
      resource :appeal, only: [:create]
    end
  end

  namespace :redirect do
    resources :accounts, only: :show
    resources :statuses, only: :show
  end

  resources :media, only: [:show] do
    get :player
    get :download
  end

  resources :tags,   only: [:show]
  resources :emojis, only: [:show]
  resources :invites, only: [:index, :create, :destroy]
  resources :filters, except: [:show] do
    resources :statuses, only: [:index], controller: 'filters/statuses' do
      collection do
        post :batch
      end
    end
  end

  resource :relationships, only: :show
  resources :severed_relationships, only: [:index] do
    member do
      constraints(format: :csv) do
        get :followers
        get :following
      end
    end
  end
  resource :statuses_cleanup, controller: :statuses_cleanup, only: [:show, :update]

  get '/media_proxy/:id/(*any)', to: 'media_proxy#show', as: :media_proxy, format: false
  get '/backups/:id/download', to: 'backups#download', as: :download_backup, format: false

  resource :authorize_interaction, only: [:show]
  resource :share, only: [:show]

  draw(:admin)

  get '/admin', to: redirect('/admin/dashboard', status: 302)

  draw(:api)

  draw(:fasp)

  # The old Friends Activity page (/orbit, earlier /activity) is gone; keep
  # any bookmarks working.
  get '/activity', to: redirect('/home')
  get '/orbit', to: redirect('/home')
  get '/space-preview/:space', to: 'space_preview#show'
  # Booth's Rails-served resource routes (share, embed). Named routes
  # preserve their :as identifiers so link generators (share/copy-link,
  # embed iframe src) continue to resolve.
  get '/booth/sets/:id/embed', to: 'booth#embed', as: :embed_booth_set
  get '/booth/sets/:id', to: 'booth#show', as: :booth_set, constraints: { id: /\d+/ }
  get '/home', to: 'home#index'
  get '/home/settings', to: 'home#index'
  get '/styleguide', to: 'home#index'
  # Huddle is a korner surface at /hub/huddle now; forward the legacy path.
  get '/huddle', to: redirect('/hub/huddle')
  get '/nudges', to: 'home#index'
  get '/nudges/*path', to: 'home#index', format: false
  # /awawb — a still page reached from the middle Membrane pillar.
  # The SPA route is declared in features/ui/index.jsx; Rails needs
  # this stub so a hard-nav / refresh to /awawb serves the SPA HTML
  # instead of the Rails 404 (previously "Umm you broke it…").
  get '/awawb', to: 'home#index'

  # Legacy top-level korner paths — 301 redirect to their /hub/<slug>
  # counterparts. Client-side navigation continues to use whichever URL
  # the SPA's <Link> generates (all swept to /hub/... paths); these
  # redirects fire on refresh, bookmarks, and external links.
  get '/booth', to: redirect('/hub/booth', status: 301)
  get '/booth/*path', to: redirect('/hub/booth/%{path}', status: 301)
  get '/kalendar', to: redirect('/hub/kalendar', status: 301)
  get '/kalendar/*path', to: redirect('/hub/kalendar/%{path}', status: 301)
  get '/governance', to: redirect('/hub/kommons', status: 301)
  get '/governance/*path', to: redirect('/hub/kommons/%{path}', status: 301)
  get '/questions', to: redirect('/hub/kuestions', status: 301)
  get '/questions/*path', to: redirect('/hub/kuestions/%{path}', status: 301)
  # Legacy: the pre-/hub/ path (Phase 3 URL migration) and the pre-rename
  # hyphenated mount both fold into /hub/inflow. Kept indefinitely — these
  # URLs are in already-projected feed cards and in users' bookmarks.
  get '/in-flow', to: redirect('/hub/inflow', status: 301)
  get '/in-flow/*path', to: redirect('/hub/inflow/%{path}', status: 301)
  get '/hub/in-flow', to: redirect('/hub/inflow', status: 301)
  get '/hub/in-flow/*path', to: redirect('/hub/inflow/%{path}', status: 301)
  # Wachuneed legacy aliases. `/hub/wachuneed` is the canonical URL as
  # of 2026-09-07 (flipped back from `/hub/martketplace`); every prior
  # name resolves via 301 for one release. Kept indefinitely — these
  # URLs are in already-projected feed cards and in users' bookmarks.
  get '/market', to: redirect('/hub/wachuneed', status: 301)
  get '/market/*path', to: redirect('/hub/wachuneed/%{path}', status: 301)
  get '/hub/marketplace', to: redirect('/hub/wachuneed', status: 301)
  get '/hub/marketplace/*path', to: redirect('/hub/wachuneed/%{path}', status: 301)
  get '/hub/martketplace', to: redirect('/hub/wachuneed', status: 301)
  get '/hub/martketplace/*path', to: redirect('/hub/wachuneed/%{path}', status: 301)
  # The feed card's link, before it was corrected to the real detail route.
  get '/wachuneed/listing/:id', to: redirect('/hub/wachuneed/listings/%{id}', status: 301)

  # Korner framework — every korner mounts under /hub/<slug> per
  # docs/korners/adding_a_korner.md (Framework spec (v0.5)) §4. Legacy top-level paths above 301 here.
  # The Kommons Directory was called the Tree until 2026-07-18. `tree` is
  # being reserved for a future invite-lineage space, so the old path
  # redirects rather than staying a live alias.
  get '/hub/kommons/tree', to: redirect('/hub/kommons/lattice', status: 301)
  get '/hub/kommons', to: 'home#index'
  get '/hub/kommons/*path', to: 'home#index', format: false
  # Kommunity — the whole-graph 3D orb view (docs/spaces/kommunity.md).
  # SPA-only, no controller. Direct/deep-link loads land on home#index
  # which boots the SPA; features/kommunity/index.tsx handles the rest.
  # Discover and Everyone folded into Kommunity's first page (2026-11-17).
  get '/hub/kommunity/discover', to: redirect('/hub/kommunity', status: 301)
  get '/hub/kommunity/everyone', to: redirect('/hub/kommunity', status: 301)
  get '/hub/kommunity', to: 'home#index'
  get '/hub/kommunity/*path', to: 'home#index', format: false
  get '/hub/kuestions', to: 'home#index'
  get '/hub/kuestions/*path', to: 'home#index', format: false
  get '/hub/kalendar', to: 'kalendar#index'
  get '/hub/kalendar/*path', to: 'kalendar#index', format: false
  get '/hub/booth/sets/:id/embed', to: 'booth#embed'
  get '/hub/booth/sets/:id', to: 'booth#show', constraints: { id: /\d+/ }
  get '/hub/booth', to: 'booth#index'
  get '/hub/booth/samples/:id/download', to: 'booth#download_sample', constraints: { id: /\d+/ }, as: :download_booth_sample
  get '/hub/booth/*path', to: 'booth#index', format: false
  get '/hub/wachuneed', to: 'home#index'
  # Singular `listing` is what the older /market and /hub/marketplace
  # redirects produce; the detail route is `listings`.
  get '/hub/wachuneed/listing/:id', to: redirect('/hub/wachuneed/listings/%{id}', status: 301)
  # Sections folded into another page: Offered, Desired and Shops are part
  # of the one page, Requests part of Mine (2026-11-16).
  # Wachumissing and Wachugot were Desired and Mine until 2026-10-12.
  get '/hub/wachuneed/offered', to: redirect('/hub/wachuneed', status: 301)
  get '/hub/wachuneed/desired', to: redirect('/hub/wachuneed', status: 301)
  get '/hub/wachuneed/wachumissing', to: redirect('/hub/wachuneed', status: 301)
  get '/hub/wachuneed/shops', to: redirect('/hub/wachuneed', status: 301)
  get '/hub/wachuneed/requests', to: redirect('/hub/wachuneed/mine', status: 301)
  get '/hub/wachuneed/wachugot', to: redirect('/hub/wachuneed/mine', status: 301)
  get '/hub/wachuneed/*path', to: 'home#index', format: false
  get '/hub/inflow', to: 'home#index'
  get '/hub/inflow/*path', to: 'home#index', format: false
  # Krews — Phase 2 removes the legacy /hub/groups alias that Phase 1
  # kept alive for a release. The canonical route is /hub/krew.
  get '/hub/krew', to: 'home#index'
  get '/hub/krew/*path', to: 'home#index', format: false
  # Klot folded into Inflow as Your sacred moon (decisions.md, 2026-12-09).
  # Kept indefinitely: the old URL is in bookmarks.
  get '/hub/klot', to: redirect('/hub/inflow/moon', status: 301)
  get '/hub/klot/mine', to: redirect('/hub/inflow/moon', status: 301)
  get '/hub/klot/circle', to: redirect('/hub/inflow/moon/circle', status: 301)
  get '/hub/klot/settings', to: redirect('/hub/inflow/settings', status: 301)
  get '/hub/klot/*path', to: redirect('/hub/inflow/moon', status: 301)
  # Framework surfaces reached from the Ж menu — SPA-only, no controller.
  # Without these, a direct load / hard-reload of the deep link 404s.
  get '/hub/search', to: 'home#index'
  # YOU folded into Kollection as one of its apps (decisions.md,
  # 2026-11-23). Kept indefinitely: the old URL is in bookmarks.
  get '/hub/you', to: redirect('/hub/kollection', status: 301)
  get '/hub/you/*path', to: redirect('/hub/kollection', status: 301)
  # Kollection (docs/spaces/kollection.md) — SPA-only.
  get '/hub/kollection', to: 'home#index'
  get '/hub/kollection/*path', to: 'home#index', format: false
  get '/hub/freethedream', to: 'home#index'
  get '/hub/freethedream/*path', to: 'home#index', format: false
  # A Room is a Kuddle wherever people see it (decisions.md, 2026-10-27).
  get '/hub/huddle/room/:id', to: redirect('/hub/huddle/kuddle/%{id}')
  get '/hub/huddle', to: 'huddle#index'
  get '/hub/huddle/*path', to: 'huddle#index', format: false

  # Moments (KRONK moments discovery locked in alpha.313) — the models
  # + composer landed in alpha.31X. Wildcard for deep links to
  # /hub/moments/:id (viewer).
  get '/hub/moments', to: 'home#index'
  get '/hub/moments/*path', to: 'home#index', format: false
  # Albutts — shipped 2026-07-29 with a real SPA (directory + detail).
  # The wildcard lets a direct load or hard-reload of e.g.
  # /hub/albutts/albums/:id (or /hub/albutts/new) boot the SPA instead
  # of 404ing; the client router then resolves the sub-path.
  get '/hub/albutts', to: 'home#index'
  get '/hub/albutts/*path', to: 'home#index', format: false
  # Map has real lenses now (mates/treks/logger); the /*path wildcard
  # lets a direct load or hard-reload of /hub/map/<lens> boot the SPA
  # instead of 404ing (the client router then resolves the lens).
  get '/hub/map', to: 'home#index'
  get '/hub/map/*path', to: 'home#index', format: false
  # Art (2026-08-14): scaffold korner hosting the concentric dial. The
  # SPA route (features/art/index.tsx) is registered in ui/index.jsx;
  # these Rails-side mounts serve the SPA shell so a direct load or
  # hard-reload of /hub/art (or a future sub-path) boots the app
  # instead of 404ing at the Rails layer.
  get '/hub/art', to: 'home#index'
  get '/hub/art/*path', to: 'home#index', format: false
  # Kronikles (2026-09-09): scaffold korner for long-form writing. SPA
  # route registered in ui/index.jsx; these Rails-side mounts serve the
  # SPA shell so a direct load or hard-reload of /hub/kronikles (or a
  # future sub-path) boots the app instead of 404ing at Rails.
  get '/hub/kronikles', to: 'home#index'
  get '/hub/kronikles/*path', to: 'home#index', format: false
  # Cinema (2026-09-09): scaffold korner for short films. Same shape.
  get '/hub/cinema', to: 'home#index'
  get '/hub/cinema/*path', to: 'home#index', format: false
  # Karporn (2026-09-11): single-author korner for car posts.
  get '/hub/karporn', to: 'home#index'
  get '/hub/karporn/*path', to: 'home#index', format: false
  # Library (2026-12-11): books people have read, and their reflections.
  get '/hub/library', to: 'home#index'
  get '/hub/library/*path', to: 'home#index', format: false
  # Rose (2026-09-15): today's roses, gone at 3am Sydney.
  get '/hub/rose', to: 'home#index'
  get '/hub/rose/*path', to: 'home#index', format: false
  # Kompass was renamed to Map (its original Kommons-proposal name);
  # keep the old path working with a permanent redirect.
  get '/hub/kompass', to: redirect('/hub/map')

  # /hub bare — the landing grid. Ships in 2.0.0 as the third HubSwitcher
  # tab (Feed / Profile / Hub).
  get '/hub', to: 'home#index'

  # Per-korner settings pages (spec §K). Fall through to the SPA.
  get '/hub/:slug/settings', to: 'home#index', constraints: { slug: /[a-z0-9-]+/ }

  # /mates — the Mates timeline is a per-account view living at
  # `/@:handle/mates`. Bare `/mates` (typed in the address bar, /me hub
  # spoke click, etc.) is a friendlier entry that resolves to the
  # signed-in user's own timeline. Unsigned visitors bounce to sign-in
  # (via the standard Devise redirect) so they never land on a 404 they
  # can't act on.
  get '/mates', to: 'mates_shortcut#show'

  # Kronk organisation space (§O) — served at /kronk/* from markdown
  # under content/kronk/. The wordmark in the app chrome links here.
  # About / privacy / terms are named routes so existing callers
  # (`about_url`, `privacy_policy_url`, `terms_of_service_url`) keep
  # working — they now generate `/kronk/*` paths. The upstream Mastodon
  # routes (`/about`, `/privacy-policy`, `/terms-of-service`) become
  # 301 redirects to keep bookmarks and federation crawlers alive.
  get '/kronk',           to: 'kronk#show', defaults: { page: 'about' }
  get '/kronk/about',     to: 'kronk#show', defaults: { page: 'about' },   as: :about
  get '/kronk/privacy',   to: 'kronk#show', defaults: { page: 'privacy' }, as: :privacy_policy
  get '/kronk/terms',     to: 'kronk#show', defaults: { page: 'terms' },   as: :terms_of_service

  # Retired 2026-09-15 (wheel consolidation): `values` folded into
  # `about`, `contact` folded into `contributors`, `announcements`
  # retired. Preserve bookmarks + federation crawlers via 301.
  get '/kronk/values',        to: redirect('/kronk',              status: 301)
  get '/kronk/contact',       to: redirect('/kronk/contributors', status: 301)
  get '/kronk/announcements', to: redirect('/kronk',              status: 301)

  get '/kronk/:page', to: 'kronk#show', constraints: { page: %r{[a-z0-9-]+(?:/[a-z0-9-]+)?} }

  draw(:web_app)

  get '/web/(*any)', to: redirect(path: '/%{any}', status: 302), as: :web, defaults: { any: '' }, format: false

  # Legacy upstream Mastodon paths. Retired 2026-08-02 alongside the
  # signup revamp — all instance-facing HTML consolidated under
  # `/kronk/*`. 301 to preserve federation crawlers, bookmarks, and
  # links in already-sent email. `/terms-of-service/:date` (versioned
  # ToS) is squashed to the current page — versioning goes with the
  # ToS model retirement.
  get '/about',                  to: redirect('/kronk/about',   status: 301)
  get '/about/more',             to: redirect('/kronk/about',   status: 301)
  get '/privacy-policy',         to: redirect('/kronk/privacy', status: 301)
  get '/terms-of-service',       to: redirect('/kronk/terms',   status: 301)
  get '/terms-of-service/:date', to: redirect('/kronk/terms',   status: 301)
  get '/terms',                  to: redirect('/kronk/terms',   status: 301)

  match '/', via: [:post, :put, :patch, :delete], to: 'application#raise_not_found', format: false
  match '*unmatched_route', via: :all, to: 'application#raise_not_found', format: false
end
