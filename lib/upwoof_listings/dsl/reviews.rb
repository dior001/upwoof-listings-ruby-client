require 'upwoof_listings/dsl'

module UpwoofListings
  module DSL::Reviews
    # GET /listings/{id}/reviews
    # Get the published reviews for a listing (each customer's latest review only).
    # @param [String] listing_id A listing's ID.
    # @param [Hash] params (optional) A hash of query parameters.
    # @raise [ArgumentError] If the method arguments are blank.
    # @return [Array, nil].
    def get_listing_reviews(listing_id:, params: nil)
      raise ArgumentError, 'ID cannot be blank' if listing_id.blank?

      Resources::Review.parse(request(:get, "listings/#{listing_id}/reviews", params, nil))
    end

    # POST /reservations/{id}/review
    # Create or update a review for a completed reservation. When the customer already has a published review of the
    # listing from an earlier stay, that review (same id) is updated with the rating and body, moved onto this
    # reservation and republished (HTTP 200); otherwise one is created (HTTP 201). An invalid update raises
    # ValidationError. Reviews carry reviewer_name ("Ana H.", or "Former guest"), stay_kind (boarding or daycare)
    # and stay_month ("YYYY-MM").
    # @param [String] reservation_id A reservation's ID.
    # @param [Hash] params Review attributes.
    # @raise [ArgumentError] If the method arguments are blank.
    # @return [UpwoofListings::Resources::Review, nil].
    def create_reservation_review(reservation_id:, params:)
      raise ArgumentError, 'ID cannot be blank' if reservation_id.blank?

      Resources::Review.parse(request(:post, "reservations/#{reservation_id}/review", params))
    end

    # POST /listings/{id}/review_response
    # Post the listing operator's response to one of the listing's own reviews.
    # @param [String] listing_id A listing's ID.
    # @param [Hash] params Response attributes (review_id, response_body).
    # @raise [ArgumentError] If the method arguments are blank.
    # @return [UpwoofListings::Resources::Review, nil].
    def respond_to_review(listing_id:, params:)
      raise ArgumentError, 'ID cannot be blank' if listing_id.blank?

      Resources::Review.parse(request(:post, "listings/#{listing_id}/review_response", params))
    end
  end
end
