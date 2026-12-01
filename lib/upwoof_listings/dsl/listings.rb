require 'upwoof_listings/dsl'

module UpwoofListings
  module DSL::Listings
    # GET /Listings
    # Get listings.
    # @param [Hash] params (optional) A hash of query parameters.
    # @return [Array, nil].
    def get_listings(params: nil)
      Resources::Listing.parse(request(:get, 'listings/', params, nil))
    end

    # GET /Listing/{id}
    # Get a listing.
    # @param [String] id A listing's ID.
    # @raise [ArgumentError] If the method arguments are blank.
    # @return [UpwoofListings::Resources::Listing, nil].
    def get_listing(id:)
      raise ArgumentError, 'ID cannot be blank' if id.blank?

      Resources::Listing.parse(request(:get, "listings/#{id}"))
    end

    # POST /listings
    # Create a listing.
    # @param [Hash] params Listing attributes.
    # @return [UpwoofListings::Resources::Listing, nil].
    def create_listing(params:)
      Resources::Listing.parse(request(:post, 'listings/', params))
    end

    # PUT /listings/{id}
    # Update a listing.
    # params may also set google_review_url, yelp_review_url and facebook_review_url: https only, on that
    # site's own hosts, at most 500 characters, a blank string removes it (an invalid one raises
    # {UpwoofListings::Errors::ValidationError}, HTTP 422). currency is the updated ISO currency code (refused with
    # a ValidationError, HTTP 422, once the listing has rates, orders, invoices, gift cards or store credit in its
    # currency). stay_billing_basis is how the listing charges an overnight stay: per_night (check-in through the
    # night before check-out) or per_calendar_day (every day of the stay). Sending currency, stay_billing_basis or
    # any of the three review URLs needs an owner/manager of the listing (else ClientError, HTTP 403).
    # @param [String] id A listing's ID.
    # @param [Hash] params Listing attributes.
    # @return [UpwoofListings::Resources::Listing, nil].
    def update_listing(id:, params:)
      raise ArgumentError, 'ID cannot be blank' if id.blank?

      Resources::Listing.parse(request(:put, "listings/#{id}", params))
    end

    # PATCH /listings/{id}
    # Partially update a listing.
    # params may also set google_review_url, yelp_review_url and facebook_review_url: https only, on that
    # site's own hosts, at most 500 characters, a blank string removes it (an invalid one raises
    # {UpwoofListings::Errors::ValidationError}, HTTP 422). currency is the updated ISO currency code (refused with
    # a ValidationError, HTTP 422, once the listing has rates, orders, invoices, gift cards or store credit in its
    # currency). stay_billing_basis is how the listing charges an overnight stay: per_night (check-in through the
    # night before check-out) or per_calendar_day (every day of the stay). Sending currency, stay_billing_basis or
    # any of the three review URLs needs an owner/manager of the listing (else ClientError, HTTP 403).
    # @param [String] id A listing's ID.
    # @param [Hash] params Listing attributes.
    # @return [UpwoofListings::Resources::Listing, nil].
    def patch_listing(id:, params:)
      raise ArgumentError, 'ID cannot be blank' if id.blank?

      Resources::Listing.parse(request(:patch, "listings/#{id}", params))
    end

    # DELETE /listings/{id}
    # Delete a listing.
    # @param [String] id A listing's ID.
    # @return [Boolean].
    def delete_listing(id:)
      raise ArgumentError, 'ID cannot be blank' if id.blank?

      request(:delete, "listings/#{id}").status == 204
    end

    # GET /listings/{id}/capacity
    # Get current pet counts vs. configured capacity limits for a listing.
    # @param [String] listing_id A listing's ID.
    # @param [String, Date] date (optional) Date to check capacity for (defaults to today).
    # @raise [ArgumentError] If the method arguments are blank.
    # @return [UpwoofListings::Resources::Object, nil].
    def get_listing_capacity(listing_id:, date: nil)
      raise ArgumentError, 'ID cannot be blank' if listing_id.blank?

      params = date.present? ? { date: date } : nil
      Resources::Object.parse(request(:get, "listings/#{listing_id}/capacity", params, nil))
    end
  end
end
