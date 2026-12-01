# frozen_string_literal: true

require 'spec_helper'

describe 'Batch 33 and 34 API changes' do
  let(:client) { UpwoofListings.client }
  let(:base_url) { UpwoofListings.url.chomp('/') }
  let(:api_key) { UpwoofListings.api_key }
  let(:json) { { 'Content-Type' => 'application/json' } }

  describe 'POST /reservations' do
    let(:url) { "#{base_url}/reservations/?access_token=#{api_key}" }
    let(:base) do
      { listing_id: 1, customer_id: 2, when_reservation_start: '2026-12-07', when_reservation_finish: '2026-12-09' }
    end

    it 'books several pets with chosen windows' do
      params = base.merge(pet_ids: [3, 4], drop_off_window_id: 7, pick_up_window_id: 8)
      stub = stub_request(:post, url).with(body: params.to_json)
                                     .to_return(status: 201, body: { id: 5 }.to_json, headers: json)

      expect(client.create_reservation(params: params)).to be_a(Reservation)
      expect(stub).to have_been_requested
    end

    it 'accepts string keys' do
      params = { 'listing_id' => 1, 'pet_id' => 3 }
      stub_request(:post, url).to_return(status: 201, body: { id: 5 }.to_json, headers: json)

      expect(client.create_reservation(params: params)).to be_a(Reservation)
    end

    it 'refuses both or neither of pet_id and pet_ids' do
      expect { client.create_reservation(params: base.merge(pet_id: 3, pet_ids: [3])) }
        .to raise_error(ArgumentError, 'Send exactly one of pet_id and pet_ids')
      expect { client.create_reservation(params: base) }
        .to raise_error(ArgumentError, 'Send exactly one of pet_id and pet_ids')
    end

    %w[window_not_offered too_many_pets].each do |code|
      it "raises a ValidationError for #{code}" do
        stub_request(:post, url).to_return(status: 422, headers: json,
                                           body: { error: code, message: 'Refused' }.to_json)

        expect { client.create_reservation(params: base.merge(pet_ids: [3])) }
          .to raise_error(UpwoofListings::Errors::ValidationError) { |e| expect(e.body['error']).to eq(code) }
      end
    end
  end

  describe 'changing a stay\'s pets' do
    let(:url) { "#{base_url}/reservations/5?access_token=#{api_key}" }

    it 'sends pet_ids with override and acknowledged' do
      params = { pet_ids: [3, 4], override: true, acknowledged: true }
      stub = stub_request(:patch, url).with(body: params.to_json)
                                      .to_return(status: 200, body: { id: 5 }.to_json, headers: json)

      expect(client.patch_reservation(id: 5, params: params)).to be_a(Reservation)
      expect(stub).to have_been_requested
    end

    it 'raises a ValidationError carrying the issues' do
      body = { error: 'pets_not_changed', errors: [],
               issues: [{ key: 'evaluation', message: 'Rex needs an evaluation', overridable: true }] }
      stub_request(:put, url).to_return(status: 422, headers: json, body: body.to_json)

      expect { client.update_reservation(id: 5, params: { pet_ids: [3] }) }
        .to raise_error(UpwoofListings::Errors::ValidationError) { |e|
          expect(e.body['error']).to eq('pets_not_changed')
          expect(e.body['issues'].first['overridable']).to be(true)
        }
    end
  end

  describe 'listings' do
    it 'sets the stay billing basis' do
      stub = stub_request(:patch, "#{base_url}/listings/1?access_token=#{api_key}")
             .with(body: { stay_billing_basis: 'per_calendar_day' }.to_json)
             .to_return(status: 200, headers: json, body: { id: 1, stay_billing_basis: 'per_calendar_day' }.to_json)

      listing = client.patch_listing(id: 1, params: { stay_billing_basis: 'per_calendar_day' })
      expect(listing['stay_billing_basis']).to eq('per_calendar_day')
      expect(stub).to have_been_requested
    end
  end

  describe 'orders' do
    it 'returns store credit and membership credit holds' do
      body = { id: 3, store_credit_holds: [{ id: 1, amount_cents: 2000, store_credit_account_id: 4 }],
               membership_credit_holds: [{ id: 2, credits_used: 2, customer_membership_id: 6 }] }
      stub_request(:get, "#{base_url}/orders/3?access_token=#{api_key}")
        .to_return(status: 200, headers: json, body: body.to_json)

      order = client.get_order(id: 3)
      expect(order['store_credit_holds'].first['store_credit_account_id']).to eq(4)
      expect(order['membership_credit_holds'].first['credits_used']).to eq(2)
    end
  end

  describe 'invoice payments' do
    it 'returns a deposit part' do
      stub_request(:get, "#{base_url}/invoices/9/payments?access_token=#{api_key}")
        .to_return(status: 200, headers: json,
                   body: [{ id: 1, tender: 'deposit', deposit_invoice_id: 8, refundable_cents: 0 }].to_json)

      part = client.get_invoice_payments(invoice_id: 9).first
      expect(part['tender']).to eq('deposit')
      expect(part['deposit_invoice_id']).to eq(8)
    end
  end

  describe 'store credit' do
    it 'adjusts with complimentary false' do
      params = { listing_id: 1, amount_cents: 500, reason: 'Paid at the desk', complimentary: false }
      stub = stub_request(:post, "#{base_url}/customers/2/store_credit/adjustments?access_token=#{api_key}")
             .with(body: params.to_json)
             .to_return(status: 201, headers: json, body: { id: 3, complimentary: false }.to_json)

      expect(client.adjust_customer_store_credit(customer_id: 2, params: params)['complimentary']).to be(false)
      expect(stub).to have_been_requested
    end
  end

  describe 'reviews' do
    it "accepts 200 when the customer's earlier review is updated" do
      stub_request(:post, "#{base_url}/reservations/5/review?access_token=#{api_key}")
        .to_return(status: 200, headers: json,
                   body: { id: 1, reviewer_name: 'Ana H.', stay_kind: 'daycare', stay_month: '2026-03' }.to_json)

      review = client.create_reservation_review(reservation_id: 5, params: { rating: 5, body: 'Great' })
      expect(review['id']).to eq(1)
      expect(review['stay_month']).to eq('2026-03')
    end
  end

  describe 'pet evaluations' do
    it 'records a result that never expires' do
      params = { pet_id: 3, result: 'passed', never_expires: true }
      stub = stub_request(:post, "#{base_url}/reservations/5/pet_evaluations?access_token=#{api_key}")
             .with(body: params.to_json)
             .to_return(status: 201, headers: json, body: { id: 2, expires_on: nil }.to_json)

      expect(client.create_reservation_pet_evaluation(reservation_id: 5, params: params)['expires_on']).to be_nil
      expect(stub).to have_been_requested
    end
  end

  describe 'medication plans' do
    it 'sends and returns the as-needed limits' do
      params = { listing_id: 1, medication_name: 'Gabapentin', frequency: 'as_needed', max_doses_per_day: 3,
                 min_hours_between_doses: 4.5 }
      stub_request(:post, "#{base_url}/pets/2/medication_plans?access_token=#{api_key}")
        .with(body: params.to_json)
        .to_return(status: 201, headers: json,
                   body: { id: 6, max_doses_per_day: 3, min_hours_between_doses: 4.5 }.to_json)

      plan = client.create_pet_medication_plan(pet_id: 2, params: params)
      expect(plan['min_hours_between_doses']).to eq(4.5)
    end
  end

  describe 'training waitlist entries' do
    it 'filters by expired' do
      stub_request(:get, "#{base_url}/training_courses/4/waitlist_entries")
        .with(query: { access_token: api_key, status: 'expired' })
        .to_return(status: 200, headers: json,
                   body: [{ id: 1, status: 'expired', offer_expires_at: '2026-12-01T10:00:00Z' }].to_json)

      entry = client.get_training_course_waitlist_entries(training_course_id: 4, params: { status: 'expired' }).first
      expect(entry['offer_expires_at']).to eq('2026-12-01T10:00:00Z')
    end
  end
end
