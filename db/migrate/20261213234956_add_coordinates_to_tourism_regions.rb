class AddCoordinatesToTourismRegions < ActiveRecord::Migration[8.1]
  def up
    add_column :tourism_regions, :centre_latitude, :float
    add_column :tourism_regions, :centre_longitude, :float
    add_column :tourism_regions, :default_zoom, :float

    # In order to make this column NOT NULL, we need to ensure every row has a
    # value, so set them all to something arbitrary (the centrepoint and zoom of
    # Melbourne). The db/seeds.rb file contains the actual values we want, which
    # will override these as the database is seeded *after* migration.
    Web::TourismRegion.update_all(
      centre_latitude: -37.8263,
      centre_longitude: 144.9374,
      default_zoom: 10.0
    )

    change_column_null :tourism_regions, :centre_latitude, false
    change_column_null :tourism_regions, :centre_longitude, false
    change_column_null :tourism_regions, :default_zoom, false
  end

  def down
    remove_column :tourism_regions, :centre_latitude
    remove_column :tourism_regions, :centre_longitude
    remove_column :tourism_regions, :default_zoom
  end
end
