# frozen_string_literal: true

class AddCoordinatesToTourismRegions < ActiveRecord::Migration[8.1]
  def up
    add_column :tourism_regions, :centre_latitude, :float
    add_column :tourism_regions, :centre_longitude, :float
    add_column :tourism_regions, :default_zoom, :float

    # Fill in the regions that already exist before the columns go NOT NULL.
    # db/seeds.rb only sets these when it creates a region, so on a database
    # that already holds the regions this is the only thing that sets them.
    # Anything not listed (one added by hand) gets Melbourne's, to fix in admin.
    execute <<~SQL.squish
      UPDATE tourism_regions
      SET centre_latitude = -37.8263, centre_longitude = 144.9374, default_zoom = 10.0
    SQL
    {
      "melbourne" => [-37.8263, 144.9374, 10.0],
      "geelong_bellarine" => [-38.0424, 144.1711, 10.5],
      "goldfields" => [-36.5911, 144.0844, 9.25],
      "great_ocean_road" => [-38.1071, 142.6720, 9.0],
      "high_country" => [-36.7837, 146.6917, 9.0],
      "murray" => [-35.7677, 144.0179, 7.75],
      "grampians" => [-36.6079, 142.2659, 8.25],
      "gippsland" => [-37.8952, 147.7910, 8.25],
      "phillip_island" => [-38.4805, 145.4748, 11.0],
      "daylesford_macedon_ranges" => [-37.4826, 144.2804, 10.0],
      "mornington_peninsula" => [-38.2855, 144.9566, 10.75],
      "yarra_valley_dandenong_ranges" => [-37.9113, 145.6357, 10.0],
    }.each do |identifier, (lat, lng, zoom)|
      execute <<~SQL.squish
        UPDATE tourism_regions
        SET centre_latitude = #{lat}, centre_longitude = #{lng}, default_zoom = #{zoom}
        WHERE internal_identifier = #{connection.quote(identifier)}
      SQL
    end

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
