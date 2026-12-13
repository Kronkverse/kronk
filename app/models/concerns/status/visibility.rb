# frozen_string_literal: true

module Status::Visibility
  extend ActiveSupport::Concern

  included do
    # Kronk reach ladder (docs/spaces/feed.md (The reach ladder)) — three
    # distance tiers plus a self tier, all local-only:
    #   mates (6)     — the author's mutual connections (Account#mate?)
    #   orbit (7)     — mates of mates, one hop out (Account#orbit_of?)
    #   self_only (8) — the author's own timeline only; radiates to no one
    # None are distributable, so they never federate or hit the public/tag
    # streams (see #distributable? and ActivityPub audience, which yields an
    # empty to/cc for any unmatched visibility).
    #
    # `krew` (was integer 5) is retired as a visibility value — krew is now
    # an orthogonal, additive audience axis carried by `statuses_krews`
    # (docs/decisions.md, 2026-08-10). A krew is targeted
    # independently of the reach tier; a member of any targeted krew sees the
    # status additively (StatusPolicy#show?, FanOutOnWriteService). The 5 slot
    # is left empty rather than renumbered (renumbering rewrites every row).
    enum :visibility,
         { public: 0, unlisted: 1, private: 2, direct: 3, limited: 4, mates: 6, orbit: 7, self_only: 8 },
         suffix: :visibility,
         validate: true

    scope :distributable_visibility, -> { where(visibility: %i(public unlisted)) }
    scope :list_eligible_visibility, -> { where(visibility: %i(public unlisted private)) }
    scope :not_direct_visibility, -> { where.not(visibility: :direct) }

    validates :visibility, exclusion: { in: %w(direct limited mates orbit self_only) }, if: :reblog?

    before_validation :set_visibility, unless: :visibility?
  end

  class_methods do
    def selectable_visibilities
      # Kronk-native reach ladder only (2026-08-12, Path B Phase 1B):
      # Kronkverse (`public`), Orbit, Mates, Just-me (`self_only`).
      # The Mastodon primitives (`unlisted`, `private`, `direct`,
      # `limited`) are retired from the composer — legacy rows keep
      # the values in the DB enum until Phase 2 lands the migration.
      # Krew is orthogonal (additive axis on `statuses_krews`) and
      # picked separately from the reach tier.
      visibilities.keys - %w(unlisted private direct limited)
    end
  end

  def hidden?
    !distributable?
  end

  def distributable?
    public_visibility? || unlisted_visibility?
  end

  alias sign? distributable?

  # "Only on <name>'s profile" (docs/spaces/profile.md, Posts from Mates): a
  # post written on a Mate's profile for that profile alone. Stored as
  # `self_only` with `profile_account_id` set, so it reaches no feed, and
  # StatusPolicy lets in whoever can see that profile.
  def profile_only?
    self_only_visibility? && profile_account_id.present?
  end

  # A Me post (or korner card) on its author's own profile that is for
  # Krews or people added by name: theirs alone, not quiet (decisions.md,
  # 2026-12-13, Me is quiet).
  def narrowed_on_own_profile?
    profile_account_id == account_id && (krews.exists? || granted_accounts.exists?)
  end

  private

  def set_visibility
    self.visibility ||= reblog.visibility if reblog?
    self.visibility ||= visibility_from_account
  end

  def visibility_from_account
    account.locked? ? :private : :public
  end
end
