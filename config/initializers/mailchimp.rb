Rails.application.config.mailchimp = {
  api_key: ENV["MAILCHIMP_API_KEY"] || Rails.application.credentials.dig(:mailchimp_api_key),
  list_id: ENV["MAILCHIMP_LIST_ID"] || Rails.application.credentials.dig(:mailchimp_list_id)
}
