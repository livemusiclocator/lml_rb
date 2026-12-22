# frozen_string_literal: true

# Reference data every environment needs. heroku.yml's release phase runs these
# seeds after migrating on every deploy, so everything out here has to be safe
# to run again and again.
[
  ["melbourne", "Melbourne", -37.8263, 144.9374, 10.0],
  ["geelong_bellarine", "Geelong & the Bellarine", -38.0424, 144.1711, 10.5],
  ["goldfields", "Goldfields", -36.5911, 144.0844, 9.25],
  ["great_ocean_road", "Great Ocean Road", -38.1071, 142.6720, 9.0],
  ["high_country", "High Country", -36.7837, 146.6917, 9.0],
  ["murray", "The Murray", -35.7677, 144.0179, 7.75],
  ["grampians", "Grampians", -36.6079, 142.2659, 8.25],
  ["gippsland", "Gippsland", -37.8952, 147.7910, 8.25],
  ["phillip_island", "Phillip Island", -38.4805, 145.4748, 11.0],
  ["daylesford_macedon_ranges", "Daylesford and the Macedon Ranges", -37.4826, 144.2804, 10.0],
  ["mornington_peninsula", "Mornington Peninsula", -38.2855, 144.9566, 10.75],
  ["yarra_valley_dandenong_ranges", "Yarra Valley & Dandenong Ranges", -37.9113, 145.6357, 10.0],
].each do |internal_identifier, name, lat, lng, zoom|
  Web::TourismRegion.find_or_create_by!(internal_identifier: internal_identifier) do |region|
    region.name = name
    region.centre_latitude = lat
    region.centre_longitude = lng
    region.default_zoom = zoom
  end
end

# Explorer configs that still list the old location identifiers, from before
# destinations replaced locations. Only tourism region identifiers count now, so
# such a config has nothing (or only melbourne) to select. The main edition gets
# every region, which is also what `location=anywhere` resolves to on the api;
# any other edition has each old identifier swapped for the region it falls in.
# Saving a config in admin strips identifiers that aren't regions, so once a
# config has been converted (or fixed by hand) this leaves it alone.
old_location_regions = {
  "anywhere" => nil,
  "melbourne" => "melbourne",
  "stkilda" => "melbourne",
  "geelong" => "geelong_bellarine",
  "queenscliff" => "geelong_bellarine",
  "bendigo" => "goldfields",
  "castlemaine" => "goldfields",
}
region_identifiers = Web::TourismRegion.order(:name).pluck(:internal_identifier)
Web::ExplorerConfig.find_each do |config|
  next if (config.selectable_locations - region_identifiers).empty?

  config.selectable_locations =
    if config.edition_id == "main"
      region_identifiers
    else
      config.selectable_locations.filter_map do |identifier|
        region_identifiers.include?(identifier) ? identifier : old_location_regions[identifier]
      end.uniq
    end
  config.default_location = old_location_regions.fetch(config.default_location, config.default_location) ||
    config.default_location
  config.save!
end

# Conveniences for a development machine only.
if Rails.env.development?
  user = Lml::SuperAdmin.find_or_create_by(email: "admin@example.com")
  user.update!(
    time_zone: ENV.fetch("TIMEZONE", "Australia/Melbourne"),
    password: "password",
  )

  [
    ["anywhere", "Anywhere", -37.40725549559874, 143.90167236328128, 9],
    ["adelaide", "Adelaide", -34.9256018, 138.5801261, 15],
    ["brisbane", "Brisbane", -27.4704072, 153.012729, 15],
    ["castlemaine", "Castlemaine", -37.063670785361964, 144.21660007885495, 15],
    ["goldfields", "Goldfields", -37.063670785361964, 144.21660007885495, 10],
    ["melbourne", "Melbourne", -37.80198943476701, 144.9594068527222, 14],
    ["perth", "Perth", -31.95211262081573, 115.85813946429992, 15],
    ["sydney", "Sydney", -33.8695692, 151.1307609, 15],
    ["stkilda", "St Kilda", -37.8642383, 144.9613908, 15],
    ["geelong", "Geelong", -38.12908505319935, 144.25186157226565, 12],
    ["bendigo", "Bendigo", -36.760192398148355, 144.2293739318848, 13],
  ].each do |internal_identifier, name, latitude, longitude, map_zoom_level|
    location = Web::Location.find_by(internal_identifier: internal_identifier)
    location ||= Web::Location.create!(
      internal_identifier: internal_identifier,
      name: name,
      latitude: latitude,
      longitude: longitude,
      map_zoom_level: map_zoom_level,
    )
  end

  [
    ["geelong", false, ["geelong"], "geelong"],
    ["stkilda", false, ["stkilda"], "stkilda"],
    ["main", true, ["castlemaine", "melbourne", "stkilda", "geelong", "bendigo"], "anywhere"],
  ].each do |edition_id, allow_all_locations, selectable_locations, default_location|
    edition = Web::ExplorerConfig.find_by(edition_id: edition_id)
    edition ||= Web::ExplorerConfig.create!(
      edition_id: edition_id,
      allow_all_locations: allow_all_locations,
      selectable_locations: selectable_locations,
      default_location: default_location,
    )
  end

  ## Seed dummy venues for local tests
  # Venues
  venue1 = Lml::Venue.find_or_create_by!(name: "The Night Cat") do |v|
    v.address = "137-141 Johnston St, Fitzroy VIC 3065"
    v.location = "melbourne"
    v.time_zone = "Australia/Melbourne"
  end

  venue2 = Lml::Venue.find_or_create_by!(name: "The Tote") do |v|
    v.address = "67-71 Johnston St, Collingwood VIC 3066"
    v.location = "melbourne"
    v.time_zone = "Australia/Melbourne"
  end

  venue3 = Lml::Venue.find_or_create_by!(name: "Theatre Royal") do |v|
    v.address = "30 Hargraves St, Castlemaine VIC 3450"
    v.location = "castlemaine"
    v.time_zone = "Australia/Melbourne"
  end

  puts "Created #{Lml::Venue.count} venues."

  # Acts
  act1 = Lml::Act.find_or_create_by!(name: "The Teskey Brothers") do |a|
    a.country = "Australia"
    a.genres = ["Soul", "Blues"]
    a.email = "teskey@example.com"
  end

  act2 = Lml::Act.find_or_create_by!(name: "King Gizzard & The Lizard Wizard") do |a|
    a.country = "Australia"
    a.genres = ["Psychedelic Rock", "Garage Rock"]
    a.email = "gizz@example.com"
  end

  act3 = Lml::Act.find_or_create_by!(name: "Amyl and The Sniffers") do |a|
    a.country = "Australia"
    a.genres = ["Punk Rock"]
    a.email = "amyl@example.com"
  end

  act4 = Lml::Act.find_or_create_by!(name: "Khruangbin") do |a|
    a.country = "USA"
    a.genres = ["Thai Funk", "Psychedelic Soul"]
    a.email = "khruangbin@example.com"
  end

  act_test = Lml::Act.find_or_create_by!(name: "test_act") do |a|
    a.country = "Australia"
    a.genres = ["Test Genre"]
  end

  puts "Created #{Lml::Act.count} acts."

  # Seed a few upcoming gigs for testing
  # Gigs & Sets. A lambda rather than a def - a def here would land on Object.
  create_gig_with_sets = lambda do |name, venue, date, acts, attributes = {}|
    gig = Lml::Gig.find_or_create_by!(name: name, venue: venue, date: date) do |g|
      g.status = "confirmed"
      attributes.each { |key, value| g.public_send(:"#{key}=", value) }
    end

    acts.each_with_index do |act, index|
      Lml::Set.find_or_create_by!(gig: gig, act: act) do |s|
        s.start_offset = index * 60
        s.duration = 45
      end
    end
    gig
  end

  today = Date.current

  create_gig_with_sets.call("Friday Night Soul", venue1, today + 7, [act1, act4])
  create_gig_with_sets.call("Gizz Fest", venue2, today + 14, [act2, act3])
  create_gig_with_sets.call("Sniffers Live", venue3, today + 21, [act3])
  create_gig_with_sets.call("Test Gig", venue1, today + 1, [act_test])
  create_gig_with_sets.call("Surprise Show", venue1, today - 2, [act2]) # Past gig

  # So a local act page can be checked against the visible scope rather than
  # only ever seeing gigs that should show.
  create_gig_with_sets.call("Hush Hush", venue2, today + 3, [act3], hidden: true)
  create_gig_with_sets.call("Still Cooking", venue2, today + 4, [act3], status: "draft")

  puts "Created #{Lml::Gig.count} gigs."
  puts "Created #{Lml::Set.count} sets."

  puts "Dummy data insertion complete."
end
