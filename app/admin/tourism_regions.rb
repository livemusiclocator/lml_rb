# frozen_string_literal: true

ActiveAdmin.register Web::TourismRegion, as: "TourismRegion" do
  permit_params :internal_identifier,
    :name,
    :centre_latitude,
    :centre_longitude,
    :default_zoom

  menu parent: "Web App"

  index do
    selectable_column
    id_column
    column :internal_identifier
    column :name
    column :centre_latitude
    column :centre_longitude
    column :default_zoom
    column "Venues Count" do |tourism_region|
      tourism_region.venues.count
    end
    column :created_at
    actions
  end

  show do
    attributes_table do
      row :id
      row :internal_identifier
      row :name
      row :centre_latitude
      row :centre_longitude
      row :default_zoom
      row :created_at
      row :updated_at
    end

    panel "Associated Venues" do
      if resource.venues.any?
        table_for resource.venues do |_table|
          column :link do |venue|
            link_to venue.name, admin_venue_path(venue)
          end
          column :gig_count do |venue|
            venue.gigs.count
          end
          column :created_at
        end
      else
        div "No venues found for this location"
      end
    end
  end

  form do |f|
    f.inputs "Basic Information" do
      f.input :internal_identifier
      f.input :name
    end

    f.inputs "Display Settings" do
      f.input :centre_latitude, step: :any
      f.input :centre_longitude, step: :any
      f.input :default_zoom, step: :any
    end

    f.actions
  end

  filter :name
end
