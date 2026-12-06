# Lists and creates notes. Synthetic example without authentication: keep it on
# the loopback address.
class NotesController < ApplicationController
  # The fields a note shows to clients.
  FIELDS = %i[id title created_at].freeze

  # Renders every note, oldest first.
  def index
    render json: Note.order(:id).as_json(only: FIELDS)
  end

  # Creates a note from the `title` parameter, or renders why it is invalid.
  def create
    title = params[:title]
    note = Note.new(title: title.is_a?(String) ? title : nil)

    if note.save
      render json: note.as_json(only: FIELDS), status: :created
    else
      render json: { errors: note.errors.full_messages }, status: :unprocessable_content
    end
  end
end
