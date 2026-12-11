package main

import (
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"
)

func api(t *testing.T, status int, body string) *remote {
	t.Helper()
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(status)
		_, _ = w.Write([]byte(body))
	}))
	t.Cleanup(srv.Close)
	return &remote{base: srv.URL, client: srv.Client()}
}

func TestRemoteList(t *testing.T) {
	notes, err := api(t, http.StatusOK, `[{"id":1,"title":"a"}]`).List(context.Background())
	if err != nil || len(notes) != 1 || notes[0].Title != "a" {
		t.Fatalf("got %v %v", notes, err)
	}
	if _, err := api(t, http.StatusInternalServerError, "").List(context.Background()); !errors.Is(err, errStatus) {
		t.Errorf("status: %v", err)
	}
	if _, err := api(t, http.StatusOK, "{").List(context.Background()); err == nil {
		t.Error("bad JSON accepted")
	}
	if _, err := (&remote{base: "http://127.0.0.1:1", client: http.DefaultClient}).List(context.Background()); err == nil {
		t.Error("unreachable API accepted")
	}
}

func TestRemoteAdd(t *testing.T) {
	note, err := api(t, http.StatusCreated, `{"id":2,"title":"b"}`).Add(context.Background(), "b")
	if err != nil || note.ID != 2 {
		t.Fatalf("got %v %v", note, err)
	}
	if _, err := api(t, http.StatusUnprocessableEntity, "").Add(context.Background(), ""); !errors.Is(err, errStatus) {
		t.Errorf("status: %v", err)
	}
	if _, err := api(t, http.StatusCreated, "{").Add(context.Background(), "b"); err == nil {
		t.Error("bad JSON accepted")
	}
	if _, err := (&remote{base: "http://127.0.0.1:1", client: http.DefaultClient}).Add(context.Background(), "b"); err == nil {
		t.Error("unreachable API accepted")
	}
}

func TestRemoteRejectsBadBase(t *testing.T) {
	bad := &remote{base: "http://[::1", client: http.DefaultClient}
	if _, err := bad.List(context.Background()); err == nil {
		t.Error("list: bad base accepted")
	}
	if _, err := bad.Add(context.Background(), "b"); err == nil {
		t.Error("add: bad base accepted")
	}
}
