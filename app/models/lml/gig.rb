# frozen_string_literal: true

# rubocop:disable Metrics/ClassLength
module Lml
  class Gig < ApplicationRecord
    include Lml::Searchable

    SEARCH_COLUMNS = ["gigs.name", "gigs.date", "venues.name"].freeze

    # rubocop:disable Metrics/MethodLength
    def self.ransackable_attributes(_auth_object = nil)
      %w[
        category
        checked
        created_at
        date
        hidden
        name
        series
        source
        status
        updated_at
        upload_id
        venue_id
        start_offset
      ]
    end
    # rubocop:enable Metrics/MethodLength

    def self.ransackable_associations(_auth_object = nil)
      %w[venue]
    end

    def self.find_or_create_gig(name:, date:, venue:, details: {})
      gig = Lml::Gig.where(date: date, venue: venue).where("lower(name) = ?", name.downcase).first
      gig ||= Lml::Gig.create!(
        name: name,
        date: date,
        venue: venue,
      )
      gig.update!(details) unless details.empty?
      gig
    end

    enum :status, { draft: "draft", confirmed: "confirmed", cancelled: "cancelled" }, prefix: true
    enum :ticket_status, { selling_fast: "selling_fast", sold_out: "sold_out" }, prefix: true

    belongs_to :venue, optional: true
    belongs_to :upload, optional: true
    # Who last sent the gig in, by upload or the admin API's bulk update - what
    # the review queue's "mine" starts from.
    belongs_to :uploaded_by, class_name: "Lml::User", optional: true

    has_many :sets, dependent: :delete_all
    has_many :prices, dependent: :delete_all

    validate :times_readable

    scope :eager,
      lambda {
        order(:date, :start_offset)
          .includes(sets: :act)
          .includes(:venue)
          .includes(:prices)
          .annotate("eager loading gig data")
      }
    scope :this_week,
      lambda {
        where(date: Date.current.all_week)
      }
    scope :next_week,
      lambda {
        where(date: Date.current.all_week)
      }
    scope :modified_this_week,
      lambda {
        where(updated_at: Date.current.all_week)
      }
    scope :missing_genre_tags,
      lambda {
        where("genre_tags = '{}' or genre_tags is NULL")
          .where("proposed_genre_tags = '{}' or proposed_genre_tags is NULL")
      }

    scope :visible, -> { where(hidden: [nil, false]).where.not(status: "draft") }
    scope :in_location, ->(location) { joins(:venue).merge(Venue.in_location(location)) }
    scope :in_destination,
      lambda { |destination|
        joins(:venue).merge(Venue.in_destination(destination))
      }
    scope :potential_duplicates,
      lambda {
        # Self-join to find gigs sharing venue_id + date with other gigs
        duplicate_combinations = where(hidden: [nil, false]).where.not(status: "draft").where.not(date: nil)
          .group(:venue_id, :date, :start_offset)
          .having("COUNT(*) > 1")
          .select(:venue_id, :date, :start_offset)

        joins(
          "INNER JOIN (#{duplicate_combinations.to_sql}) AS dupes
           ON gigs.venue_id = dupes.venue_id
           AND gigs.date = dupes.date AND gigs.start_offset =  dupes.start_offset",
        ).joins(:venue)
      }
    # Picker search. Always scoped to `visible` - an unannounced gig has no
    # business showing up in an autocomplete dropdown, which is exactly how the
    # public /gigs/autocomplete endpoint this replaces used to leak them.
    scope :search,
      lambda { |query, venue_id: nil|
        results = search_terms(query, SEARCH_COLUMNS).visible.joins(:venue).order(:date, "gigs.name")
        venue_id.present? ? results.where(venue_id: venue_id) : results
      }

    # Returns whether tags were actually suggested. OpenAI declines often enough - an exhausted
    # credit balance, a rate limit - that callers need to be able to say so rather than assume it
    # worked, and none of them should fail outright just because the suggestion did.
    def suggest_tags!(force: false)
      return false if internal_description.blank?
      return false if !force && (proposed_genre_tags || []).present?

      suggested = Lml::StochasticParrot.new.gist(internal_description)
      return false if suggested.blank?

      update!(proposed_genre_tags: suggested)
    end

    def published_genre_tags
      return genre_tags if genre_tags.present?

      proposed_genre_tags
    end

    def label
      "#{name} (#{date})"
    end

    def venue_label
      venue&.label
    end

    def proposed_genre_tag_list
      (proposed_genre_tags || []).join("\n")
    end

    def genre_tag_list
      (genre_tags || []).join("\n")
    end

    # compact_blank because a textarea's trailing newline would otherwise publish an empty tag.
    def genre_tag_list=(value)
      self.genre_tags = value.split("\n").map(&:strip).compact_blank
    end

    def information_tag_list
      (information_tags || []).join("\n")
    end

    def information_tag_list=(value)
      self.information_tags = value.split("\n").map(&:strip)
    end

    def set_list
      sets.map(&:line).join("\n")
    end

    def set_list=(value)
      sets.delete_all
      value.split("\n") { |line| Lml::Set.create_for_gig_from_line!(self, line) }
    end

    def price_list
      prices.map(&:line).join("\n")
    end

    def price_list=(value)
      prices.delete_all
      value.split("\n") { |line| Lml::Price.create_for_gig_from_line!(self, line) }
    end

    def start_time=(value)
      self.start_offset = nil
      unreadable_times.delete(:start_time)

      return if value.blank?

      self.start_offset = minutes_into_day(value)
    rescue ArgumentError
      unreadable_times << :start_time
    end

    def start_time
      return nil unless start_offset

      Lml::Formatting.offset_to_time(start_offset)
    end

    def finish_time=(value)
      self.duration = nil
      unreadable_times.delete(:finish_time)

      return if value.blank?
      return unless start_offset

      finish_offset = minutes_into_day(value)
      finish_offset += 24 * 60 if finish_offset < start_offset
      self.duration = finish_offset - start_offset
    rescue ArgumentError
      unreadable_times << :finish_time
    end

    def finish_time
      return nil unless start_offset && duration

      finish_offset = start_offset + duration
      finish_offset -= 24 * 60 if finish_offset > 24 * 60
      Lml::Formatting.offset_to_time(finish_offset)
    end

    def start_timestamp
      return unless date && venue&.time_zone && start_offset

      date.in_time_zone(venue.time_zone) + (start_offset / 1_440.0).days
    end

    def finish_timestamp
      return unless date && venue&.time_zone && start_offset && duration

      date.in_time_zone(venue.time_zone) + ((start_offset + duration) / 1_440.0).days
    end

    def lml_url
      "https://lml.live/gigs/#{id}"
    end

    def short_url
      Lml::ShortLink.url(self)
    end

    def display_name
      [name, venue_label, date&.to_formatted_s].compact.join(" - ")
    end

    def search_label
      display_name
    end

    def rss_description
      [name, venue_label, date&.to_formatted_s].compact.join(" - ")
    end

    def to_meta_tags
      {}
    end

    private

    def minutes_into_day(value)
      time = Time.parse(value)
      (time.hour * 60) + time.min
    end

    # A time Time.parse cannot read is left blank and reported, rather than
    # raising out of assign_attributes as a 500.
    def unreadable_times
      @unreadable_times ||= ::Set.new
    end

    def times_readable
      unreadable_times.each do |attribute|
        errors.add(attribute, "isn't a time we can read - try something like 8pm")
      end
    end
  end
end

# rubocop:enable Metrics/ClassLength
