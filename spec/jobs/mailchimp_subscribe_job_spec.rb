require "rails_helper"

RSpec.describe MailchimpSubscribeJob do
  include ActiveJob::TestHelper

  let(:competition) { Competition.create!(name: "Test Comp", mailchimp_list_id: "list123") }
  let(:entry) { Entry.new(competition: competition, email: "test@example.com", name: "Test User") }

  before do
    entry.save!(validate: true)
    # Clear the job that was enqueued by after_create
    clear_enqueued_jobs
  end

  it "calls MailchimpService with the competition's list_id" do
    service = instance_double(MailchimpService)
    allow(MailchimpService).to receive(:new).with(list_id: "list123").and_return(service)
    allow(service).to receive(:subscribe).with(entry)

    perform_enqueued_jobs do
      described_class.perform_later(entry)
    end

    expect(service).to have_received(:subscribe).with(entry)
  end

  it "uses nil list_id when competition has no mailchimp_list_id" do
    competition.update!(mailchimp_list_id: nil)
    service = instance_double(MailchimpService)
    allow(MailchimpService).to receive(:new).with(list_id: nil).and_return(service)
    allow(service).to receive(:subscribe).with(entry)

    perform_enqueued_jobs do
      described_class.perform_later(entry)
    end

    expect(service).to have_received(:subscribe).with(entry)
  end

  it "retries on SubscriptionError" do
    service = instance_double(MailchimpService)
    allow(MailchimpService).to receive(:new).with(list_id: "list123").and_return(service)
    allow(service).to receive(:subscribe).and_raise(MailchimpService::SubscriptionError, "API error")

    assert_enqueued_with(job: described_class) do
      described_class.perform_later(entry)
    end
  end
end
