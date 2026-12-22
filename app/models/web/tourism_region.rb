# frozen_string_literal: true

module Web
  class TourismRegion < ApplicationRecord
    # Most LGAs sit wholly in one region. The ones mapped to nil straddle regions:
    # Mitchell and Murrindindi are left for a human to decide, and Bass Coast is
    # split by town the way Visit Victoria splits it.
    LGA_REGION_MAP = {
      "City of Yarra" => "melbourne",
      "City of Port Phillip" => "melbourne",
      "City of Greater Geelong" => "geelong_bellarine",
      "City of Melbourne" => "melbourne",
      "City of Greater Bendigo" => "goldfields",
      "Borough of Queenscliffe" => "geelong_bellarine",
      "Surf Coast Shire" => "great_ocean_road",
      "City of Glen Eira" => "melbourne",
      "Mount Alexander Shire" => "goldfields",
      "Bass Coast Shire" => nil,
      "Campaspe Shire" => "murray",
      "City of Bayside" => "melbourne",
      "Alpine Shire" => "high_country",
      "City of Maribyrnong" => "melbourne",
      "City of Boroondara" => "melbourne",
      "City of Hobsons Bay" => "melbourne",
      "City of Wyndham" => "melbourne",
      "South Gippsland Shire" => "gippsland",
      "City of Ararat" => "grampians",
      "City of Horsham" => "grampians",
      "City of Manningham" => "melbourne",
      "Northern Grampians Shire" => "grampians",
      "Baw Baw Shire" => "gippsland",
      "Buloke Shire" => "grampians",
      "Cardinia Shire" => "gippsland",
      "Central Goldfields Shire" => "goldfields",
      "City of Ballarat" => "goldfields",
      "City of Banyule" => "melbourne",
      "City of Benalla" => "high_country",
      "City of Brimbank" => "melbourne",
      "City of Casey" => "melbourne",
      "City of Darebin" => "melbourne",
      "City of Frankston" => "mornington_peninsula",
      "City of Greater Dandenong" => "yarra_valley_dandenong_ranges",
      "City of Greater Shepparton" => "goulburn",
      "City of Hume" => "melbourne",
      "City of Kingston" => "melbourne",
      "City of Knox" => "melbourne",
      "City of Latrobe" => "gippsland",
      "City of Maroondah" => "gippsland",
      "City of Melton" => "melbourne",
      "City of Merri-bek" => "melbourne",
      "City of Mildura" => "murray",
      "City of Monash" => "melbourne",
      "City of Moonee Valley" => "melbourne",
      "City of Stonnington" => "melbourne",
      "City of Swan Hill" => "murray",
      "City of Wangaratta" => "high_country",
      "City of Warrnambool" => "great_ocean_road",
      "City of Whitehorse" => "melbourne",
      "City of Whittlesea" => "melbourne",
      "City of Wodonga" => "murray",
      "Colac Otway Shire" => "great_ocean_road",
      "Corangamite Shire" => "great_ocean_road",
      "East Gippsland Shire" => "gippsland",
      "Gannawarra Shire" => "murray",
      "Glenelg Shire" => "great_ocean_road",
      "Golden Plains Shire" => "geelong_bellarine",
      "Hepburn Shire" => "daylesford_macedon_ranges",
      "Hindmarsh Shire" => "grampians",
      "Indigo Shire" => "high_country",
      "Loddon Shire" => "goldfields",
      "Macedon Ranges Shire" => "daylesford_macedon_ranges",
      "Mansfield Shire" => "high_country",
      "Mitchell Shire" => nil,
      "Moira Shire" => "murray",
      "Moorabool Shire" => "daylesford_macedon_ranges",
      "Mornington Peninsula Shire" => "mornington_peninsula",
      "Moyne Shire" => "great_ocean_road",
      "Murrindindi Shire" => nil,
      "Nillumbik Shire" => "yarra_valley_dandenong_ranges",
      "Pyrenees Shire" => "goldfields",
      "Southern Grampians Shire" => "grampians",
      "Strathbogie Shire" => "goulburn",
      "Towong Shire" => "high_country",
      "Wellington Shire" => "gippsland",
      "West Wimmera Shire" => "grampians",
      "Yarra Ranges Shire" => "yarra_valley_dandenong_ranges",
      "Yarriambiack Shire" => "grampians",
    }.freeze

    BASS_COAST_REGION_MAP = {
      "Phillip Island" => "phillip_island",
      "San Remo" => "phillip_island",
      "Wonthaggi" => "gippsland",
      "Inverloch" => "gippsland",
      "Kilcunda" => "gippsland",
      "Cape Paterson" => "gippsland",
    }.freeze

    def self.suggested_identifier(lga:, location:)
      return BASS_COAST_REGION_MAP[location] if lga == "Bass Coast Shire"

      LGA_REGION_MAP[lga]
    end

    def self.ransackable_attributes(_auth_object = nil)
      %w[created_at name updated_at]
    end

    def self.ransackable_associations(_auth_object = nil)
      %w[venues]
    end

    has_many :venues, class_name: "Lml::Venue", dependent: :nullify

    validates :name, presence: true
    validates :internal_identifier, presence: true, uniqueness: true
  end
end
