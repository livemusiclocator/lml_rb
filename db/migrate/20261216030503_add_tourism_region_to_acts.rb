class AddTourismRegionToActs < ActiveRecord::Migration[8.1]
  def change
    add_reference :acts, :tourism_region, foreign_key: true, type: :uuid
  end
end
