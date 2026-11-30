# frozen_string_literal: true

require "rails_helper"

RSpec.describe HmppsApi::Oauth::Client do
  subject(:client) { described_class.new("https://sign-in.example.test") }

  let(:stubs) { Faraday::Adapter::Test::Stubs.new }
  let(:connections) { [] }

  before do
    allow(Faraday).to receive(:new).and_wrap_original do |original, *args, &configure|
      connection = original.call(*args) do |faraday|
        configure.call(faraday)
        faraday.adapter :test, stubs
      end
      connections << connection
      connection
    end
  end

  describe "#post" do
    it "uses Basic authentication and parses the JSON response" do
      route = "/auth/oauth/token?grant_type=client_credentials"
      expected_credentials = "#{Rails.configuration.nomis_oauth_client_id}:#{Rails.configuration.nomis_oauth_client_secret}"
      stubs.post(route) do |env|
        expect(env.request_headers["Authorization"]).to eq("Basic #{Base64.strict_encode64(expected_credentials)}")
        [200, {}, { access_token: "token" }.to_json]
      end

      expect(client.post(route)).to eq("access_token" => "token")
    end
  end

  it "configures the OAuth connection timeouts" do
    client

    expect(connections.first.options.open_timeout).to eq(Rails.configuration.hmpps_api_open_timeout_seconds)
    expect(connections.first.options.timeout).to eq(Rails.configuration.hmpps_api_timeout_seconds)
  end
end
