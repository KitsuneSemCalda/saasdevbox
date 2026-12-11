package main

import (
	"embed"
	"log"
	"net/http"
	"unicode/utf8"
)

//go:embed static
var static embed.FS

const maxTitle = 200

func newHandler(notes store) http.Handler {
	mux := http.NewServeMux()
	mux.Handle("GET /static/", http.FileServerFS(static))
	mux.HandleFunc("GET /{$}", func(w http.ResponseWriter, r *http.Request) {
		list, err := notes.List(r.Context())
		if err != nil {
			log.Printf("list: %v", err)
			http.Error(w, "Notes are unavailable. Try again.", http.StatusBadGateway)
			return
		}
		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		if err := Page(list).Render(r.Context(), w); err != nil {
			log.Printf("render: %v", err)
		}
	})
	mux.HandleFunc("POST /notes", func(w http.ResponseWriter, r *http.Request) {
		title := r.PostFormValue("title")
		if title == "" || utf8.RuneCountInString(title) > maxTitle {
			http.Error(w, "A title of 1 to 200 characters is required.", http.StatusUnprocessableEntity)
			return
		}
		note, err := notes.Add(r.Context(), title)
		if err != nil {
			log.Printf("add: %v", err)
			http.Error(w, "The note was not saved. Try again.", http.StatusBadGateway)
			return
		}
		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		w.WriteHeader(http.StatusCreated)
		if err := Item(note).Render(r.Context(), w); err != nil {
			log.Printf("render: %v", err)
		}
	})
	return http.NewCrossOriginProtection().Handler(mux)
}
