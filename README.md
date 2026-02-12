# Getting the app running

1. `bundle install`
2. `bin/rails db:migrate`
3. `RAILS_ENV=test bin/rails db:migrate`
4. `bin/rails db:seed`
5. `bundle exec rspec`
6. `bin/rails s`

# MailChimp Integration

## Setup

1. Create a [MailChimp](https://mailchimp.com) account (or use an existing one).
2. Create an **Audience** (list) in MailChimp.
3. Generate an **API key** under Account → Extras → API keys.
4. Set environment variables:

```bash
export MAILCHIMP_API_KEY=your-api-key-us1
export MAILCHIMP_LIST_ID=your-audience-id
```

5. Re-seed the database so competitions get the list ID:

```bash
bin/rails db:seed
```

Each competition can also have its own `mailchimp_list_id`. The global `MAILCHIMP_LIST_ID` is used as a fallback.

## How it works

- When an entry is created, a **background job** (`MailchimpSubscribeJob`) is enqueued.
- The job calls `MailchimpService#subscribe`, which **upserts** the subscriber via the MailChimp API v3.
- Upsert means existing subscribers are updated (not duplicated or errored).
- The entry's **name** (if present) is sent as the `FNAME` merge field.
- Failed jobs are **retried with polynomial backoff** (up to 5 attempts).
- MailChimp errors never block entry creation.

## Running specs

```bash
# Unit specs (stubbed, no MailChimp account needed)
bundle exec rspec

# Integration specs (actually sends to MailChimp)
MAILCHIMP_API_KEY=your-key MAILCHIMP_LIST_ID=your-list-id bundle exec rspec spec/services/mailchimp_service_integration_spec.rb
```

# Notes
* Similar to our real working environment, you won't be given all the requirements for a task.  It's up to the developer to be conscientious and discover requirements.
* The idea of this test is to see if you can write production-ready code.  No nasty surprises/bugs.
* If you decide not to do something due to time constraints then list it with the reason and suggested solution in your pull request.  If your app is missing something that we expected and you don't list it, we'll assume that you did not consider the requirement properly.
* If you're unsure, ask questions.
