# frozen_string_literal: true

require "rails_helper"

describe "the explorer page" do
  before do
    host! "www.livemusiclocator.com.au"

    Web::ExplorerConfig.find_by(edition_id: "main") || Web::ExplorerConfig.create!(
      edition_id: "main",
      allow_all_locations: true,
      selectable_locations: ["melbourne"],
      default_location: "melbourne",
    )
  end

  it "renders" do
    get "/"

    expect(response).to have_http_status(:ok)
  end

  it "shows the correct page title" do
    get "/"

    expect(response.body).to include("<title>Live Music this week")
  end

  it "mounts the spa" do
    get "/"

    expect(response.body).to include('id="root"')
    expect(response.body).to include("window.APP_CONFIG")
  end

  describe "the explorer config" do
    # TODO: we really need to parse the response body in order to test this in
    # a reliable way.
    it "renders the destinations"
  end

  describe "the fallback a crawler without javascript sees" do
    it "shows the page title" do
      get "/"

      expect(response.body).to include("<h1>Live Music this week</h1>")
    end
  end
end
