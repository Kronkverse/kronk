# frozen_string_literal: true

# One line of an event's schedule (docs/spaces/kalendar.md, Schedule): a
# day, a start (and maybe an end) on the event's own clock, and what
# happens. An event has one schedule, these lines; a projekt the event is
# Konnected to edits the same lines, never a copy (Tal, 2026-11-18). A
# projekt can also keep lines of its own, with no event (Tal, 2026-12-13):
# a line is the event's or the projekt's, never both.
class EventScheduleLine < ApplicationRecord
  MAX_PER_EVENT = 200
  MINUTES_IN_DAY = 24 * 60

  belongs_to :event, optional: true
  belongs_to :freethedream_project, class_name: 'Freethedream::Project', optional: true
  belongs_to :created_by_account, class_name: 'Account', optional: true

  validates :day, presence: true
  validates :title, presence: true, length: { maximum: 100 }
  validates :note, length: { maximum: 280 }
  validates :start_minute, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than: MINUTES_IN_DAY }
  validates :end_minute, numericality: { only_integer: true, greater_than: :start_minute, less_than_or_equal_to: MINUTES_IN_DAY }, allow_nil: true
  validate :one_owner
  validate :room_on_the_schedule, on: :create

  scope :in_order, -> { order(:day, :start_minute, :id) }

  # "HH:MM" from minutes after midnight, and back. 24:00 is a valid end.
  def self.clock(minutes)
    return if minutes.nil?

    format('%<h>02d:%<m>02d', h: minutes / 60, m: minutes % 60)
  end

  def self.minutes(clock)
    match = /\A(\d{1,2}):(\d{2})\z/.match(clock.to_s.strip)
    return if match.nil?

    (match[1].to_i * 60) + match[2].to_i
  end

  # As the schedule APIs send it.
  def as_line_json
    {
      id: id.to_s,
      day: day.iso8601,
      start: self.class.clock(start_minute),
      end: self.class.clock(end_minute),
      title: title,
      note: note,
    }
  end

  private

  def owner
    event || freethedream_project
  end

  def one_owner
    errors.add(:base, :invalid) if event_id.present? == freethedream_project_id.present?
  end

  def room_on_the_schedule
    errors.add(:base, :too_many) if owner && owner.schedule_lines.count >= MAX_PER_EVENT
  end
end
