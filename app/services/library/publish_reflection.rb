# frozen_string_literal: true

# Library::PublishReflection — makes a reflection's feed post, which is
# also its audience (LibraryReflection#visible_to?): the reach, Krews and
# people chosen in the composer go onto the post and nowhere else. One post
# per reflection; an edit doesn't post again. Idempotent.
#
# Never call this inside a transaction: PostStatusService then misses home
# feeds (CLAUDE.md, Building a korner).
module Library
  class PublishReflection
    VISIBILITIES = %w(public orbit mates self_only).freeze

    def initialize(reflection, visibility:, krew_ids: [], audience_grant_ids: [], audience_exclude_ids: [])
      @reflection = reflection
      @visibility = visibility.to_s.presence_in(VISIBILITIES) || 'public'
      @krew_ids = Array(krew_ids)
      @audience_grant_ids = Array(audience_grant_ids)
      @audience_exclude_ids = Array(audience_exclude_ids)
    end

    def call
      return @reflection if @reflection.status_id.present?

      status = PostStatusService.new.call(
        @reflection.account,
        text: @reflection.book.title,
        visibility: @visibility,
        krew_ids: @krew_ids,
        audience_grant_ids: @audience_grant_ids,
        audience_exclude_ids: @audience_exclude_ids,
        # A Me reflection is quiet: on its writer's profile, in no feed
        # (PostStatusService#quiet_on_own_profile!).
        profile_account_id: @reflection.account_id
      )

      @reflection.update_columns(status_id: status.id)
      status.update_column(:source_korner, 'library') # feed projection discriminator (§3.2)

      @reflection
    end
  end
end
