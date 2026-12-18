# frozen_string_literal: true

# Already over the limit before the sets guard was added to it, and the length is all association
# and scope declarations - the same trade Lml::Gig makes.
# rubocop:disable Metrics/ClassLength
module Lml
  class Act < ApplicationRecord
    include Lml::Searchable

    SEARCH_COLUMNS = %w[name country].freeze

    scope :search, ->(query) { search_terms(query, SEARCH_COLUMNS).order(:name) }
    scope :with_tourism_region,
      lambda { |id|
        return where(tourism_region_id: nil) if id == "none"

        where(tourism_region_id: id)
      }

    has_many :act_managers, class_name: "Lml::ActManager", foreign_key: :act_id, dependent: :destroy
    has_many :managers, through: :act_managers, source: :user
    # Not a cascade, for the reason this association carried no dependent at all until now: an
    # act's sets are lineup on someone else's gig, so deleting the act has no business ripping
    # them out of three venues' listings. The sets foreign key was already refusing - it just did
    # it as a 500 - so this refuses in a sentence instead, the way Lml::Venue#gigs does.
    has_many :sets,
      class_name: "Lml::Set",
      foreign_key: :act_id,
      inverse_of: :act,
      dependent: :restrict_with_error
    # What an act page lists. `visible` because an unannounced or draft gig has no
    # business on a public page - every other public gig path scopes the same way
    # - `eager` because the view renders each gig's venue and sets, and `distinct`
    # because an act can play two sets at the one gig.
    has_many :upcoming_gigs,
      -> { visible.eager.where(date: Date.current..).distinct },
      through: :sets,
      source: :gig
    belongs_to :tourism_region, class_name: "Web::TourismRegion", optional: true

    def self.ransackable_attributes(_auth_object = nil)
      %w[name country location tourism_region_id]
    end

    def self.ransackable_associations(_auth_object = nil)
      %w[tourism_region]
    end

    def self.ransackable_scopes(_auth_object = nil)
      [:with_tourism_region]
    end

    def self.find_or_create_act_from_line!(line)
      name, location, country = extract_name_location_country(line)
      act = Lml::Act.where("lower(name) = ?", name.downcase).first
      if act
        act.update!(location: location, country: country)
        act
      else
        Lml::Act.create!(name: name, location: location, country: country)
      end
    end

    def self.extract_name_location_country(line)
      match = /(.*) \((.*)\)/.match(line)
      return line unless match

      name = match[1].strip
      location = match[2].strip
      match = %r{(.*)/(.*)}.match(location)

      return [name, location, "Australia"] unless match

      [name, match[1], match[2]]
    end

    # See Lml::Venue#destination.
    def destination
      tourism_region&.name
    end

    # These take either a handle or a pasted URL and keep the handle. nil means
    # "clear it" rather than an exception, so an API caller can send null.
    def linktree=(value)
      super(value&.split("/")&.last)
    end

    def linktree_url
      "https://linktr.ee/#{linktree}" if linktree.present?
    end

    def bandcamp=(value)
      super(value && value.sub("https://", "").split(".").first)
    end

    def bandcamp_url
      "https://#{bandcamp}.bandcamp.com" if bandcamp.present?
    end

    def instagram=(value)
      super(value&.split("/")&.last)
    end

    def instagram_url
      "https://www.instagram.com/#{instagram}" if instagram.present?
    end

    def facebook=(value)
      super(value&.split("/")&.last)
    end

    def facebook_url
      "https://www.facebook.com/#{facebook}" if facebook.present?
    end

    def musicbrainz=(value)
      super(value&.split("/")&.last)
    end

    def musicbrainz_url
      "https://musicbrainz.org/artist/#{musicbrainz}" if musicbrainz.present?
    end

    def rym=(value)
      super(value&.split("/")&.last)
    end

    def rym_url
      "https://rateyourmusic.com/artist/#{rym}" if rym.present?
    end

    def spotify=(value)
      super(value&.split("/")&.last)
    end

    def spotify_url
      "https://open.spotify.com/artist/#{spotify}" if spotify.present?
    end

    def wikipedia=(value)
      super(value&.split("/")&.last)
    end

    def wikipedia_url
      "https://en.wikipedia.org/wiki/#{wikipedia}" if wikipedia.present?
    end

    def youtube=(value)
      super(value&.split("/")&.last)
    end

    def youtube_url
      "https://youtube.com/#{youtube}" if youtube.present?
    end

    def genre_list
      (genres || []).join(", ")
    end

    def genre_list=(value)
      self.genres = value.to_s.split(",").map(&:strip)
    end

    def alias_list
      (aliases || []).join(", ")
    end

    def alias_list=(value)
      self.aliases = value.to_s.split(",").map(&:strip)
    end

    def label
      country.present? ? "#{name} (#{country})" : name
    end

    def search_label
      label
    end

    # The act half of a set list line, which has to round trip through
    # find_or_create_act_from_line!. Deliberately not #label: that renders the
    # country in the parens, and parsing it back reads a country as a location,
    # so completing a set line with a label rewrites the act it names.
    def set_list_name
      return name unless location

      "#{name} (#{location}/#{country || "Australia"})"
    end

    def short_url
      Lml::ShortLink.url(self)
    end
  end
end
# rubocop:enable Metrics/ClassLength
