require "swagger_helper"

# These examples are the source of openapi/v1.yml (`bin/rake rswag:specs:swaggerize`).
# Committee checks every response of every example against that file.
RSpec.describe "Notes" do
  note_schema = {
    type: :object,
    required: %w[id title created_at],
    additionalProperties: false,
    properties: {
      id: { type: :integer },
      title: { type: :string },
      created_at: { type: :string, format: "date-time" }
    }
  }
  errors_schema = {
    type: :object,
    required: %w[errors],
    additionalProperties: false,
    properties: { errors: { type: :array, items: { type: :string } } }
  }

  path "/notes" do
    get "Lists the notes, oldest first" do
      produces "application/json"

      response "200", "the notes" do
        schema type: :array, items: note_schema
        let!(:older) { create(:note, title: "Older") }
        let!(:newer) { create(:note, title: "Newer") }

        run_test! do |response|
          expect(response.parsed_body.pluck("id")).to eq([ older.id, newer.id ])
        end
      end
    end

    post "Creates a note" do
      consumes "application/json"
      produces "application/json"
      parameter name: :note, in: :body, schema: { type: :object, properties: { title: {} } }

      response "201", "the new note" do
        schema note_schema
        let(:note) { { title: "First" } }

        run_test! do |response|
          expect(response.parsed_body["title"]).to eq("First")
          expect(Note.pluck(:title)).to eq([ "First" ])
        end
      end

      response "422", "a missing, blank, too long or non-string title" do
        schema errors_schema

        {
          "no title" => {},
          "a blank title" => { title: " " },
          "an array" => { title: [ "x" ] },
          "an object" => { title: { a: 1 } },
          "201 characters" => { title: "a" * 201 }
        }.each do |description, body|
          context "with #{description}" do
            let(:note) { body }

            run_test! do |response|
              expect(response.parsed_body["errors"]).not_to be_empty
              expect(Note.count).to eq(0)
            end
          end
        end
      end
    end
  end
end
