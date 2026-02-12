require "rails_helper"

# Integration spec that makes real calls to the MailChimp API.
# Requires MAILCHIMP_API_KEY and MAILCHIMP_LIST_ID environment variables.
#
# Run with:
#   MAILCHIMP_API_KEY=your-key MAILCHIMP_LIST_ID=your-list-id bundle exec rspec spec/services/mailchimp_service_integration_spec.rb
RSpec.describe MailchimpService, :integration do
  let(:api_key) { ENV["MAILCHIMP_API_KEY"] }
  let(:list_id) { ENV["MAILCHIMP_LIST_ID"] }
  let(:service) { described_class.new(api_key: api_key, list_id: list_id) }
  let(:competition) { Competition.create!(name: "Integration Test", requires_entry_name: false) }

  before do
    skip "Set MAILCHIMP_API_KEY and MAILCHIMP_LIST_ID to run integration tests" unless api_key.present? && list_id.present?
  end

  after do
    # Clean up: unsubscribe the test member
    if defined?(@test_email) && @test_email.present?
      gibbon = Gibbon::Request.new(api_key: api_key)
      subscriber_hash = Digest::MD5.hexdigest(@test_email.downcase)
      gibbon.lists(list_id).members(subscriber_hash).update(body: { status: "unsubscribed" }) rescue nil
    end
  end

  # MailChimp rejects @example.com as fake. Use a real domain with + aliases.
  # Set MAILCHIMP_TEST_EMAIL to your real email, e.g. you@gmail.com
  # Tests will use you+test-abc123@gmail.com style addresses.
  let(:base_email) { ENV.fetch("MAILCHIMP_TEST_EMAIL", "integratemetest@gmail.com") }
  let(:test_domain) { base_email.split("@").last }
  let(:test_local) { base_email.split("@").first }

  it "subscribes an entry with name and email to MailChimp" do
    @test_email = "#{test_local}+test-#{SecureRandom.hex(4)}@#{test_domain}"
    entry = Entry.new(competition: competition, name: "Integration Test", email: @test_email)

    response = service.subscribe(entry)

    expect(response.body["email_address"]).to eq(@test_email)
    expect(response.body["status"]).to eq("subscribed")
  end

  it "subscribes an entry with email only to MailChimp" do
    @test_email = "#{test_local}+test-#{SecureRandom.hex(4)}@#{test_domain}"
    entry = Entry.new(competition: competition, name: nil, email: @test_email)

    response = service.subscribe(entry)

    expect(response.body["email_address"]).to eq(@test_email)
    expect(response.body["status"]).to eq("subscribed")
  end

  it "handles duplicate subscribers gracefully via upsert" do
    @test_email = "#{test_local}+dup-#{SecureRandom.hex(4)}@#{test_domain}"
    entry = Entry.new(competition: competition, name: "First Sub", email: @test_email)

    service.subscribe(entry)

    # Second subscribe with updated name should not raise
    entry_updated = Entry.new(competition: competition, name: "Updated Name", email: @test_email)
    response = service.subscribe(entry_updated)

    expect(response.body["email_address"]).to eq(@test_email)
    expect(response.body["merge_fields"]["FNAME"]).to eq("Updated Name")
  end
end
