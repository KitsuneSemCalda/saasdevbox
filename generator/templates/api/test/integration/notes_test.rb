require "test_helper"

class NotesTest < ActionDispatch::IntegrationTest
  test "creates a note and lists it" do
    post "/notes", params: { title: "First" }, as: :json
    assert_response :created
    assert_equal "First", response.parsed_body["title"]

    get "/notes"
    assert_response :success
    assert_equal [ "First" ], response.parsed_body.map { |note| note["title"] }
    assert_equal %w[created_at id title], response.parsed_body.first.keys.sort
  end

  test "rejects missing, blank and non-string titles" do
    [ {}, { title: " " }, { title: [ "x" ] }, { title: { a: 1 } } ].each do |params|
      assert_no_difference "Note.count" do
        post "/notes", params: params, as: :json
      end
      assert_response :unprocessable_content
      assert_includes response.parsed_body["errors"], "Title can't be blank"
    end
  end
end
