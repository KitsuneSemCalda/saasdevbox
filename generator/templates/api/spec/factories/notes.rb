FactoryBot.define do
  factory :note do
    sequence(:title) { |number| "Note #{number}" }
  end
end
