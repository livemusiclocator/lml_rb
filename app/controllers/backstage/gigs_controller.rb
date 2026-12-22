# frozen_string_literal: true

module Backstage
  # Gigs at the venues a user manages, or at any venue for an admin. Managing a
  # venue is the authority to change its gigs directly - the same rule
  # ProposalsController applies - so nothing here goes through review.
  class GigsController < ApplicationController
    include GigSaving

    def new
      @venue = accessible_venue
      @gig = params[:repeat] ? repeat_of(@venue.gigs.find(params[:repeat])) : @venue.gigs.build(status: :confirmed)
    end

    def create
      @venue = accessible_venue
      @gig = @venue.gigs.build

      if save_gig(@gig)
        redirect_to backstage_venue_path(@venue), notice: "Added #{@gig.name}."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @gig = accessible_gig
      @venue = @gig.venue
    end

    def update
      @gig = accessible_gig
      @venue = @gig.venue

      if save_gig(@gig)
        redirect_to backstage_venue_path(@venue), notice: "Saved #{@gig.name}."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    # The same gig a week later, as an unsaved form to check over - as ActiveAdmin's clone does,
    # except nothing exists until somebody saves it. Sets and prices are rows that need a saved gig
    # to hang off, so they travel as the text the form shows instead.
    def repeat_of(gig)
      @lists = { set_list: gig.set_list, price_list: gig.price_list }
      repeat = @venue.gigs.build(gig.attributes.except("id", "created_at", "updated_at", "upload_id"))
      repeat.date = gig.date + 7.days if gig.date
      repeat
    end

    def accessible_venue
      accessible_venues.find(params[:venue_id])
    end

    def accessible_gig
      Lml::Gig.where(venue_id: accessible_venues.select(:id)).find(params[:id])
    end
  end
end
