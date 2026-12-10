package main

import (
	"context"
	"embed"
	"errors"
	"io"
	"log"
	"net/http"
)

//go:embed static
var static embed.FS

// newHandler serves the page, the fragments htmx asks for and the static files.
// Cross-origin browser requests that change state are rejected (CSRF).
func newHandler(notes store) http.Handler {
	mux := http.NewServeMux()
	mux.Handle("GET /static/", http.FileServerFS(static))
	mux.HandleFunc("GET /{$}", func(w http.ResponseWriter, r *http.Request) {
		list, err := notes.List(r.Context())
		if err != nil {
			log.Printf("list: %v", err)
			http.Error(w, "Notes are unavailable. Try again in a moment.", http.StatusBadGateway)
			return
		}
		render(w, r, http.StatusOK, Page(list))
	})
	mux.HandleFunc("POST /notes", func(w http.ResponseWriter, r *http.Request) {
		note, err := notes.Add(r.Context(), r.PostFormValue("title"))
		var invalid *invalidError
		switch {
		case errors.As(err, &invalid):
			render(w, r, http.StatusUnprocessableEntity, Problems(invalid.messages))
		case err != nil:
			log.Printf("add: %v", err)
			render(w, r, http.StatusBadGateway, Problems([]string{"The note was not saved. Try again in a moment."}))
		default:
			render(w, r, http.StatusCreated, Added(note))
		}
	})
	return http.NewCrossOriginProtection().Handler(mux)
}

type component interface {
	Render(ctx context.Context, w io.Writer) error
}

func render(w http.ResponseWriter, r *http.Request, status int, c component) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.WriteHeader(status)
	if err := c.Render(r.Context(), w); err != nil {
		log.Printf("render: %v", err)
	}
}
