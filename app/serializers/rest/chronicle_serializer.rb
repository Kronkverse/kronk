# frozen_string_literal: true

# Full Chronicle envelope — the shape returned by
# /api/v1/kronikles/chronicles (index/show/create/update). Trimmed
# shape for feed embedding lives in REST::ChronicleSummarySerializer.
class REST::ChronicleSerializer < ActiveModel::Serializer
  include RoutingHelper

  attributes :id, :slug, :title, :body, :excerpt, :kind, :visibility, :created_at

  attribute :is_owner

  # The backing Status (Kronikles::PublishChronicle), which carries the
  # reactions: the reader puts the shared reactions bar on it, as Albutts,
  # Moments and Treks do. Nil until it is published.
  attribute :status_id

  # The pictures the body places, for the reader to resolve
  # `![caption](picture:<id>)` against. Never a URL from the body itself.
  attribute :pictures

  # Its own cover (Chronicle#cover_media_attachment), or nil. The id goes to
  # the owner only, for the edit form.
  attribute :cover_url
  attribute :cover_id, if: :owner?

  belongs_to :owner, serializer: REST::AccountSerializer

  # The Krews it is for, on top of its reach (Kronk::KrewAudience), named
  # only where the viewer may see them; the same shape as an album's.
  has_many :krews, serializer: REST::KrewSerializer, if: :krews?

  def krews?
    object.record_krews.exists?
  end

  def krews
    Kronk::VisibleKrews.filter(object.krews.to_a, current_user&.account)
  end

  # Who it is for, or kept from, by name (Kronk::PeopleAudience): the
  # owner's alone, for their edit form. In lists too, since an edit form
  # can open from one; nil, and no query, for anyone but the owner.
  attribute :audience_people

  def audience_people
    Kronk::AudiencePeopleJson.for(object, current_user&.account)
  end

  # "Same as": the record whose audience this one follows
  # (Kronk::Audience.leader_preview), or nil. Left out of lists.
  attribute :audience_follows, unless: -> { instance_options[:list] }

  def audience_follows
    Kronk::Audience.leader_preview(object, current_user&.account)
  end

  # The Series it is a chapter of (docs/spaces/kronikles.md, Series), and
  # where it sits there: counted over the chapters the viewer can see, so a
  # chapter they can't see is never numbered or pointed to. Both nil when
  # it is in no Series. Lists carry the Series (the directory shows it as one
  # tile) but not the chapter.
  attribute :series
  attribute :chapter, unless: -> { instance_options[:list] }

  def series
    return if object.series.nil?

    cover = object.series.cover_media_attachment&.file&.url(:small)
    {
      id: object.series.id.to_s,
      title: object.series.title,
      cover_url: cover.present? ? full_asset_url(cover) : nil,
      chapter_count: visible_chapter_ids.size,
    }
  end

  def chapter
    object.chapter_for(current_user&.account)
  end

  def id
    object.id.to_s
  end

  def pictures
    object.pictures.map do |media|
      {
        id: media.id.to_s,
        url: full_asset_url(media.file.url(:original)),
        preview_url: full_asset_url(media.file.url(:small)),
        width: media.file.meta&.dig('original', 'width'),
        height: media.file.meta&.dig('original', 'height'),
      }
    end
  end

  def cover_url
    url = object.cover_media_attachment&.file&.url(:small)
    url.present? ? full_asset_url(url) : nil
  end

  def cover_id
    object.cover_media_attachment_id&.to_s
  end

  def owner?
    current_user&.account_id == object.owner_id
  end

  def status_id
    object.status_id&.to_s
  end

  def excerpt
    object.excerpt
  end

  def is_owner
    return false unless current_user&.account_id

    object.owner_id == current_user.account_id
  end

  def created_at
    object.created_at.iso8601
  end

  private

  def visible_chapter_ids
    @visible_chapter_ids ||= object.series.chapters_visible_to(current_user&.account).pluck(:id)
  end
end
