# Synthetic example without authentication: keep it on the loopback address.
class NotesController < ApplicationController
  FIELDS = %i[id title created_at].freeze

  def index
    render json: Note.order(:id).as_json(only: FIELDS)
  end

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
