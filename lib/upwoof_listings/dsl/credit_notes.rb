require 'upwoof_listings/dsl'

module UpwoofListings
  module DSL::CreditNotes
    # GET /CreditNotes
    # Get credit notes.
    # @param [Hash] params (optional) A hash of query parameters.
    # @return [Array, nil].
    def get_credit_notes(params: nil)
      Resources::CreditNote.parse(request(:get, 'credit_notes/', params, nil))
    end

    # GET /CreditNote/{id}
    # Get a credit note.
    # @param [String] id A credit note's ID.
    # @raise [ArgumentError] If the method arguments are blank.
    # @return [UpwoofListings::Resources::CreditNote, nil].
    def get_credit_note(id:)
      raise ArgumentError, 'ID cannot be blank' if id.blank?

      Resources::CreditNote.parse(request(:get, "credit_notes/#{id}"))
    end

    # POST /credit_notes
    # Create a credit note. For a paid invoice taken in parts (cash, check or card reader parts), invoice_payment_id
    # is required: the part (from get_invoice_payments) the refund goes back through. Omitting it, or naming more than
    # the part has left to refund, raises {UpwoofListings::Errors::ValidationError} (HTTP 422); a part that isn't the
    # invoice's own raises {UpwoofListings::Errors::ResourceNotFoundError}. The customer is emailed and notified
    # in-app, as when it is issued from the listings manager.
    # @param [Hash] params Credit note attributes.
    # @return [UpwoofListings::Resources::CreditNote, nil].
    def create_credit_note(params:)
      Resources::CreditNote.parse(request(:post, 'credit_notes/', params))
    end

    # POST /credit_notes/{id}/void
    # Void a credit note.
    # @param [String] id A credit note's ID.
    # @return [UpwoofListings::Resources::CreditNote, nil].
    def void_credit_note(id:)
      raise ArgumentError, 'ID cannot be blank' if id.blank?

      Resources::CreditNote.parse(request(:post, "credit_notes/#{id}/void"))
    end

    # DELETE /credit_notes/{id}
    # Delete a credit note. Only a credit note that was never issued can be deleted; the API
    # raises a {UpwoofListings::Errors::ClientError} (HTTP 403) for an issued one -- void it
    # instead.
    # @param [String] id A credit note's ID.
    # @return [Boolean].
    def delete_credit_note(id:)
      raise ArgumentError, 'ID cannot be blank' if id.blank?

      request(:delete, "credit_notes/#{id}").status == 204
    end
  end
end
