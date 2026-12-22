# frozen_string_literal: true

require "rails_helper"

describe Web::ExplorerConfig, type: :model do
  before do
    create(:web_tourism_region, name: "Melbourne", internal_identifier: "melbourne")
    create(:web_tourism_region, name: "Goldfields", internal_identifier: "goldfields")
    @explorer_config = Web::ExplorerConfig.find_by(edition_id: "main") || Web::ExplorerConfig.create!(
      edition_id: "main",
      allow_all_locations: true,
      selectable_locations: ["melbourne"],
      default_location: "melbourne",
    )
  end

  describe "#locations" do
    it "should return all tourism regions" do
      locations = @explorer_config.locations
      expect(locations.count).to eq(2)
      expect(locations.pluck(:internal_identifier)).to contain_exactly(
        "melbourne",
        "goldfields",
      )
    end

    it "should return only the selectable regions when not allowing all" do
      create(:web_tourism_region, name: "Grampians", internal_identifier: "grampians")
      @explorer_config.update!(allow_all_locations: false, selectable_locations: ["melbourne", "goldfields"])

      expect(@explorer_config.locations.pluck(:internal_identifier)).to contain_exactly("melbourne", "goldfields")
    end

    it "should return no regions rather than nil when none of the selectable ones exist" do
      @explorer_config.update_columns(allow_all_locations: false, selectable_locations: ["stkilda"])

      expect(@explorer_config.locations).to be_empty
    end
  end
end
