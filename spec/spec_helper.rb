require 'simplecov'
SimpleCov.start do
  skip '/spec/'
  enable_coverage :branch
  cover 'lib/**/*.rb'
  # Fail the run if line coverage regresses below 100%.
  minimum_coverage line: 100
end

require 'webmock/rspec'
require 'upwoof_listings'
include UpwoofListings::Resources

# Credentials come from the environment, falling back to values that are obviously fake. Nothing
# here reads config/gem_secret.yml: the suite talks only to WebMock, so a checkout with no
# credentials at all still runs green.
TEST_API_KEY = ENV.fetch('UPWOOF_LISTINGS_API_KEY', 'test_api_key').freeze
TEST_API_URL = ENV.fetch('UPWOOF_LISTINGS_URL', 'https://listings.test/api/v1/').freeze

RSpec.configure do |config|
  config.before do
    UpwoofListings.api_key = TEST_API_KEY
    UpwoofListings.url = TEST_API_URL
  end
end
