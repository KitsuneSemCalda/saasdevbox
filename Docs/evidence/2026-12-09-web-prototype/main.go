// Throwaway prototype of the planned web/ client: Go, Templ, HTMX, Alpine, Tailwind.
// It serves the notes screen. Notes come from the Rails API when NOTES_API is set
// (the generated API: GET and POST /notes) and from memory otherwise.
package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"net/url"
	"os"
	"sync"
	"time"
)

type Note struct {
	ID    int    `json:"id"`
	Title string `json:"title"`
}

type store interface {
	List() ([]Note, error)
	Add(title string) (Note, error)
}

type memory struct {
	mu    sync.Mutex
	notes []Note
}

func (m *memory) List() ([]Note, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	return append([]Note(nil), m.notes...), nil
}

func (m *memory) Add(title string) (Note, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	n := Note{ID: len(m.notes) + 1, Title: title}
	m.notes = append(m.notes, n)
	return n, nil
}

type remote struct {
	base   string
	client *http.Client
}

func (r *remote) List() ([]Note, error) {
	resp, err := r.client.Get(r.base + "/notes")
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return nil, errors.New("api status " + resp.Status)
	}
	var notes []Note
	return notes, json.NewDecoder(resp.Body).Decode(&notes)
}

func (r *remote) Add(title string) (Note, error) {
	body, _ := json.Marshal(map[string]string{"title": title})
	resp, err := r.client.Post(r.base+"/notes", "application/json", bytes.NewReader(body))
	if err != nil {
		return Note{}, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusCreated {
		return Note{}, errors.New("api status " + resp.Status)
	}
	var n Note
	return n, json.NewDecoder(resp.Body).Decode(&n)
}

func main() {
	var s store = &memory{}
	if api := os.Getenv("NOTES_API"); api != "" {
		if _, err := url.Parse(api); err != nil {
			log.Fatal(err)
		}
		s = &remote{base: api, client: &http.Client{Timeout: 5 * time.Second}}
	}
	mux := http.NewServeMux()
	mux.HandleFunc("GET /{$}", func(w http.ResponseWriter, r *http.Request) {
		notes, err := s.List()
		if err != nil {
			http.Error(w, "notes are unavailable", http.StatusBadGateway)
			return
		}
		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		_ = Page(notes).Render(r.Context(), w)
	})
	mux.HandleFunc("POST /notes", func(w http.ResponseWriter, r *http.Request) {
		title := r.PostFormValue("title")
		if title == "" || len(title) > 200 {
			http.Error(w, "invalid title", http.StatusUnprocessableEntity)
			return
		}
		n, err := s.Add(title)
		if err != nil {
			http.Error(w, "notes are unavailable", http.StatusBadGateway)
			return
		}
		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		w.WriteHeader(http.StatusCreated)
		_ = Item(n).Render(r.Context(), w)
	})
	addr := os.Getenv("ADDR")
	if addr == "" {
		addr = "127.0.0.1:8080"
	}
	log.Fatal((&http.Server{Addr: addr, Handler: mux, ReadHeaderTimeout: 5 * time.Second}).ListenAndServe())
}
