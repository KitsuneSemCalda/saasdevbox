require "test_helper"

class NoteTest < ActiveSupport::TestCase
  test "requires a title of at most 200 characters" do
    assert_not Note.new(title: " ").valid?
    assert_not Note.new(title: "a" * 201).valid?
    assert Note.new(title: "a" * 200).valid?
  end
end
