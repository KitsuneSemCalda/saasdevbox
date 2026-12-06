require "rails_helper"

RSpec.describe Note do
  subject(:note) { build(:note) }

  it { is_expected.to validate_presence_of(:title) }
  it { is_expected.to validate_length_of(:title).is_at_most(200) }

  it "has a valid factory" do
    expect(note).to be_valid
  end

  # Property: a title is valid exactly when it has a visible character and at
  # most 200 characters, whatever the characters are.
  describe "title, as a property" do
    let(:titles) do
      PropCheck::Generators.array(PropCheck::Generators.printable_ascii_char, max: 300).map(&:join)
    end

    it "is valid exactly when it is non-blank and at most 200 characters" do
      PropCheck.forall(titles) do |title|
        expected = title.strip.present? && title.length <= 200
        expect(described_class.new(title: title).valid?).to eq(expected)
      end
    end
  end
end
