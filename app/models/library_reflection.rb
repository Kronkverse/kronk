# frozen_string_literal: true

# Library: one person's reflection on one book, one per person per book,
# edited on a re-read (docs/spaces/library.md, Reflection). Its audience is
# its feed post's, as a Kalendar event's is: the post carries the reach,
# Krews and people chosen in the composer, and StatusPolicy decides who
# sees both. With no post (not made yet, or deleted from the feed) only its
# writer sees it.
class LibraryReflection < ApplicationRecord
  BODY_MAX = 10_000

  belongs_to :book, class_name: 'LibraryBook', foreign_key: :library_book_id, inverse_of: :reflections
  belongs_to :account
  belongs_to :status, optional: true, inverse_of: :library_reflection

  # The book's photos, as its writer added them with the book: kept with
  # the reflection so they share its audience, and shown as the book's,
  # never as the reflection's own (docs/spaces/library.md, Photos).
  has_many :photos, class_name: 'LibraryReflectionPhoto',
                    dependent: :destroy, inverse_of: :reflection

  validates :body, length: { maximum: BODY_MAX }, allow_blank: true
  validates :library_book_id, uniqueness: { scope: :account_id }

  after_destroy :remove_empty_book, unless: :destroyed_by_association

  scope :recent, -> { order(updated_at: :desc, id: :desc) }

  def visible_to?(viewer)
    return false if viewer.nil?
    return true if account_id == viewer.id
    return false if status.nil?

    StatusPolicy.new(viewer, status).show?
  end

  # The reflections in `reflections` that `viewer` can see.
  def self.select_visible(reflections, viewer)
    reflections.select { |reflection| reflection.visible_to?(viewer) }
  end

  # The reflection a chat with `lender` is being started about, when it is
  # theirs, lendable, and `sender` can see it; nil otherwise. What the
  # Nudges gates ask when a non-Mate taps Ask to borrow: it opens that one
  # door, not general messaging (docs/spaces/library.md, Ask to borrow).
  def self.borrow_ask_from(reflection_id, sender:, lender:)
    return if reflection_id.blank? || sender.nil? || lender.nil? || sender.id == lender.id
    return if lender.blocking?(sender)

    reflection = find_by(id: reflection_id.to_s, account_id: lender.id, lendable: true)
    reflection if reflection&.visible_to?(sender)
  end

  def visibility
    status&.visibility
  end

  private

  # Asks the database, not `book.reflections`: loading the book through
  # this reflection puts this (now destroyed) reflection in that list.
  def remove_empty_book
    book.destroy unless LibraryReflection.exists?(library_book_id: library_book_id)
  end
end
