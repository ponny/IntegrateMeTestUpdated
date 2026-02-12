class MailchimpSubscribeJob < ApplicationJob
  queue_as :default

  retry_on MailchimpService::SubscriptionError, wait: :polynomially_longer, attempts: 5

  discard_on ActiveJob::DeserializationError

  def perform(entry)
    list_id = entry.competition.mailchimp_list_id
    MailchimpService.new(list_id: list_id).subscribe(entry)
  end
end
