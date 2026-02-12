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

      it "upserts email and name to MailChimp" do
        member = double("member", upsert: nil)
        members = double("members")
        lists = double("lists", members: members)
        gibbon = double("gibbon")
        subscriber_hash = Digest::MD5.hexdigest("john@example.com")

        allow(Gibbon::Request).to receive(:new).with(api_key: api_key).and_return(gibbon)
        allow(gibbon).to receive(:lists).with(list_id).and_return(lists)
        allow(lists).to receive(:members).with(subscriber_hash).and_return(member)

        service.subscribe(entry)

        expect(member).to have_received(:upsert).with(
          body: {
            email_address: "john@example.com",
            status_if_new: "subscribed",
            merge_fields: { FNAME: "John Doe" }
          }
        )
      end
    end

    context "with email only" do
      let(:entry) { Entry.new(competition: competition, name: nil, email: "jane@example.com") }

      it "upserts email with empty merge fields" do
        member = double("member", upsert: nil)
        lists = double("lists")
        gibbon = double("gibbon")
        subscriber_hash = Digest::MD5.hexdigest("jane@example.com")

        allow(Gibbon::Request).to receive(:new).with(api_key: api_key).and_return(gibbon)
        allow(gibbon).to receive(:lists).with(list_id).and_return(lists)
        allow(lists).to receive(:members).with(subscriber_hash).and_return(member)

        service.subscribe(entry)

        expect(member).to have_received(:upsert).with(
          body: {
            email_address: "jane@example.com",
            status_if_new: "subscribed",
            merge_fields: {}
          }
        )
      end
    end

    context "when MailChimp returns an error" do
      let(:entry) { Entry.new(competition: competition, email: "fail@example.com") }

      it "raises SubscriptionError" do
        member = double("member")
        lists = double("lists")
        gibbon = double("gibbon")
        subscriber_hash = Digest::MD5.hexdigest("fail@example.com")

        allow(Gibbon::Request).to receive(:new).with(api_key: api_key).and_return(gibbon)
        allow(gibbon).to receive(:lists).with(list_id).and_return(lists)
        allow(lists).to receive(:members).with(subscriber_hash).and_return(member)
        allow(member).to receive(:upsert).and_raise(Gibbon::MailChimpError.new("Bad request"))

        expect { service.subscribe(entry) }.to raise_error(MailchimpService::SubscriptionError)
      end
    end

    context "when API key is blank" do
      let(:service) { described_class.new(api_key: "", list_id: list_id) }
      let(:entry) { Entry.new(competition: competition, email: "skip@example.com") }

      it "does nothing" do
        expect(Gibbon::Request).not_to receive(:new)
        service.subscribe(entry)
      end
    end

    context "when list ID is blank" do
      let(:service) { described_class.new(api_key: api_key, list_id: "") }
      let(:entry) { Entry.new(competition: competition, email: "skip@example.com") }

      it "does nothing" do
        expect(Gibbon::Request).not_to receive(:new)
        service.subscribe(entry)
      end
    end
  end
end
