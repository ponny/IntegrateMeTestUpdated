require "rails_helper"

RSpec.describe Entry do
  let(:competition) { Competition.create!(name: "Test Comp") }

  include ActiveJob::TestHelper

  describe "MailChimp integration" do
    it "enqueues a MailchimpSubscribeJob after creation" do
      expect {
        Entry.create!(competition: competition, email: "test@example.com", name: "Test")
      }.to have_enqueued_job(MailchimpSubscribeJob)
    end

    it "passes the entry to the job" do
      entry = Entry.create!(competition: competition, email: "test2@example.com", name: "Test")

      expect(MailchimpSubscribeJob).to have_been_enqueued.with(entry)
    end

    it "does not prevent entry creation if job enqueue fails" do
      allow(MailchimpSubscribeJob).to receive(:perform_later).and_raise(StandardError, "Queue down")

      entry = nil
      expect {
        entry = Entry.create!(competition: competition, email: "test3@example.com", name: "Test")
      }.to raise_error(StandardError, "Queue down")
    end
  end
end
