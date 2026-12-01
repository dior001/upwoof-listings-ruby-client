# frozen_string_literal: true

require 'upwoof_listings/dsl'

module UpwoofListings
  # What a customer owes one of the caller's listings, aged by due date, and their payment terms there. The customer
  # is found among the listing's own or its group's customers; a listing that isn't the caller's, or a customer that
  # isn't one of its customers, raises {UpwoofListings::Errors::ResourceNotFoundError}.
  module DSL::CustomerBalances
    # GET /customers/{customer_id}/balance
    # Any team member of the listing (a permission group denying Invoices raises
    # {UpwoofListings::Errors::ClientError}, HTTP 403). All amounts are cents of the listing's currency.
    # @param [String] customer_id A customer's ID.
    # @param [String] listing_id One of the caller's listings.
    # @raise [ArgumentError] If the method arguments are blank.
    # @return [UpwoofListings::Resources::CustomerBalance, nil].
    def get_customer_balance(customer_id:, listing_id:)
      raise ArgumentError, 'ID cannot be blank' if customer_id.blank?
      raise ArgumentError, 'Listing ID cannot be blank' if listing_id.blank?

      Resources::CustomerBalance.parse(
        request(:get, "customers/#{customer_id}/balance", { listing_id: listing_id }, nil)
      )
    end

    # PUT /customers/{customer_id}/payment_terms
    # Sets the customer's own payment terms at the listing (days: 0 for due on receipt, the day after the stay, or
    # 7, 14 or 30), or, with days nil, puts them back on the listing's own. Applies to invoices raised from then on.
    # Owner/manager of the listing only (else {UpwoofListings::Errors::ClientError}, HTTP 403); any other days value
    # is refused (HTTP 400). Returns the balance with the terms now in force.
    # @param [String] customer_id A customer's ID.
    # @param [String] listing_id One of the caller's listings, where the terms apply.
    # @param [Integer, nil] days (optional) 0, 7, 14 or 30; nil for the listing's own terms.
    # @raise [ArgumentError] If the method arguments are blank.
    # @return [UpwoofListings::Resources::CustomerBalance, nil].
    def update_customer_payment_terms(customer_id:, listing_id:, days: nil)
      raise ArgumentError, 'ID cannot be blank' if customer_id.blank?
      raise ArgumentError, 'Listing ID cannot be blank' if listing_id.blank?

      params = { listing_id: listing_id }
      params[:days] = days unless days.nil?
      Resources::CustomerBalance.parse(request(:put, "customers/#{customer_id}/payment_terms", params))
    end
  end
end
