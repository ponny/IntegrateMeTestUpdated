class MailchimpService
  class SubscriptionError < StandardError; end

  def initialize(api_key: nil, list_id: nil)
    @api_key = api_key || Rails.application.config.mailchimp[:api_key]
    @list_id = list_id || Rails.application.config.mailchimp[:list_id]
  end

  def subscribe(entry)
    return if @api_key.blank? || @list_id.blank?

    gibbon = Gibbon::Request.new(api_key: @api_key)
    subscriber_hash = Digest::MD5.hexdigest(entry.email.downcase)

    merge_fields = {}
    merge_fields[:FNAME] = entry.name if entry.name.present?

    gibbon.lists(@list_id).members(subscriber_hash).upsert(
      body: {
        email_address: entry.email,
        status_if_new: "subscribed",
        merge_fields: merge_fields
      }
    )
  rescue Gibbon::MailChimpError => e
    raise SubscriptionError, e.detail || e.message
  end
end
