package main

import (
	"io"
	"log"
	"net/http"
	"net/http/httptest"
	"net/url"
	"os"
	"strings"
	"testing"
)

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

func get(t *testing.T, path string) *http.Request {
	t.Helper()
	return httptest.NewRequestWithContext(t.Context(), http.MethodGet, path, nil)
}

func post(t *testing.T, title string) *http.Request {
	t.Helper()
	form := strings.NewReader(url.Values{"title": {title}}.Encode())
	r := httptest.NewRequestWithContext(t.Context(), http.MethodPost, "/notes", form)
	r.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	return r
}

func TestPageListsNotesEscaped(t *testing.T) {
	t.Parallel()
	code, body := do(t, newHandler(&fake{notes: []Note{{ID: 1, Title: "<b>first</b>"}}}), get(t, "/"))
	if code != http.StatusOK || !strings.Contains(body, `id="note-1"`) {
		t.Fatalf("got %d %q", code, body)
	}
	if strings.Contains(body, "<b>first</b>") {
		t.Fatal("the title was not escaped")
	}
}

func TestAddReturnsTheItemAndClearsProblems(t *testing.T) {
	t.Parallel()
	notes := &fake{}
	code, body := do(t, newHandler(notes), post(t, "milk"))
	if code != http.StatusCreated || !strings.HasPrefix(body, `<li id="note-1"`) || strings.Contains(body, "<html") {
		t.Fatalf("got %d %q", code, body)
	}
	if !strings.Contains(body, `id="problems" hx-swap-oob="true"`) {
		t.Fatalf("problems are not cleared: %q", body)
	}
	if list, _ := notes.List(t.Context()); len(list) != 1 {
		t.Fatalf("stored %v", list)
	}
}

func TestAddShowsTheAPIsReasons(t *testing.T) {
	t.Parallel()
	code, body := do(t, newHandler(&fake{}), post(t, ""))
	if code != http.StatusUnprocessableEntity || !strings.Contains(body, "<p>Title can&#39;t be blank</p>") {
		t.Fatalf("got %d %q", code, body)
	}
}

func TestCrossOriginPostIsRejected(t *testing.T) {
	t.Parallel()
	r := post(t, "x")
	r.Header.Set("Sec-Fetch-Site", "cross-site")
	if code, _ := do(t, newHandler(&fake{}), r); code != http.StatusForbidden {
		t.Fatalf("got %d", code)
	}
}

func TestAPIFailures(t *testing.T) {
	t.Parallel()
	h := newHandler(&fake{err: errDown})
	if code, _ := do(t, h, get(t, "/")); code != http.StatusBadGateway {
		t.Errorf("list: got %d", code)
	}
	code, body := do(t, h, post(t, "x"))
	if code != http.StatusBadGateway || !strings.Contains(body, "not saved") {
		t.Errorf("add: got %d %q", code, body)
	}
}

func TestStaticFiles(t *testing.T) {
	t.Parallel()
	for _, path := range []string{"/static/htmx.min.js", "/static/alpine.min.js", "/static/app.css"} {
		if code, _ := do(t, newHandler(&fake{}), get(t, path)); code != http.StatusOK {
			t.Errorf("%s: got %d", path, code)
		}
	}
}

// brokenWriter fails every write, as a client that went away does.
type brokenWriter struct{ httptest.ResponseRecorder }

func (*brokenWriter) Write([]byte) (int, error) { return 0, errDown }

// Not parallel: it replaces the log's output.
func TestRenderFailuresAreLogged(t *testing.T) {
	var logs strings.Builder
	log.SetOutput(&logs)
	t.Cleanup(func() { log.SetOutput(os.Stderr) })
	h := newHandler(&fake{})
	for _, r := range []*http.Request{get(t, "/"), post(t, "x")} {
		h.ServeHTTP(&brokenWriter{ResponseRecorder: *httptest.NewRecorder()}, r)
	}
	if n := strings.Count(logs.String(), "render:"); n != 2 {
		t.Fatalf("logged %d render failures: %q", n, logs.String())
	}
}
