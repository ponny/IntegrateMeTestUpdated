class AddMailchimpListIdToCompetitions < ActiveRecord::Migration[8.0]
  def change
    add_column :competitions, :mailchimp_list_id, :string
  end
end
