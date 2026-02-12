require "rails_helper"

RSpec.describe MailchimpService do
  let(:api_key) { "test-api-key-us1" }
  let(:list_id) { "abc123" }
  let(:service) { described_class.new(api_key: api_key, list_id: list_id) }
  let(:competition) { Competition.create!(name: "Test Competition", requires_entry_name: false) }

  # Build entries without saving to avoid triggering the after_create callback
  describe "#subscribe" do
    context "with name and email" do
      let(:entry) { Entry.new(competition: competition, name: "John Doe", email: "john@example.com") }

      it "sends email and name to MailChimp" do
        members = double("members", create: nil)
        lists = double("lists", members: members)
        gibbon = double("gibbon")

        allow(Gibbon::Request).to receive(:new).with(api_key: api_key).and_return(gibbon)
        allow(gibbon).to receive(:lists).with(list_id).and_return(lists)

        service.subscribe(entry)

        expect(members).to have_received(:create).with(
          body: {
            email_address: "john@example.com",
            status: "subscribed",
            merge_fields: { FNAME: "John Doe" }
          }
        )
      end
    end

    context "with email only" do
      let(:entry) { Entry.new(competition: competition, name: nil, email: "jane@example.com") }

      it "sends email with empty merge fields" do
        members = double("members", create: nil)
        lists = double("lists", members: members)
        gibbon = double("gibbon")

        allow(Gibbon::Request).to receive(:new).with(api_key: api_key).and_return(gibbon)
        allow(gibbon).to receive(:lists).with(list_id).and_return(lists)

        service.subscribe(entry)

        expect(members).to have_received(:create).with(
          body: {
            email_address: "jane@example.com",
            status: "subscribed",
            merge_fields: {}
          }
        )
      end
    end

    context "when MailChimp returns an error" do
      let(:entry) { Entry.new(competition: competition, email: "fail@example.com") }

      it "raises SubscriptionError" do
        gibbon = double("gibbon")
        members = double("members")
        lists = double("lists", members: members)

        allow(Gibbon::Request).to receive(:new).with(api_key: api_key).and_return(gibbon)
        allow(gibbon).to receive(:lists).with(list_id).and_return(lists)
        allow(members).to receive(:create).and_raise(Gibbon::MailChimpError.new("Member exists"))

        expect { service.subscribe(entry) }.to raise_error(MailchimpService::SubscriptionError)
      end
    end

    context "when API key is blank" do
      let(:service) { described_class.new(api_key: nil, list_id: list_id) }
      let(:entry) { Entry.new(competition: competition, email: "skip@example.com") }

      it "does nothing" do
        expect(Gibbon::Request).not_to receive(:new)
        service.subscribe(entry)
      end
    end

    context "when list ID is blank" do
      let(:service) { described_class.new(api_key: api_key, list_id: nil) }
      let(:entry) { Entry.new(competition: competition, email: "skip@example.com") }

      it "does nothing" do
        expect(Gibbon::Request).not_to receive(:new)
        service.subscribe(entry)
      end
    end
  end
end
