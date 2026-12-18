# frozen_string_literal: true

FactoryBot.define do
  factory :web_tourism_region, class: "Web::TourismRegion" do
    sequence(:internal_identifier) { |n| "region_#{n}" }
    sequence(:name) { |n| "Region #{n}" }
    centre_latitude { -37.8263 }
    centre_longitude { 144.9374 }
    default_zoom { 10.0 }
  end
end
