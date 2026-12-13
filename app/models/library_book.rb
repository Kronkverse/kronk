# frozen_string_literal: true

# Library: a book. Title and author, and nothing personal. It has no owner
# and no audience of its own, like a Kronikles Series: a viewer sees it only
# when they can see at least one of its reflections, so one person's private
# post never tells anyone else what they are reading (docs/spaces/library.md,
# Book). It goes when its last reflection does.
class LibraryBook < ApplicationRecord
  include Searchable
  include Kronk::AttachmentSource
  include Kronk::NamedLink

  self.attachment_source_slug = 'library'
  searchable_as :library_books
  # Pages of the Library at the same depth as a book (/hub/library/mine).
  self.named_link_reserved = %w(composer all mine mates settings).freeze

  has_many :reflections, class_name: 'LibraryReflection',
                         dependent: :destroy, inverse_of: :book

  before_validation :set_match_key

  validates :title, presence: true, length: { maximum: 240 }
  validates :author, presence: true, length: { maximum: 240 }
  validates :match_key, presence: true, uniqueness: true

  # Title and author lowercased, with anything but letters and digits
  # collapsed to one space: "The Dispossessed" / "Ursula K. Le Guin" and
  # "the dispossessed" / "Ursula K Le Guin" are the same book.
  def self.match_key_for(title, author)
    [title, author].map { |part| part.to_s.unicode_normalize(:nfkc).downcase.gsub(/[^\p{L}\p{N}]+/, ' ').squish }.join('|')
  end

  # The book with this title and author, made if it isn't here yet.
  def self.find_or_make!(title:, author:)
    find_by(match_key: match_key_for(title, author)) || create!(title: title.to_s.squish, author: author.to_s.squish)
  rescue ActiveRecord::RecordNotUnique
    find_by!(match_key: match_key_for(title, author))
  end

  def visible_to?(viewer)
    return false if viewer.nil?

    reflections.includes(:status).any? { |reflection| reflection.visible_to?(viewer) }
  end

  def as_json_for_search
    { id: id, title: title, author: author }
  end

  private

  def set_match_key
    self.match_key = self.class.match_key_for(title, author) if title.present? && author.present?
  end
end
