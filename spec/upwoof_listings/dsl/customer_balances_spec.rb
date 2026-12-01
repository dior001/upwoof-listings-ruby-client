# frozen_string_literal: true

require 'spec_helper'

describe UpwoofListings::DSL::CustomerBalances do
  let(:client) { UpwoofListings.client }
  let(:base_url) { UpwoofListings.url.chomp('/') }
  let(:api_key) { UpwoofListings.api_key }
  let(:json) { { 'Content-Type' => 'application/json' } }
  let(:balance) do
    { customer_id: 2, listing_id: 1, currency: 'NZD', balance_cents: 9000, current_cents: 4000,
      days_1_30_cents: 5000, days_31_60_cents: 0, days_61_90_cents: 0, days_over_90_cents: 0, overdue_cents: 5000,
      open_invoice_count: 2, oldest_due_on: '2026-11-20', payment_terms_days: 14, payment_terms_source: 'customer' }
  end

  describe '#get_customer_balance' do
    it 'returns what the customer owes the listing' do
      stub_request(:get, "#{base_url}/customers/2/balance")
        .with(query: { access_token: api_key, listing_id: '1' })
        .to_return(status: 200, body: balance.to_json, headers: json)

      result = client.get_customer_balance(customer_id: 2, listing_id: 1)
      expect(result).to be_a(CustomerBalance)
      expect(result['overdue_cents']).to eq(5000)
      expect(result['payment_terms_source']).to eq('customer')
    end

    it 'raises an ArgumentError for a blank customer or listing' do
      expect { client.get_customer_balance(customer_id: '', listing_id: 1) }
        .to raise_error(ArgumentError, 'ID cannot be blank')
      expect { client.get_customer_balance(customer_id: 2, listing_id: nil) }
        .to raise_error(ArgumentError, 'Listing ID cannot be blank')
    end

    it 'raises a ResourceNotFoundError for a customer not at the listing' do
      stub_request(:get, "#{base_url}/customers/2/balance")
        .with(query: { access_token: api_key, listing_id: '1' })
        .to_return(status: 404, body: { error: 'Not found' }.to_json, headers: json)

      expect { client.get_customer_balance(customer_id: 2, listing_id: 1) }
        .to raise_error(UpwoofListings::Errors::ResourceNotFoundError)
    end
  end

  describe '#update_customer_payment_terms' do
    let(:url) { "#{base_url}/customers/2/payment_terms?access_token=#{api_key}" }

    it "sets the customer's own terms" do
      stub_request(:put, url).with(body: { listing_id: 1, days: 14 }.to_json)
                             .to_return(status: 200, body: balance.to_json, headers: json)

      result = client.update_customer_payment_terms(customer_id: 2, listing_id: 1, days: 14)
      expect(result).to be_a(CustomerBalance)
      expect(result['payment_terms_days']).to eq(14)
    end

    it 'sends due on receipt (0)' do
      stub = stub_request(:put, url).with(body: { listing_id: 1, days: 0 }.to_json)
                                    .to_return(status: 200, body: balance.to_json, headers: json)

      client.update_customer_payment_terms(customer_id: 2, listing_id: 1, days: 0)
      expect(stub).to have_been_requested
    end

    it "puts them back on the listing's terms when days is left out" do
      stub = stub_request(:put, url).with(body: { listing_id: 1 }.to_json)
                                    .to_return(status: 200, headers: json,
                                               body: balance.merge(payment_terms_source: 'listing').to_json)

      expect(client.update_customer_payment_terms(customer_id: 2, listing_id: 1)['payment_terms_source'])
        .to eq('listing')
      expect(stub).to have_been_requested
    end

    it 'raises a ClientError for a staff member' do
      stub_request(:put, url).to_return(status: 403, body: { error: 'Forbidden' }.to_json, headers: json)

      expect { client.update_customer_payment_terms(customer_id: 2, listing_id: 1, days: 7) }
        .to raise_error(UpwoofListings::Errors::ClientError)
    end

    it 'raises an ArgumentError for a blank customer or listing' do
      expect { client.update_customer_payment_terms(customer_id: nil, listing_id: 1) }
        .to raise_error(ArgumentError, 'ID cannot be blank')
      expect { client.update_customer_payment_terms(customer_id: 2, listing_id: '') }
        .to raise_error(ArgumentError, 'Listing ID cannot be blank')
    end
  end
end
