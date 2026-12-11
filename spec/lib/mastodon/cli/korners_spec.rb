# frozen_string_literal: true

require 'rails_helper'
require 'mastodon/cli/korners'

RSpec.describe Mastodon::CLI::Korners do
  subject { cli.invoke(action, arguments, options) }

  let(:cli) { described_class.new }
  let(:arguments) { [] }
  let(:options) { {} }

  before { Kronk::KornerRegistry.reload! }

  it_behaves_like 'CLI Command'

  describe '#list' do
    let(:action) { :list }

    it 'prints a row for the kommons manifest' do
      expect { subject }.to output(/kommons/).to_stdout
    end
  end

  describe '#describe' do
    let(:action) { :describe }

    context 'with a known slug' do
      let(:arguments) { ['kommons'] }

      it 'dumps the manifest as YAML' do
        expect { subject }.to output(/slug: kommons/).to_stdout
      end
    end

    context 'with an unknown slug' do
      let(:arguments) { ['not-a-real-slug'] }

      it 'reports and exits non-zero' do
        expect { subject }.to raise_error(SystemExit) { |e| expect(e.status).to eq(1) }
          .and output(/No manifest found/).to_stdout
      end
    end
  end

  describe '#doctor' do
    let(:action) { :doctor }

    it 'prints the doctor header and exits' do
      # Exits 0 on clean state, 1 on drift — either is a valid outcome
      # depending on the test DB shape. We just verify it invokes cleanly.
      expect { subject }.to raise_error(SystemExit)
        .and output(/Korner framework doctor/).to_stdout
    end
  end

  # The URL check is the part that had to be tested by hand against a real
  # route table before it could be trusted: the first version passed
  # everything, because Rails' root catch-all matches every string you give
  # it. A check that cannot fail is worse than no check, since it reads as
  # coverage. These cases pin the behaviour that made it meaningful.
  describe 'node URL matching' do
    subject(:cli) { described_class.new }

    def match?(url, pattern)
      cli.send(:url_matches_pattern?, url, pattern)
    end

    it 'matches a literal path' do
      expect(match?('/explore', '/explore')).to be true
    end

    it 'treats differently-named params as equivalent' do
      # The registry writes /@:user/:id; the router writes /@:acct/:statusId.
      expect(match?('/@:user/:id', '/@:acct/:statusId')).to be true
    end

    # Also the guard on the catch-all case below: a bare route param matches a
    # *literal* node segment, but not a node segment that carries a literal
    # prefix of its own. The node is more specific than the route it claims.
    it 'still requires the literal part of a segment to agree' do
      expect(match?('/@:user', '/:id')).to be false
    end

    it 'rejects a path with the wrong number of segments' do
      expect(match?('/publish/extra', '/publish')).to be false
      expect(match?('/publish', '/publish/:id')).to be false
    end

    it 'accepts an absent trailing optional param' do
      expect(match?('/@:user/tagged', '/@:acct/tagged/:tagged?')).to be true
    end

    it 'matches a prefix glob for anything beneath it' do
      expect(match?('/hub/kuestions/:id', '/hub/kuestions/*path')).to be true
    end

    it 'does not let a prefix glob match a different prefix' do
      expect(match?('/hub/kalendar/:id', '/hub/kuestions/*path')).to be false
    end

    it 'rejects a renamed route' do
      expect(match?('/explore-renamed', '/explore')).to be false
    end

    # `get '/kronk/:page'` serves the surviving org-space slugs
    # (how-it-works, governance, contributors, rules — plus the
    # named privacy + terms routes). All were reported as drift for
    # as long as this check has existed, because a literal segment
    # could not match a bare param.
    it 'matches a literal segment against a catch-all route param' do
      expect(match?('/kronk/how-it-works', '/kronk/:page')).to be true
      expect(match?('/kronk/governance', '/kronk/:page')).to be true
    end

    it 'does not let a catch-all in one namespace cover another' do
      expect(match?('/hub/how-it-works', '/kronk/:page')).to be false
    end
  end

  # Restores what the catch-all fix above would otherwise have cost. Once
  # `/kronk/:page` matches any slug, the route check can no longer tell
  # `/kronk/governance` from `/kronk/gvernance` — both route, and the typo
  # renders KronkController's 404 body. For an org node, the page exists
  # if its markdown does.
  describe 'notification links' do
    subject(:cli) { described_class.new }

    it 'finds a page for every place a notification can send someone' do
      expect(cli.send(:detect_notification_link_issues)).to eq([])
    end

    it 'reads the templates it checks' do
      templates = cli.send(:notification_link_templates).map(&:last)

      expect(templates).to include('/hub/kommons/p/{proposal_id}', '/hub/kommons/p/%<id>s', "/hub/albutts/albums/\#{@album.id}")
      expect(templates.size).to be > 15
    end

    it 'catches a link to a page that does not exist' do
      checker = described_class.new
      allow(checker).to receive(:notification_link_templates).and_return([['test', '/hub/kuestions/q/{question_id}']])

      expect(checker.send(:detect_notification_link_issues)).to eq(["test: notification link '/hub/kuestions/q/{question_id}' matches no page"])
    end

    it 'counts the pages a space routes for itself' do
      expect(cli.send(:react_route_paths)).to include('/hub/albutts/albums/:id')
    end
  end

  # Nudges lists what it listens for under `event:`, not `name:`. The check
  # read only `name:`, so it never looked at Nudges, the main listener.
  describe 'events nobody declares' do
    subject(:cli) { described_class.new }

    let(:emitter)  { instance_double(Kronk::KornerRegistry::Manifest, slug: 'a', emits: ['a.thing.happened'], listens: []) }
    let(:listener) { instance_double(Kronk::KornerRegistry::Manifest, slug: 'nudges', emits: [], listens: [{ 'event' => 'a.thing.happened' }, { 'event' => 'a.typo' }]) }

    it "reads a listener's `event:` entries" do
      expect(cli.send(:detect_orphan_listens, [emitter, listener])).to eq(["nudges: listens for 'a.typo' but no manifest emits it"])
    end

    it 'finds every event the real manifests listen for declared somewhere' do
      expect(cli.send(:detect_orphan_listens, Kronk::KornerRegistry.all)).to eq([])
    end
  end

  describe 'org space content backing' do
    subject(:cli) { described_class.new }

    def missing?(url, lifecycle: 'live', bucket: 'kronk')
      node = instance_double(Kronk::NodeRegistry::Node, url: url, lifecycle: lifecycle, bucket: bucket)
      cli.send(:org_page_missing?, node)
    end

    it 'accepts an org node whose markdown ships' do
      expect(missing?('/kronk/governance')).to be false
    end

    it 'resolves the bare /kronk url to about.md' do
      # The route supplies `defaults: { page: 'about' }`.
      expect(missing?('/kronk')).to be false
    end

    it 'reports an org node with no markdown behind it' do
      expect(missing?('/kronk/nonexistent-page')).to be true
    end

    it 'ignores nodes outside the org bucket' do
      # /hub/* is mounted by React, not read off disk.
      expect(missing?('/hub/kalendar', bucket: 'hub')).to be false
    end

    it 'ignores a node that does not claim to be live yet' do
      expect(missing?('/kronk/nonexistent-page', lifecycle: 'soon')).to be false
    end
  end

  # L10 (Korner Standard §3): a manifest may only declare notification types
  # that are actually registered, with a subject that resolves to a model.
  # Built on a synthetic manifest so it stays stable once the real Kommons
  # types are registered in Phase 5.7.
  describe 'L10 notification conformance' do
    subject(:cli) { described_class.new }

    def issues_for(notifications)
      manifest = Kronk::KornerRegistry::Manifest.new(
        slug: 'testkorner',
        enforced: true,
        security: { 'visibility_scopes' => %w(public) },
        notifications: notifications
      )
      cli.send(:detect_conformance_issues, manifest)
    end

    it 'flags a declared type that is not a registered Notification type' do
      issues = issues_for([{ 'name' => 'totally_made_up', 'subject_type' => 'proposal' }])
      expect(issues).to include(a_string_matching(/L10 notification type 'totally_made_up' is not registered/))
    end

    it 'accepts a registered type with a resolvable subject' do
      issues = issues_for([{ 'name' => 'proposal_status_changed', 'subject_type' => 'proposal' }])
      expect(issues).to all(satisfy { |line| line.exclude?('L10') })
    end

    it 'flags a registered type whose subject_type resolves to no model' do
      issues = issues_for([{ 'name' => 'proposal_status_changed', 'subject_type' => 'not_a_model' }])
      expect(issues).to include(a_string_matching(/L10 notification type 'proposal_status_changed' subject_type 'not_a_model' resolves to no model/))
    end

    it 'ignores notifications on a non-enforced manifest' do
      manifest = Kronk::KornerRegistry::Manifest.new(
        slug: 'testkorner', enforced: false,
        notifications: [{ 'name' => 'totally_made_up' }]
      )
      expect(cli.send(:detect_conformance_issues, manifest)).to all(satisfy { |line| line.exclude?('L10') })
    end

    it 'points an unregistered type at both escape hatches' do
      issues = issues_for([{ 'name' => 'totally_made_up' }]).join

      expect(issues).to match(/delivery: nudge/).and match(/planned: true/)
    end

    # `delivery: nudge` — the notification is carried on the Kronk::KornerEvents
    # bus rather than the legacy Notification store, so requiring registration
    # would report correct wiring as broken.
    context 'with delivery: nudge' do
      it 'accepts an event that is both published and consumed' do
        # albutts.album.new_photo: published by AlbumPhoto, consumed by the
        # hand-wired subscriber in nudges_event_bus.rb.
        issues = issues_for([{ 'name' => 'album_new_photo', 'delivery' => 'nudge', 'event' => 'albutts.album.new_photo' }])

        expect(issues).to all(satisfy { |line| line.exclude?('L10') })
      end

      it 'flags delivery: nudge with no event named' do
        expect(issues_for([{ 'name' => 'x', 'delivery' => 'nudge' }]))
          .to include(a_string_matching(/no `event:`/))
      end

      it 'flags an event nothing publishes' do
        expect(issues_for([{ 'name' => 'x', 'delivery' => 'nudge', 'event' => 'nobody.publishes.this' }]))
          .to include(a_string_matching(/nothing publishes/))
      end

      # huddle.started IS published by HuddleSession but nothing listens for it.
      # This is the "fires into the void" case and the reason the consumed half
      # of the check exists — without it, declaring a published-but-unheard
      # event would read as conformant.
      it 'flags an event that is published but consumed by nobody' do
        expect(issues_for([{ 'name' => 'x', 'delivery' => 'nudge', 'event' => 'huddle.started' }]))
          .to include(a_string_matching(/nothing consumes/))
      end
    end

    # `planned: true` — declared so the settings UI can offer the push toggle,
    # but nothing delivers it yet. Warning, never gating (mirrors L4 cards).
    context 'with planned: true' do
      def planned_warnings_for(notifications)
        manifest = Kronk::KornerRegistry::Manifest.new(
          slug: 'testkorner', enforced: true, notifications: notifications
        )
        cli.send(:detect_planned_notification_warnings, manifest)
      end

      it 'does not gate' do
        expect(issues_for([{ 'name' => 'totally_made_up', 'planned' => true }]))
          .to all(satisfy { |line| line.exclude?('L10') })
      end

      it 'warns instead' do
        expect(planned_warnings_for([{ 'name' => 'totally_made_up', 'planned' => true }]))
          .to include(a_string_matching(/declared planned/))
      end

      it 'stays silent for an entry that is not planned' do
        expect(planned_warnings_for([{ 'name' => 'proposal_status_changed' }])).to be_empty
      end
    end
  end

  # L11 (Korner Standard §3): the mounted feature file must not
  # duplicate the Frame's chrome slots. These pin the pattern-matching
  # behaviour of `frame_parasite_warnings` — the pure body of the
  # check, decoupled from ui/index.jsx and async-components.js lookups.
  describe 'L11 Frame parasite detection' do
    subject(:cli) { described_class.new }

    let(:manifest) do
      Kronk::KornerRegistry::Manifest.new(
        slug: 'testkorner',
        tagline: 'Celebrating the cycle which brought us all to this world.',
        views: [{ 'key' => 'mine', 'label' => 'Mine' }, { 'key' => 'circle', 'label' => 'Circle' }]
      )
    end

    def warnings_for(source, manifest_override = manifest)
      cli.send(:frame_parasite_warnings, manifest_override, source, 'features/testkorner/index.tsx')
    end

    it 'flags a top-level <h1> hero' do
      source = "return (<Stage><h1 className='hero'>TestKorner</h1></Stage>);"
      expect(warnings_for(source)).to include(a_string_matching(/L11 <h1>/))
    end

    it 'flags role="tablist" when the manifest declares views' do
      source = "<div role='tablist'><button role='tab'>Mine</button></div>"
      expect(warnings_for(source)).to include(a_string_matching(/L11 tab UI/))
    end

    it 'does not flag role="tablist" when the manifest has no views' do
      no_views = Kronk::KornerRegistry::Manifest.new(slug: 'testkorner', views: [])
      source = "<div role='tablist'></div>"
      expect(warnings_for(source, no_views)).to all(satisfy { |line| line.exclude?('L11 tab UI') })
    end

    it 'flags the tagline literal being inlined in the source' do
      source = '<p>Celebrating the cycle which brought us all to this world.</p>'
      expect(warnings_for(source)).to include(a_string_matching(/L11 tagline literal/))
    end

    it 'ignores the tagline literal when it appears only inside a block comment' do
      source = "/* Celebrating the cycle which brought us all to this world. */\n<div />"
      expect(warnings_for(source)).to all(satisfy { |line| line.exclude?('L11 tagline literal') })
    end

    it 'ignores the tagline literal when it appears only inside a line comment' do
      source = "// Celebrating the cycle which brought us all to this world.\n<div />"
      expect(warnings_for(source)).to all(satisfy { |line| line.exclude?('L11 tagline literal') })
    end

    it 'returns nothing for a clean Frame-adherent source' do
      source = <<~JSX
        export const K: React.FC = () => (
          <Stage label='TestKorner'><div className='testkorner'>content</div></Stage>
        );
      JSX
      expect(warnings_for(source)).to be_empty
    end

    it 'skips core spaces entirely' do
      core_manifest = Kronk::KornerRegistry::Manifest.new(
        slug: 'testcore', core: true, tagline: 'ignored', views: []
      )
      expect(cli.send(:detect_frame_parasites, core_manifest)).to be_empty
    end
  end

  # The core-space counterpart to L11 (see korners.rb
  # `core_space_header_warnings`). Core-space landing components don't
  # go through <AutoSpaceHeader>, so the risk is the opposite of the
  # korner one: instead of DOUBLING the Frame's title, a core space can
  # HAND-ROLL one that drifts from its manifest. These specs pin the
  # pattern-matching body of the check on synthetic source.
  describe 'core-space header drift detection' do
    subject(:cli) { described_class.new }

    let(:manifest) do
      Kronk::KornerRegistry::Manifest.new(
        slug: 'testcore', core: true, views: []
      )
    end

    def warnings_for(source, manifest_override = manifest)
      cli.send(:core_space_header_warnings, manifest_override, source, 'features/testcore/index.tsx')
    end

    it 'flags a hand-rolled space-header__title without a SpaceHeader import' do
      source = <<~JSX
        export const K = () => (
          <div>
            <header className='space-header'>
              <h1 className='space-header__title'>Testcore</h1>
              <p className='space-header__tagline'>Hardcoded.</p>
            </header>
          </div>
        );
      JSX
      expect(warnings_for(source)).to include(a_string_matching(/L11 core space hand-rolls/))
    end

    it 'is silent when the component imports SpaceHeader' do
      source = <<~JSX
        import { SpaceHeader } from 'mastodon/components/space_header';
        export const K = () => (
          <div><SpaceHeader slug='testcore' /></div>
        );
      JSX
      expect(warnings_for(source)).to be_empty
    end

    it 'is silent when the component imports AutoSpaceHeader' do
      source = <<~JSX
        import { AutoSpaceHeader } from 'mastodon/components/auto_space_header';
        export const K = () => (
          <div><AutoSpaceHeader /></div>
        );
      JSX
      expect(warnings_for(source)).to be_empty
    end

    it 'is silent when the source never mentions space-header__title' do
      source = '<div>plain content</div>'
      expect(warnings_for(source)).to be_empty
    end

    it 'ignores hits inside block comments' do
      source = <<~JSX
        /* <h1 className='space-header__title'>example</h1> */
        <div />
      JSX
      expect(warnings_for(source)).to be_empty
    end

    it 'returns [] for a non-core manifest via detect_core_space_header_drift' do
      non_core = Kronk::KornerRegistry::Manifest.new(slug: 'testkorner', views: [])
      expect(cli.send(:detect_core_space_header_drift, non_core)).to be_empty
    end
  end

  # The /hub/<slug> Rails mount check (see korners.rb
  # `missing_hub_route_warnings`). Every SPA-served korner needs an
  # explicit routes.rb entry mounting its /hub/<slug> on home#index
  # (or a controller). Missing the mount 404s at Rails before the
  # SPA can pick up the client route — the Art (2026-08-14) failure.
  describe 'hub-route mount detection' do
    subject(:cli) { described_class.new }

    def warnings_for(routes, mount = '/hub/testkorner')
      cli.send(:missing_hub_route_warnings, mount, routes)
    end

    it 'flags a mount with no routes.rb entry' do
      routes = "get '/hub/other', to: 'home#index'"
      expect(warnings_for(routes)).to include(a_string_matching(%r{L5 no routes.rb mount for '/hub/testkorner'}))
    end

    it 'is silent when the bare mount is declared' do
      routes = "get '/hub/testkorner', to: 'home#index'"
      expect(warnings_for(routes)).to be_empty
    end

    it 'is silent when only the /*path wildcard mount is declared' do
      routes = "get '/hub/testkorner/*path', to: 'home#index', format: false"
      expect(warnings_for(routes)).to be_empty
    end

    it 'accepts double-quoted path declarations' do
      routes = %(get "/hub/testkorner", to: "home#index")
      expect(warnings_for(routes)).to be_empty
    end

    it 'accepts a controller other than home#index' do
      routes = "get '/hub/testkorner', to: 'testkorner#index'"
      expect(warnings_for(routes)).to be_empty
    end

    it 'is not fooled by a substring match on another slug' do
      # `/hub/testkorneractually` should not satisfy `/hub/testkorner`.
      routes = "get '/hub/testkorneractually', to: 'home#index'"
      expect(warnings_for(routes)).to include(a_string_matching(/L5 no routes.rb mount/))
    end

    it 'skips core spaces via detect_missing_hub_route' do
      core_manifest = Kronk::KornerRegistry::Manifest.new(
        slug: 'testcore', core: true
      )
      expect(cli.send(:detect_missing_hub_route, core_manifest)).to be_empty
    end

    it 'skips portal korners via detect_missing_hub_route' do
      portal_manifest = Kronk::KornerRegistry::Manifest.new(
        slug: 'testportal',
        portal: { 'url' => 'https://example.com/' }
      )
      expect(cli.send(:detect_missing_hub_route, portal_manifest)).to be_empty
    end
  end

  # Composer conformance (docs/decisions.md 2026-08-12): every
  # `*composer*.tsx` under `features/**/` must wrap in the shared
  # `<ComposeShell>` and not roll its own portal, openModal dispatch,
  # or local <ComposeFab>. These pin the pattern-matching body of the
  # check on synthetic source — decoupled from the real feature tree.
  describe 'composer conformance detection' do
    subject(:cli) { described_class.new }

    def warnings_for(source, rel_path = 'app/javascript/mastodon/features/testkorner/testkorner_composer.tsx')
      cli.send(:composer_conformance_warnings, source, rel_path)
    end

    it 'passes a clean ComposeShell-wrapped composer' do
      source = <<~JSX
        import { ComposeShell } from 'mastodon/components/compose_shell';
        export const TestkornerComposer: React.FC = () => (
          <ComposeShell korner='testkorner' label='Do the thing' submitLabel='Do' onSubmit={fn} onCancel={fn}>
            <div>fields</div>
          </ComposeShell>
        );
      JSX
      expect(warnings_for(source)).to be_empty
    end

    it 'flags a composer with no ComposeShell import' do
      source = "export const Composer = () => (<div className='my-composer'><form /></div>);"
      expect(warnings_for(source)).to include(a_string_matching(/no ComposeShell import/))
    end

    it 'flags a composer that calls createPortal directly' do
      source = <<~JSX
        import { createPortal } from 'react-dom';
        import { ComposeShell } from 'mastodon/components/compose_shell';
        export const Composer = () => createPortal(<ComposeShell />, document.body);
      JSX
      expect(warnings_for(source)).to include(a_string_matching(/createPortal directly/))
    end

    it 'flags a composer that dispatches openModal' do
      source = <<~JSX
        import { ComposeShell } from 'mastodon/components/compose_shell';
        export const Composer = () => {
          dispatch(openModal({ modalType: 'FOO' }));
          return <ComposeShell />;
        };
      JSX
      expect(warnings_for(source)).to include(a_string_matching(/dispatches openModal/))
    end

    it 'flags a composer that renders a local <ComposeFab>' do
      source = <<~JSX
        import { ComposeShell } from 'mastodon/components/compose_shell';
        import { ComposeFab } from 'mastodon/components/compose_fab';
        export const Composer = () => (
          <>
            <ComposeFab korner='testkorner' />
            <ComposeShell />
          </>
        );
      JSX
      expect(warnings_for(source)).to include(a_string_matching(/local <ComposeFab>/))
    end

    it 'does not flag createPortal / openModal / ComposeFab when only quoted in a block comment' do
      source = <<~JSX
        import { ComposeShell } from 'mastodon/components/compose_shell';
        /* Historical: was createPortal + openModal + <ComposeFab />. */
        export const Composer = () => (<ComposeShell />);
      JSX
      expect(warnings_for(source)).to be_empty
    end

    it 'does not flag ComposeFab appearing only as a plain word (no JSX)' do
      # `ComposeFab` in prose (a doc comment reference to the primitive)
      # should not be mistaken for a render. The check gates on the JSX
      # angle-bracket form.
      source = <<~JSX
        import { ComposeShell } from 'mastodon/components/compose_shell';
        // ComposeFab lives at components/compose_fab.tsx — no local render.
        export const Composer = () => (<ComposeShell />);
      JSX
      expect(warnings_for(source)).to be_empty
    end

    # The block-comment case above was covered from the start; a TRAILING line
    # comment was not, and used to survive `strip_jsx_comments` (which only
    # matched `^\s*//`). So the check fired on a developer's own note about
    # what they had removed.
    it 'does not flag a violation quoted in a trailing line comment' do
      source = <<~JSX
        import { ComposeShell } from 'mastodon/components/compose_shell';
        export const Composer = () => (<ComposeShell />); // was createPortal + openModal + <ComposeFab />
      JSX
      expect(warnings_for(source)).to be_empty
    end

    # Guards the guard: stripping line comments must not eat the rest of a
    # line after a URL in a string, or a real violation sitting after one
    # would go unreported — a false negative, which is the worse failure.
    it 'still flags a violation that follows a URL on the same line' do
      source = <<~JSX
        import { ComposeShell } from 'mastodon/components/compose_shell';
        import { ComposeFab } from 'mastodon/components/compose_fab';
        export const Composer = () => (<><a href='https://kronk.info/help' /><ComposeFab /><ComposeShell /></>);
      JSX
      expect(warnings_for(source)).to include(a_string_matching(/local <ComposeFab>/))
    end
  end

  # Cross-korner attachments (docs/korners/adding_a_korner.md (Korner attachments)): every
  # `attaches` entry on korner A pointing at B/kind K must have a matching
  # `accepts` entry on B (from: A or '*'). Synthetic manifests so the check
  # pins behaviour rather than the current opt-in state of shipped korners.
  describe 'attachment consent' do
    subject(:cli) { described_class.new }

    def manifest(slug, attaches: [], accepts: [])
      Kronk::KornerRegistry::Manifest.new(slug: slug, attaches: attaches, accepts: accepts)
    end

    def issues_for(*manifests)
      cli.send(:detect_attachment_consent_issues, manifests)
    end

    it 'passes when both sides agree' do
      source = manifest('a', attaches: [{ 'to' => 'b', 'kind' => 'spawn' }])
      target = manifest('b', accepts: [{ 'from' => 'a', 'kind' => 'spawn' }])
      expect(issues_for(source, target)).to be_empty
    end

    it 'flags a source that attaches to a target that does not accept' do
      source = manifest('a', attaches: [{ 'to' => 'b', 'kind' => 'spawn' }])
      target = manifest('b', accepts: [])
      expect(issues_for(source, target)).to include(a_string_matching(/a: attaches to 'b'.*does not accept/))
    end

    it 'flags a source pointing at a missing target manifest' do
      source = manifest('a', attaches: [{ 'to' => 'nowhere', 'kind' => 'spawn' }])
      expect(issues_for(source)).to include(a_string_matching(/names target 'nowhere'/))
    end

    it 'accepts a target wildcard on the accepting side' do
      source = manifest('a', attaches: [{ 'to' => 'b', 'kind' => 'link' }])
      target = manifest('b', accepts: [{ 'from' => '*', 'kind' => 'link' }])
      expect(issues_for(source, target)).to be_empty
    end

    it 'ignores a wildcard target on the source side' do
      # A wildcard target has nothing to cross-check — every accepting
      # korner will independently satisfy or not.
      source = manifest('a', attaches: [{ 'to' => '*', 'kind' => 'reference' }])
      expect(issues_for(source)).to be_empty
    end

    it 'requires the kind to match' do
      source = manifest('a', attaches: [{ 'to' => 'b', 'kind' => 'spawn' }])
      target = manifest('b', accepts: [{ 'from' => 'a', 'kind' => 'link' }])
      expect(issues_for(source, target)).to include(a_string_matching(/does not accept/))
    end
  end

  # The `konnect:` block (Kronk::KornerKonnect, decisions.md 2026-10-23): its
  # shape, `make:` needing a composer, and `effects:` matching the pairs
  # Kronk::AttachmentEffects acts on, both ways.
  describe 'konnect block' do
    before do
      stub_const('Kronk::PairLinks', Module.new)
      allow(Kronk::AttachmentEffects).to receive(:handlers).and_return({ %w(a b) => Kronk::PairLinks })
    end

    def manifest(slug, konnect: nil, compose: { 'label' => 'New one', 'route' => "/hub/#{slug}/composer" }, no_attachments: nil)
      Kronk::KornerRegistry::Manifest.new(slug: slug, konnect: konnect, compose: compose, no_attachments: no_attachments)
    end

    def effect(with, does = 'Something follows.')
      { 'with' => with, 'does' => does }
    end

    def issues_for(*manifests)
      Kronk::KornerKonnect.issues(manifests)
    end

    it 'passes when the handled pair is listed on one side' do
      expect(issues_for(manifest('a', konnect: { 'make' => true, 'effects' => [effect('b')] }), manifest('b'))).to be_empty
    end

    it 'passes when the pair is listed on both sides' do
      expect(issues_for(manifest('a', konnect: { 'effects' => [effect('b')] }), manifest('b', konnect: { 'effects' => [effect('a')] }))).to be_empty
    end

    # decisions.md, 2026-10-26: four records called Ember read the same
    # unless each says what it is.
    it 'fails a korner that takes links without a noun for its records' do
      takes_links = Kronk::KornerRegistry::Manifest.new(slug: 'c', konnect: { 'make' => false, 'kind' => 'work', 'to' => {} }, accepts: [{ 'from' => '*', 'kind' => 'link' }])
      named = Kronk::KornerRegistry::Manifest.new(slug: 'd', konnect: { 'noun' => 'thing', 'kind' => 'work', 'to' => {} }, accepts: [{ 'from' => '*', 'kind' => 'link' }])

      expect(issues_for(takes_links, named, manifest('a', konnect: { 'effects' => [effect('b')] }), manifest('b')))
        .to contain_exactly(a_string_matching(/c: takes links but has no `konnect.noun`/))
    end

    # The Konnect grid (Kronk::KonnectGrid, decisions.md 2026-11-08).
    describe 'the grid' do
      def taker(slug, konnect)
        Kronk::KornerRegistry::Manifest.new(slug: slug, konnect: { 'noun' => 'thing' }.merge(konnect), accepts: [{ 'from' => '*', 'kind' => 'link' }])
      end

      def grid_issues(*manifests)
        issues_for(*manifests, manifest('a', konnect: { 'effects' => [effect('b')] }), manifest('b'))
      end

      it 'passes a korner with a kind and where it Konnects' do
        expect(grid_issues(taker('c', 'kind' => 'work', 'to' => { 'd' => 'space' }), taker('d', 'kind' => 'group', 'to' => {}))).to be_empty
      end

      it 'fails a korner that takes links with no row in the grid' do
        issues = grid_issues(taker('c', {}))
        expect(issues).to include(a_string_matching(/c: takes links but has no `konnect.kind`/), a_string_matching(/c: takes links but has no `konnect.to`/))
      end

      it 'fails an unknown kind, an unknown mode, itself and a korner with no manifest' do
        issues = grid_issues(taker('c', 'kind' => 'thing', 'to' => { 'c' => 'link', 'd' => 'maybe', 'nowhere' => 'link' }), taker('d', 'kind' => 'group', 'to' => {}))
        expect(issues).to include(
          a_string_matching(/c: `konnect.kind` must be one of/),
          a_string_matching(/c: `konnect.to.c`: a korner doesn.t Konnect to itself/),
          a_string_matching(/c: `konnect.to.d` must be `space` or `link`/),
          a_string_matching(/c: `konnect.to.nowhere` names a korner with no manifest/)
        )
      end
    end

    it 'fails a noun that is not a word' do
      expect(issues_for(manifest('a', konnect: { 'noun' => ' ', 'effects' => [effect('b')] }), manifest('b')))
        .to include(a_string_matching(/a: `konnect.noun` must be a non-empty string/))
    end

    it 'fails a handled pair that neither manifest lists' do
      expect(issues_for(manifest('a'), manifest('b'))).to include(a_string_matching(/a ↔ b: .*Kronk::PairLinks.*neither manifest lists it/))
    end

    it 'fails an effect for a pair with no handler' do
      issues = issues_for(manifest('a', konnect: { 'effects' => [effect('b'), effect('c')] }), manifest('b'), manifest('c'))
      expect(issues).to include(a_string_matching(/a: `konnect.effects\[1\]` lists `with: c`, but Kronk::AttachmentEffects has no handler for a ↔ c/))
    end

    it 'fails an effect naming a korner with no manifest' do
      issues = issues_for(manifest('a', konnect: { 'effects' => [effect('b'), effect('nowhere')] }), manifest('b'))
      expect(issues).to include(a_string_matching(/names `with: nowhere`, which has no manifest/))
    end

    it 'fails an effect without a sentence' do
      issues = issues_for(manifest('a', konnect: { 'effects' => [{ 'with' => 'b' }] }), manifest('b'))
      expect(issues).to include(a_string_matching(/needs `does:`/))
    end

    it 'fails make: true without a compose route' do
      issues = issues_for(manifest('a', konnect: { 'make' => true, 'effects' => [effect('b')] }, compose: nil), manifest('b'))
      expect(issues).to include(a_string_matching(/a: `konnect.make: true` needs a `konnect.route` or a `compose.route`/))
    end

    it 'takes make: true with its own route and label instead of compose' do
      konnect = { 'make' => true, 'route' => '/hub/a/places/new', 'label' => 'New place', 'effects' => [effect('b')] }
      expect(issues_for(manifest('a', konnect: konnect, compose: nil), manifest('b'))).to be_empty
    end

    it 'fails a route that is not a path' do
      konnect = { 'make' => true, 'route' => 'places/new', 'effects' => [effect('b')] }
      expect(issues_for(manifest('a', konnect: konnect), manifest('b'))).to include(a_string_matching(/`konnect.route` must be a path/))
    end

    it 'fails make: true on a korner that takes no links' do
      issues = issues_for(manifest('a', konnect: { 'make' => true, 'effects' => [effect('b')] }, no_attachments: 'Gone in a day.'), manifest('b'))
      expect(issues).to include(a_string_matching(/takes no links/))
    end

    it 'fails a malformed block' do
      expect(issues_for(manifest('a', konnect: 'yes'), manifest('b', konnect: { 'effects' => [effect('a')] })))
        .to include(a_string_matching(/a: `konnect:` must be a mapping/))
      expect(issues_for(manifest('a', konnect: { 'make' => 'yes', 'spawn' => true, 'effects' => [effect('b')] }), manifest('b')))
        .to include(a_string_matching(/`konnect.make` must be true or false/), a_string_matching(/unknown key `spawn`/))
      expect(issues_for(manifest('a', konnect: { 'effects' => effect('b') }), manifest('b')))
        .to include(a_string_matching(/`konnect.effects` must be a list/))
    end
  end

  describe 'konnect blocks in the real manifests' do
    before { Kronk::KornerRegistry.reload! }

    it 'lists every pair Kronk::AttachmentEffects acts on, and only those' do
      issues = Kronk::KornerKonnect.issues(Kronk::KornerRegistry.all)
      expect(issues).to be_empty, issues.join("\n")
    end

    it 'names the records of every korner that takes links' do
      takers = Kronk::KornerRegistry.all.select { |m| Array(m.accepts).any? { |e| e.is_a?(Hash) && e['kind'].to_s == 'link' } }
      expect(takers.to_h { |m| [m.slug, m.konnect&.dig('noun')] }).to eq(
        'albutts' => 'album', 'art' => 'art piece', 'booth' => 'set', 'cinema' => 'film', 'freethedream' => 'projekt',
        'huddle' => 'Kuddle', 'kalendar' => 'event', 'karporn' => 'kar', 'kommons' => 'proposal', 'krew' => 'Krew',
        'kronikles' => 'kronikle', 'kuestions' => 'Kuestion', 'library' => 'book', 'map' => 'place', 'wachuneed' => 'listing'
      )
    end

    it 'offers "New …" from the korners whose composers Konnect what they make' do
      makers = Kronk::KornerRegistry.all.select { |m| m.konnect.is_a?(Hash) && m.konnect['make'] == true }.map(&:slug)
      expect(makers).to contain_exactly('albutts', 'art', 'booth', 'cinema', 'freethedream', 'huddle', 'kalendar', 'karporn', 'kommons', 'krew',
                                        'kronikles', 'kuestions', 'wachuneed')
    end
  end
end
