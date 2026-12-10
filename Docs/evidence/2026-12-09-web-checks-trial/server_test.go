package main

import (
	"context"
	"errors"
	"io"
	"log"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"strings"
	"testing"
)

type failing struct{}

var errDown = errors.New("down")

func (failing) List(context.Context) ([]Note, error)      { return nil, errDown }
func (failing) Add(context.Context, string) (Note, error) { return Note{}, errDown }

func do(t *testing.T, h http.Handler, r *http.Request) (int, string) {
	t.Helper()
	w := httptest.NewRecorder()
	h.ServeHTTP(w, r)
	body, err := io.ReadAll(w.Result().Body)
	if err != nil {
		t.Fatal(err)
	}
	return w.Code, string(body)
}

func post(t *testing.T, title string) *http.Request {
	t.Helper()
	r := httptest.NewRequestWithContext(t.Context(), http.MethodPost, "/notes", strings.NewReader(url.Values{"title": {title}}.Encode()))
	r.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	return r
}

func TestPageListsNotes(t *testing.T) {
	h := newHandler(&memory{notes: []Note{{ID: 1, Title: "<b>first</b>"}}})
	code, body := do(t, h, httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/", nil))
	if code != http.StatusOK || !strings.Contains(body, `id="note-1"`) {
		t.Fatalf("got %d %q", code, body)
	}
	if strings.Contains(body, "<b>first</b>") {
		t.Fatal("title was not escaped")
	}
}

func TestAddReturnsFragment(t *testing.T) {
	m := &memory{}
	code, body := do(t, newHandler(m), post(t, "milk"))
	if code != http.StatusCreated || !strings.HasPrefix(body, `<li id="note-1"`) || strings.Contains(body, "<html") {
		t.Fatalf("got %d %q", code, body)
	}
	if list, _ := m.List(context.Background()); len(list) != 1 {
		t.Fatalf("stored %v", list)
	}
}

func TestAddRejectsInvalidTitles(t *testing.T) {
	for _, title := range []string{"", strings.Repeat("é", maxTitle+1)} {
		if code, _ := do(t, newHandler(&memory{}), post(t, title)); code != http.StatusUnprocessableEntity {
			t.Errorf("title of %d runes: got %d", len([]rune(title)), code)
		}
	}
	if code, _ := do(t, newHandler(&memory{}), post(t, strings.Repeat("é", maxTitle))); code != http.StatusCreated {
		t.Errorf("200 runes: got %d", code)
	}
}

func TestCrossOriginPostIsRejected(t *testing.T) {
	r := post(t, "x")
	r.Header.Set("Sec-Fetch-Site", "cross-site")
	if code, _ := do(t, newHandler(&memory{}), r); code != http.StatusForbidden {
		t.Fatalf("got %d", code)
	}
}

func TestStoreFailures(t *testing.T) {
	h := newHandler(failing{})
	if code, _ := do(t, h, httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/", nil)); code != http.StatusBadGateway {
		t.Errorf("list: got %d", code)
	}
	if code, _ := do(t, h, post(t, "x")); code != http.StatusBadGateway {
		t.Errorf("add: got %d", code)
	}
}

func TestStaticAssets(t *testing.T) {
	for _, path := range []string{"/static/htmx.min.js", "/static/alpine.min.js", "/static/app.css"} {
		if code, _ := do(t, newHandler(&memory{}), httptest.NewRequestWithContext(t.Context(), http.MethodGet, path, nil)); code != http.StatusOK {
			t.Errorf("%s: got %d", path, code)
		}
	}
}

// brokenWriter fails every write, as a client that went away does.
type brokenWriter struct{ httptest.ResponseRecorder }

func (*brokenWriter) Write([]byte) (int, error) { return 0, errDown }

func TestRenderFailuresAreLogged(t *testing.T) {
	var logs strings.Builder
	log.SetOutput(&logs)
	t.Cleanup(func() { log.SetOutput(os.Stderr) })
	h := newHandler(&memory{})
	for _, r := range []*http.Request{httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/", nil), post(t, "x")} {
		w := &brokenWriter{ResponseRecorder: *httptest.NewRecorder()}
		h.ServeHTTP(w, r)
	}
	if n := strings.Count(logs.String(), "render:"); n != 2 {
		t.Fatalf("logged %d render failures: %q", n, logs.String())
	}
}
