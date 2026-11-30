# frozen_string_literal: true

require "rails_helper"

RSpec.describe HmppsApi::Oauth::Token do
  let(:stubs) { Faraday::Adapter::Test::Stubs.new }
  let(:connections) { [] }

  before do
    Rails.cache.delete("hmpps_auth_jwks_keys")

    allow(Faraday).to receive(:new).and_wrap_original do |original, *args, &configure|
      connection = original.call(*args) do |faraday|
        configure.call(faraday)
        faraday.adapter :test, stubs
      end
      connections << connection
      connection
    end
  end

  describe "#jwks_keys" do
    it "configures timeouts when retrieving the JWKS" do
      stubs.get("/auth/.well-known/jwks.json") do
        [200, {}, { keys: [] }.to_json]
      end

      expect(described_class.allocate.send(:jwks_keys)).to eq([])
      expect(connections.first.options.open_timeout).to eq(Rails.configuration.hmpps_api_open_timeout_seconds)
      expect(connections.first.options.timeout).to eq(Rails.configuration.hmpps_api_timeout_seconds)
    end
  end
end
