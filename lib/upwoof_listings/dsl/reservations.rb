require 'upwoof_listings/dsl'

module UpwoofListings
  module DSL::Reservations
    # GET /Reservations
    # Get reservations.
    # @param [Hash] params (optional) A hash of query parameters.
    # @return [Array, nil].
    def get_reservations(params: nil)
      Resources::Reservation.parse(request(:get, 'reservations/', params, nil))
    end

    # GET /Reservation/{id}
    # Get a reservation. Its review_deadline says when a request awaiting review is cancelled unless it is answered.
    # @param [String] id A reservation's ID.
    # @raise [ArgumentError] If the method arguments are blank.
    # @return [UpwoofListings::Resources::Reservation, nil].
    def get_reservation(id:)
      raise ArgumentError, 'ID cannot be blank' if id.blank?

      Resources::Reservation.parse(request(:get, "reservations/#{id}"))
    end

    # POST /reservations
    # Book a confirmed stay, as a team member booking it would: the optional accommodation_id (else the best fit
    # for the pets), the drop-off and pick-up windows asked for (else the check-in day's first drop-off and the
    # check-out day's last pick-up window; ignored for a daycare unit), and its order. when_reservation_start and
    # when_reservation_finish are the check-in and check-out calendar days (any time of day is ignored; arrival and
    # departure times are chosen by window id). Send exactly one of pet_id (one pet) or pet_ids (several pets on one
    # stay), each the customer's household's and known to the listing (else
    # {UpwoofListings::Errors::ResourceNotFoundError}). A stay that can't be booked raises
    # {UpwoofListings::Errors::ValidationError} (HTTP 422) and nothing is created: inactive pets (every one named),
    # or body['error'] one of accommodation_not_found, no_accommodation, no_window, window_not_offered,
    # too_many_pets, no_capacity, over_species_cap, breed_not_accepted, acknowledgement_required,
    # evaluation_required or invalid_stay, with a message saying why.
    # @param [Hash] params customer_id, listing_id, when_reservation_start, when_reservation_finish, one of pet_id
    #   or pet_ids, and optional accommodation_id, drop_off_window_id and pick_up_window_id.
    # @raise [ArgumentError] Unless params has exactly one of pet_id and pet_ids.
    # @return [UpwoofListings::Resources::Reservation, nil].
    def create_reservation(params:)
      given = %i[pet_id pet_ids].count { |key| params.key?(key) || params.key?(key.to_s) }
      raise ArgumentError, 'Send exactly one of pet_id and pet_ids' unless given == 1

      Resources::Reservation.parse(request(:post, 'reservations/', params))
    end

    # PUT /reservations/{id}
    # Update a reservation.
    # Changing when_reservation_start/when_reservation_finish runs the same availability check as the
    # listing manager, rebuilds the order and fires reservation.duration_changed (and its webhook).
    # pet_ids (every pet the stay should carry: its own and the customer household's pets its accommodation takes)
    # changes the stay's pets and rebuilds the order while the stay is awaiting review, confirmed or checked in and
    # not yet invoiced, before any date change in the same request. With pet_ids, override: true goes past a missing
    # evaluation or the daily dog or cat limit (owner/manager only) and missing vaccinations on a checked-in stay
    # (recorded on the stay), and acknowledged: true acknowledges the breed policy of a breed being added that needs
    # it. Pets that can't be changed raise ValidationError with body['error'] pets_not_changed, body['errors'] (hard
    # refusals) and body['issues'] (each key, message and overridable; key one of breed_not_accepted,
    # breed_acknowledgement, evaluation, species_cap, vaccinations, vaccinations_warning). A caller who may not
    # change the stay's pets raises ClientError (HTTP 403).
    # @raise [UpwoofListings::Errors::ValidationError] (HTTP 422) If the API refuses the change; its
    #   reasons are in #errors. So does a reservation whose every pet is inactive (deactivated); its dates are
    #   left unchanged.
    # @param [String] id A reservation's ID.
    # @param [Hash] params Reservation attributes.
    # @return [UpwoofListings::Resources::Reservation, nil].
    def update_reservation(id:, params:)
      raise ArgumentError, 'ID cannot be blank' if id.blank?

      Resources::Reservation.parse(request(:put, "reservations/#{id}", params))
    end

    # PATCH /reservations/{id}
    # Partially update a reservation.
    # Changing when_reservation_start/when_reservation_finish runs the same availability check as the
    # listing manager, rebuilds the order and fires reservation.duration_changed (and its webhook).
    # pet_ids (every pet the stay should carry: its own and the customer household's pets its accommodation takes)
    # changes the stay's pets and rebuilds the order while the stay is awaiting review, confirmed or checked in and
    # not yet invoiced, before any date change in the same request. With pet_ids, override: true goes past a missing
    # evaluation or the daily dog or cat limit (owner/manager only) and missing vaccinations on a checked-in stay
    # (recorded on the stay), and acknowledged: true acknowledges the breed policy of a breed being added that needs
    # it. Pets that can't be changed raise ValidationError with body['error'] pets_not_changed, body['errors'] (hard
    # refusals) and body['issues'] (each key, message and overridable; key one of breed_not_accepted,
    # breed_acknowledgement, evaluation, species_cap, vaccinations, vaccinations_warning). A caller who may not
    # change the stay's pets raises ClientError (HTTP 403).
    # @raise [UpwoofListings::Errors::ValidationError] (HTTP 422) If the API refuses the change; its
    #   reasons are in #errors. So does a reservation whose every pet is inactive (deactivated); its dates are
    #   left unchanged.
    # @param [String] id A reservation's ID.
    # @param [Hash] params Reservation attributes.
    # @return [UpwoofListings::Resources::Reservation, nil].
    def patch_reservation(id:, params:)
      raise ArgumentError, 'ID cannot be blank' if id.blank?

      Resources::Reservation.parse(request(:patch, "reservations/#{id}", params))
    end

    # POST /reservations/{id}/cancel
    # Cancel an awaiting_review or confirmed reservation on the listing's own behalf: a phone cancellation, or
    # an off-platform booking with no customer login to cancel it themselves. mode apply_policy (the default)
    # applies the listing's own cancellation policy, exactly as a customer self-cancelling would; mode
    # full_refund (owner/manager only) overrides it and refunds any deposit paid in full, regardless of the
    # cancellation window.
    # @raise [ArgumentError] If id or reason is blank.
    # @raise [UpwoofListings::Errors::ValidationError] (HTTP 422) If the cancellation itself is refused (e.g.
    #   an unrefunded payment blocks it); its reasons are in #errors.
    # @param [String] id A reservation's ID.
    # @param [String] reason Why the reservation is being cancelled.
    # @param [String] mode (optional) apply_policy (the default) or full_refund.
    # @return [UpwoofListings::Resources::Reservation, nil].
    def cancel_reservation(id:, reason:, mode: nil)
      raise ArgumentError, 'ID cannot be blank' if id.blank?
      raise ArgumentError, 'Reason cannot be blank' if reason.blank?

      params = { reason: reason }
      params[:mode] = mode if mode.present?
      Resources::Reservation.parse(request(:post, "reservations/#{id}/cancel", params))
    end

    # PATCH /reservations/{reservation_id}/unit_assignments/{unit_assignment_id}
    # Place one of a stay's accommodation_assignments in a physical unit (run or kennel) of its accommodation, or,
    # with no accommodation_unit_id, take it out of its unit. Any team member of the stay's listing. Raises
    # {UpwoofListings::Errors::ResourceNotFoundError} for a stay that isn't at the caller's listings, an assignment
    # that isn't the stay's, or a unit that isn't an active unit of its accommodation, and
    # {UpwoofListings::Errors::ValidationError} (HTTP 422, "The unit is taken by another stay on some of these
    # nights") when another stay holds the unit on any of this stay's nights.
    # @param [String] reservation_id A reservation's ID.
    # @param [String] unit_assignment_id The id of one of the reservation's accommodation_assignments.
    # @param [String] accommodation_unit_id (optional) An active unit of that assignment's accommodation.
    # @raise [ArgumentError] If the method arguments are blank.
    # @return [UpwoofListings::Resources::ReservationAccommodationAssignment, nil].
    def update_reservation_unit_assignment(reservation_id:, unit_assignment_id:, accommodation_unit_id: nil)
      raise ArgumentError, 'ID cannot be blank' if reservation_id.blank? || unit_assignment_id.blank?

      Resources::ReservationAccommodationAssignment.parse(
        request(:patch, "reservations/#{reservation_id}/unit_assignments/#{unit_assignment_id}",
                { accommodation_unit_id: accommodation_unit_id })
      )
    end
  end
end
