# frozen_string_literal: true

# Reachable — shared audience logic for korner content whose reach is the
# platform ladder (public / mates / orbit / self_only) PLUS an orthogonal,
# ADDITIVE krew axis: members of any krew the item targets see it regardless of
# its reach tier (docs/spaces/feed.md (The reach ladder); krew orthogonal-axis
# migration 2026-08-10). Extracted so the visibility RULE lives in one place —
# Moment and Album share it, and a future korner post-type gets correct
# visibility by including this + supplying the small adapter below.
#
# An including model must:
#   * declare `enum :visibility` (any prefix/suffix) with at least the four
#     reach values `public / mates / orbit / self_only`;
#   * implement the adapter — the owner column/accessors and the krew hooks:
#       def reachable_owner_id            # the author account id
#       def reachable_owner               # the author account
#       def reachable_krew_member?(viewer) # is viewer in a krew this targets?
#       def self.reachable_owner_column   # :account_id / :owner_id
#       def self.reachable_krew_scope(krew_ids) # items targeting any krew_ids
#
# Reach semantics: mates = mutual follows of the owner; orbit = mates +
# mates-of-mates; public = everyone; self_only = owner only. Krew is additive
# and independent of the tier.
#
# **Me is quiet** (decisions.md, 2026-12-13): on a model with a `quiet`
# column, a record set to `self_only` from now on is marked quiet and seen
# by whoever can see its owner's profile, less anyone kept out. Older Me
# records are not quiet and stay the owner's. Me with Krews or people
# chosen by name (`reachable_narrowed_scope`) is theirs alone, as before.
# A Me that "Same as" forces on a follower (Kronk::Audience) is not quiet.
# Its feed card goes on the owner's profile with it (Status#profile_only?).
#
# Distinct from ProfileVisibility (no krew,
# members-only "public") — profile content speaks its own dialect.
module Reachable
  extend ActiveSupport::Concern

  included do
    before_save :mark_quiet, if: -> { has_attribute?(:quiet) && (new_record? || will_save_change_to_visibility?) }
    after_save :move_card_with_quiet, if: -> { has_attribute?(:quiet) && saved_change_to_quiet? }
  end

  # Is this item visible to `viewer` (nil = logged-out)? Owner always sees it.
  def visible_to?(viewer)
    return true if viewer && viewer.id == reachable_owner_id
    # A suspended owner's items are gone for everyone else, and an owner who
    # blocked the viewer is hidden from them whatever the reach or Krew.
    return false if reachable_owner.unavailable?
    return false if viewer && reachable_owner.blocking?(viewer)
    return false if reachable_kept_out?(viewer) # a person kept out, over every way in
    return true if reachable_krew_member?(viewer) # additive krew
    return true if reachable_chosen?(viewer) # additive people, if the model has them
    return true if quiet_me? && reachable_owner.profile_visible_to?(viewer)

    case visibility
    when 'public' then true
    when 'mates'  then reachable_mate?(viewer)
    when 'orbit'  then reachable_orbit?(viewer)
    else false # self_only — owner-only, already handled above
    end
  end

  # Me, quiet: on the owner's profile, in no feed (see the top).
  def quiet_me?
    has_attribute?(:quiet) && quiet? && visibility.to_s == 'self_only' &&
      !self.class.reachable_narrowed_scope.exists?(id: id)
  end

  private

  def mark_quiet
    self.quiet = visibility.to_s == 'self_only' && !Kronk::Audience.follow_writing?(self)
  end

  # The feed card is the record's: on the owner's profile while it is quiet.
  def move_card_with_quiet
    return unless has_attribute?(:status_id) && status_id.present?

    Status.where(id: status_id).update_all(profile_account_id: quiet? ? reachable_owner_id : nil)
  end

  # People chosen by name, on top of the tier (an album's, Album). None here.
  def reachable_chosen?(_viewer)
    false
  end

  # People kept out by name (Kronk::PeopleAudience). None here.
  def reachable_kept_out?(_viewer)
    false
  end

  def reachable_mate?(viewer)
    viewer.present? && viewer.mates.exists?(id: reachable_owner_id)
  end

  def reachable_orbit?(viewer)
    return false if viewer.nil?

    reachable_mate?(viewer) || viewer.orbit_of?(reachable_owner)
  end

  class_methods do
    # Records whose Me is for Krews or people chosen by name, so not quiet.
    def reachable_narrowed_scope
      scope = where(id: reachable_krew_scope(Krew.select(:id)).select(:id))
      return scope unless include?(Kronk::PeopleAudience)

      scope.or(where(id: RecordPerson.added.where(korner_slug: attachment_source_slug).select(:record_id)))
    end

    # Owners whose profile `viewer` can see (Account#profile_visible_to?).
    def reachable_profile_owners(viewer, mate_ids, mates_of_mates)
      Account.where(profile_visibility: :public)
             .or(Account.where(profile_visibility: %i(mates orbit), id: mate_ids))
             .or(Account.where(profile_visibility: :orbit, id: mates_of_mates))
             .or(Account.where(id: viewer.id))
             .select(:id)
    end

    # Items visible to `viewer`, as a chainable relation. Reach tiers via the
    # owner column + follow graph; krew additively via the model's krew scope.
    def visible_to(viewer)
      col = reachable_owner_column
      gone = Account.where.not(suspended_at: nil).select(:id)
      return where(visibility: :public).where.not(col => gone) if viewer.nil?

      mate_ids       = viewer.mates.select(:id)
      mates_of_mates = Account.where(id: Follow.where(account_id: mate_ids).select(:target_account_id))
                              .where(id: Follow.where(target_account_id: mate_ids).select(:account_id))
                              .where.not(id: viewer.id)
                              .select(:id)

      blocking_viewer = Block.where(target_account_id: viewer.id).select(:account_id)

      # Orbit is Mates plus their Mates, so a direct Mate's Orbit items are
      # in it too (visible_to? already said so; the list used to miss them).
      seen = where(col => viewer.id)
             .or(where(visibility: :public))
             .or(where(visibility: :mates).where(col => mate_ids))
             .or(where(visibility: :orbit).where(col => mate_ids))
             .or(where(visibility: :orbit).where(col => mates_of_mates))
             .or(reachable_krew_scope(viewer.krews.select(:id)))
      # People chosen by name, for a model that has them (Album).
      seen = seen.or(reachable_chosen_scope(viewer)) if respond_to?(:reachable_chosen_scope)
      # Me, quiet: whoever can see the owner's profile.
      if column_names.include?('quiet')
        seen = seen.or(where(visibility: :self_only, quiet: true)
                         .where(col => reachable_profile_owners(viewer, mate_ids, mates_of_mates))
                         .where.not(id: reachable_narrowed_scope.select(:id)))
      end
      # And people kept out by name, over every way in (never the owner).
      seen = seen.where.not(id: reachable_kept_out_scope(viewer)) if respond_to?(:reachable_kept_out_scope)
      seen
        .where.not(col => gone)
        .where.not(col => blocking_viewer)
    end
  end
end
