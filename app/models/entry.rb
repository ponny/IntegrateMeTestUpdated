class Entry < ApplicationRecord
  EMAIL_REGEX = /\A[A-Z0-9._%a-z\-+]+@(?:[A-Z0-9a-z\-]+\.)+[A-Za-z]{2,12}\z/

  belongs_to :competition

  before_validation :clean_email
  after_create :subscribe_to_mailchimp

  validates :email, presence: true, format: { with: EMAIL_REGEX, allow_blank: true, allow_nil: true },
                    uniqueness: { scope: :competition_id, message: "has already entered this competition" }
  validates :name, presence: true, if: :requires_name

  private
    def clean_email
      self.email = email.downcase.strip if email.present?
    end

    def requires_name
      competition.requires_entry_name?
    end

    def subscribe_to_mailchimp
      MailchimpService.new.subscribe(self)
    rescue MailchimpService::SubscriptionError => e
      Rails.logger.error("MailChimp subscription failed for entry #{id}: #{e.message}")
    end
end
