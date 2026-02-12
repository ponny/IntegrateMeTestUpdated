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
  let(:competition) { Competition.create!(name: "Integration Test") }

  before do
    skip "Set MAILCHIMP_API_KEY and MAILCHIMP_LIST_ID to run integration tests" unless api_key.present? && list_id.present?
  end

  it "subscribes an entry with name and email to MailChimp" do
    email = "integration-test-#{SecureRandom.hex(4)}@example.com"
    entry = Entry.new(competition: competition, name: "Integration Test", email: email)
    # Skip the after_create callback so we control the call
    entry.save!(validate: true)

    response = service.subscribe(entry)

    expect(response).to be_a(Hash)
    expect(response["email_address"]).to eq(email)
    expect(response["status"]).to eq("subscribed")

    # Clean up: archive the test member
    gibbon = Gibbon::Request.new(api_key: api_key)
    subscriber_hash = Digest::MD5.hexdigest(email.downcase)
    gibbon.lists(list_id).members(subscriber_hash).update(body: { status: "unsubscribed" }) rescue nil
  end

  it "subscribes an entry with email only to MailChimp" do
    email = "integration-test-#{SecureRandom.hex(4)}@example.com"
    entry = Entry.new(competition: competition, name: nil, email: email)
    entry.save!(validate: true)

    response = service.subscribe(entry)

    expect(response).to be_a(Hash)
    expect(response["email_address"]).to eq(email)
    expect(response["status"]).to eq("subscribed")

    # Clean up
    gibbon = Gibbon::Request.new(api_key: api_key)
    subscriber_hash = Digest::MD5.hexdigest(email.downcase)
    gibbon.lists(list_id).members(subscriber_hash).update(body: { status: "unsubscribed" }) rescue nil
  end

  it "raises SubscriptionError for duplicate subscribers" do
    email = "integration-dup-#{SecureRandom.hex(4)}@example.com"
    entry = Entry.new(competition: competition, name: "Dup Test", email: email)
    entry.save!(validate: true)

    service.subscribe(entry)

    expect { service.subscribe(entry) }.to raise_error(MailchimpService::SubscriptionError)

    # Clean up
    gibbon = Gibbon::Request.new(api_key: api_key)
    subscriber_hash = Digest::MD5.hexdigest(email.downcase)
    gibbon.lists(list_id).members(subscriber_hash).update(body: { status: "unsubscribed" }) rescue nil
  end
end
