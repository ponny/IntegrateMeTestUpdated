require "rails_helper"

RSpec.describe Entry do
  let(:competition) { Competition.create!(name: "Test Comp") }

  before do
    allow_any_instance_of(MailchimpService).to receive(:subscribe)
  end

  describe "MailChimp integration" do
    it "subscribes to MailChimp after creation" do
      service = instance_double(MailchimpService)
      allow(MailchimpService).to receive(:new).and_return(service)
      allow(service).to receive(:subscribe)

      entry = Entry.create!(competition: competition, email: "test@example.com", name: "Test")

      expect(service).to have_received(:subscribe).with(entry)
    end

    it "does not prevent entry creation when MailChimp fails" do
      service = instance_double(MailchimpService)
      allow(MailchimpService).to receive(:new).and_return(service)
      allow(service).to receive(:subscribe).and_raise(MailchimpService::SubscriptionError, "API error")

      entry = Entry.create!(competition: competition, email: "test2@example.com", name: "Test")

      expect(entry).to be_persisted
    end

    it "logs the error when MailChimp fails" do
      service = instance_double(MailchimpService)
      allow(MailchimpService).to receive(:new).and_return(service)
      allow(service).to receive(:subscribe).and_raise(MailchimpService::SubscriptionError, "API error")

      expect(Rails.logger).to receive(:error).with(/MailChimp subscription failed/)

      Entry.create!(competition: competition, email: "test3@example.com", name: "Test")
    end
  end
end
