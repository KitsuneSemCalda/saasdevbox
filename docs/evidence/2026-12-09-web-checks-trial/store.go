package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"sync"
)

// Note is one note as the API returns it.
type Note struct {
	ID    int    `json:"id"`
	Title string `json:"title"`
}

type store interface {
	List(ctx context.Context) ([]Note, error)
	Add(ctx context.Context, title string) (Note, error)
}

type memory struct {
	mu    sync.Mutex
	notes []Note
}

func (m *memory) List(context.Context) ([]Note, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	return append([]Note(nil), m.notes...), nil
}

func (m *memory) Add(_ context.Context, title string) (Note, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	note := Note{ID: len(m.notes) + 1, Title: title}
	m.notes = append(m.notes, note)
	return note, nil
}

// errStatus reports an unexpected status from the API.
var errStatus = errors.New("unexpected API status")

type remote struct {
	base   string
	client *http.Client
}

func (r *remote) List(ctx context.Context) ([]Note, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, r.base+"/notes", nil) //nolint:gosec // G704: base is NOTES_API, set by the operator
	if err != nil {
		return nil, fmt.Errorf("list notes: %w", err)
	}
	resp, err := r.client.Do(req) //nolint:gosec // G704: base is NOTES_API, set by the operator, not by a request
	if err != nil {
		return nil, fmt.Errorf("list notes: %w", err)
	}
	defer func() { _ = resp.Body.Close() }() // a read body has nothing left to report
	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("list notes: %w %d", errStatus, resp.StatusCode)
	}
	var notes []Note
	if err := json.NewDecoder(resp.Body).Decode(&notes); err != nil {
		return nil, fmt.Errorf("list notes: %w", err)
	}
	return notes, nil
}

func (r *remote) Add(ctx context.Context, title string) (Note, error) {
	// A struct of one string field always encodes.
	body, _ := json.Marshal(struct {
		Title string `json:"title"`
	}{title})
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, r.base+"/notes", bytes.NewReader(body)) //nolint:gosec // G704: base is NOTES_API, set by the operator
	if err != nil {
		return Note{}, fmt.Errorf("add note: %w", err)
	}
	req.Header.Set("Content-Type", "application/json")
	resp, err := r.client.Do(req) //nolint:gosec // G704: base is NOTES_API, set by the operator, not by a request
	if err != nil {
		return Note{}, fmt.Errorf("add note: %w", err)
	}
	defer func() { _ = resp.Body.Close() }() // a read body has nothing left to report
	if resp.StatusCode != http.StatusCreated {
		return Note{}, fmt.Errorf("add note: %w %d", errStatus, resp.StatusCode)
	}
	var note Note
	if err := json.NewDecoder(resp.Body).Decode(&note); err != nil {
		return Note{}, fmt.Errorf("add note: %w", err)
	}
	return note, nil
}
