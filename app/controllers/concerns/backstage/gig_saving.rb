# frozen_string_literal: true

module Backstage
  # Saving a gig from the backstage gig form, shared by GigsController and
  # ReviewsController so the review screen can edit everything the gig form can
  # without sending anybody out of the queue to do it.
  module GigSaving
    extend ActiveSupport::Concern

    private

    def gig_params
      params.require(:gig).permit(
        :name,
        :date,
        :start_time,
        :finish_time,
        :status,
        :ticket_status,
        :ticketing_url,
        :description,
        :genre_tag_list,
        :set_list,
        :price_list,
      )
    end

    # Two orderings matter. finish_time is stored as a duration from the start,
    # so it has to be assigned after start_time. And assigning the set or price
    # list writes rows there and then, which needs a saved gig to point at, so
    # they go in only once the gig itself has saved.
    #
    # Only what was sent is changed: a missing set or price list leaves the rows
    # alone, and a missing finish time leaves the duration alone.
    def save_gig(gig, **extra)
      attrs = gig_params.to_h
      lists = attrs.extract!("set_list", "price_list")
      finish_time = attrs.extract!("finish_time")

      Lml::Gig.transaction do
        gig.assign_attributes(attrs.merge(extra))
        gig.finish_time = finish_time["finish_time"] if finish_time.key?("finish_time")
        raise ActiveRecord::Rollback unless required_fields_present?(gig) && gig.save

        lists.each { |name, value| gig.public_send("#{name}=", value.to_s) }
        true
      end
    end

    # Imports create gigs with all sorts missing, so the model does not insist
    # on these. Somebody typing a gig in by hand has no excuse.
    def required_fields_present?(gig)
      gig.valid?
      gig.errors.add(:name, :blank) if gig.name.blank?
      gig.errors.add(:date, :blank) if gig.date.blank?
      gig.errors.empty?
    end
  end
end
