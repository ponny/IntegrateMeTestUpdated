class Competition < ApplicationRecord
  has_many :entries, inverse_of: :competition

  validates :name, presence: true
end
