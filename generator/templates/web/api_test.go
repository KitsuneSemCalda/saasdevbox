package main

import (
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"sync"
	"testing"
)

// request is what the fake server received.
type request struct{ method, path, contentType, body string }

// serve answers every request with status and body. last reports the latest request.
func serve(t *testing.T, status int, body string) (client *api, last func() request) {
	t.Helper()
	var mu sync.Mutex
	var seen request
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		sent, _ := io.ReadAll(r.Body)
		mu.Lock()
		seen = request{r.Method, r.URL.Path, r.Header.Get("Content-Type"), string(sent)}
		mu.Unlock()
		w.WriteHeader(status)
		_, _ = w.Write([]byte(body))
	}))
	t.Cleanup(srv.Close)
	return &api{base: srv.URL, client: srv.Client()}, func() request {
		mu.Lock()
		defer mu.Unlock()
		return seen
	}
}

func TestListReadsNotes(t *testing.T) {
	t.Parallel()
	client, seen := serve(t, http.StatusOK, `[{"id":1,"title":"a","created_at":"2026-12-09T00:00:00Z"}]`)
	notes, err := client.List(t.Context())
	if err != nil || len(notes) != 1 || notes[0] != (Note{ID: 1, Title: "a"}) {
		t.Fatalf("got %v %v", notes, err)
	}
	if got := seen(); got.method != http.MethodGet || got.path != "/notes" {
		t.Errorf("asked %+v", got)
	}
}

func TestListFailures(t *testing.T) {
	t.Parallel()
	bad, _ := serve(t, http.StatusInternalServerError, "")
	if _, err := bad.List(t.Context()); !errors.Is(err, errStatus) {
		t.Errorf("status: %v", err)
	}
	broken, _ := serve(t, http.StatusOK, "{")
	if _, err := broken.List(t.Context()); err == nil {
		t.Error("broken JSON accepted")
	}
	for _, base := range []string{"http://127.0.0.1:1", "http://[::1"} {
		if _, err := (&api{base: base, client: http.DefaultClient}).List(t.Context()); err == nil {
			t.Errorf("%s accepted", base)
		}
	}
}

func TestAddSendsJSON(t *testing.T) {
	t.Parallel()
	client, seen := serve(t, http.StatusCreated, `{"id":2,"title":"b"}`)
	note, err := client.Add(t.Context(), "b")
	if err != nil || note != (Note{ID: 2, Title: "b"}) {
		t.Fatalf("got %v %v", note, err)
	}
	want := request{http.MethodPost, "/notes", "application/json", `{"title":"b"}`}
	if got := seen(); got != want {
		t.Errorf("sent %+v", got)
	}
}

func TestAddReturnsTheAPIsReasons(t *testing.T) {
	t.Parallel()
	client, _ := serve(t, http.StatusUnprocessableEntity, `{"errors":["Title can't be blank"]}`)
	_, err := client.Add(t.Context(), "")
	var invalid *invalidError
	if !errors.As(err, &invalid) || len(invalid.messages) != 1 || invalid.messages[0] != "Title can't be blank" {
		t.Fatalf("got %v", err)
	}
	if err.Error() != "invalid note: [Title can't be blank]" {
		t.Errorf("message %q", err.Error())
	}
}

func TestAddFailures(t *testing.T) {
	t.Parallel()
	for _, c := range []struct {
		status int
		body   string
	}{{http.StatusUnprocessableEntity, "{}"}, {http.StatusUnprocessableEntity, "{"}, {http.StatusInternalServerError, ""}} {
		client, _ := serve(t, c.status, c.body)
		if _, err := client.Add(t.Context(), "b"); !errors.Is(err, errStatus) {
			t.Errorf("%d %q: %v", c.status, c.body, err)
		}
	}
	broken, _ := serve(t, http.StatusCreated, "{")
	if _, err := broken.Add(t.Context(), "b"); err == nil {
		t.Error("broken JSON accepted")
	}
	for _, base := range []string{"http://127.0.0.1:1", "http://[::1"} {
		if _, err := (&api{base: base, client: http.DefaultClient}).Add(t.Context(), "b"); err == nil {
			t.Errorf("%s accepted", base)
		}
	}
}

// Not parallel: t.Setenv.
func TestEnv(t *testing.T) {
	t.Setenv("WEB_TEST_KEY", "")
	if env("WEB_TEST_KEY", "fallback") != "fallback" {
		t.Error("empty value not replaced")
	}
	t.Setenv("WEB_TEST_KEY", "set")
	if env("WEB_TEST_KEY", "fallback") != "set" {
		t.Error("value ignored")
	}
}
