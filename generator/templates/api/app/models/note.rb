# A short text the client creates and lists. Synthetic example data.
class Note < ApplicationRecord
  validates :title, presence: true, length: { maximum: 200 }
end
