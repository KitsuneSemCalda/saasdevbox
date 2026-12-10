package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
)

// Note is one note as the API returns it.
type Note struct {
	ID    int    `json:"id"`
	Title string `json:"title"`
}

// store is what the handlers need from the API, so that tests can fake it.
type store interface {
	List(ctx context.Context) ([]Note, error)
	Add(ctx context.Context, title string) (Note, error)
}

// errStatus reports a status the API should not have answered.
var errStatus = errors.New("unexpected API status")

// invalidError carries the API's reasons for rejecting a note (HTTP 422).
type invalidError struct{ messages []string }

func (e *invalidError) Error() string { return fmt.Sprintf("invalid note: %v", e.messages) }

// api is the Rails API's notes endpoints (api/openapi/v1.yml).
type api struct {
	base   string
	client *http.Client
}

func (a *api) List(ctx context.Context) ([]Note, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, a.base+"/notes", nil) //nolint:gosec // G704: base is API_URL, set by the operator
	if err != nil {
		return nil, fmt.Errorf("list notes: %w", err)
	}
	resp, err := a.client.Do(req) //nolint:gosec // G704: base is API_URL, set by the operator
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

func (a *api) Add(ctx context.Context, title string) (Note, error) {
	// A struct of one string field always encodes.
	body, _ := json.Marshal(struct {
		Title string `json:"title"`
	}{title})
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, a.base+"/notes", bytes.NewReader(body)) //nolint:gosec // G704: base is API_URL, set by the operator
	if err != nil {
		return Note{}, fmt.Errorf("add note: %w", err)
	}
	req.Header.Set("Content-Type", "application/json")
	resp, err := a.client.Do(req) //nolint:gosec // G704: base is API_URL, set by the operator
	if err != nil {
		return Note{}, fmt.Errorf("add note: %w", err)
	}
	defer func() { _ = resp.Body.Close() }() // a read body has nothing left to report
	switch resp.StatusCode {
	case http.StatusCreated:
		var note Note
		if err := json.NewDecoder(resp.Body).Decode(&note); err != nil {
			return Note{}, fmt.Errorf("add note: %w", err)
		}
		return note, nil
	case http.StatusUnprocessableEntity:
		var reasons struct {
			Errors []string `json:"errors"`
		}
		if err := json.NewDecoder(resp.Body).Decode(&reasons); err != nil || len(reasons.Errors) == 0 {
			return Note{}, fmt.Errorf("add note: %w %d without reasons", errStatus, resp.StatusCode)
		}
		return Note{}, &invalidError{messages: reasons.Errors}
	default:
		return Note{}, fmt.Errorf("add note: %w %d", errStatus, resp.StatusCode)
	}
}
