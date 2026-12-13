# frozen_string_literal: true

# Full Film envelope — the shape returned by /api/v1/cinema/films
# (index/show/create/update). Trimmed shape for feed embedding lives
# in REST::FilmSummarySerializer.
class REST::FilmSerializer < ActiveModel::Serializer
  attributes :id, :slug, :title, :description, :visibility, :created_at

  attribute :video_url
  attribute :is_owner

  # The film's Status (Cinema::PublishFilm): the viewer puts the shared
  # reactions bar and comments on it, as Kronikles does.
  attribute :status_id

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

  def id
    object.id.to_s
  end

  def video_url
    object.video_url
  end

  def status_id
    object.status_id&.to_s
  end

  def is_owner
    return false unless current_user&.account_id

    object.owner_id == current_user.account_id
  end

  def created_at
    object.created_at.iso8601
  end
end
