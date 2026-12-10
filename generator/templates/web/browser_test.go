//go:build browser

package main

import (
	"context"
	_ "embed"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/chromedp/chromedp"
)

//go:embed testdata/axe.min.js
var axe string

// browse opens the page in headless Chromium against a fake API. Each test gets
// a timeout derived after the first Run, as chromedp requires.
func browse(t *testing.T, notes store) context.Context {
	t.Helper()
	srv := httptest.NewServer(newHandler(notes))
	t.Cleanup(srv.Close)
	opts := append(chromedp.DefaultExecAllocatorOptions[:], chromedp.NoSandbox)
	alloc, cancelAlloc := chromedp.NewExecAllocator(context.Background(), opts...)
	ctx, cancel := chromedp.NewContext(alloc)
	t.Cleanup(func() { cancel(); cancelAlloc() })
	if err := chromedp.Do(ctx, chromedp.Navigate(srv.URL), chromedp.WaitVisible(`#title`)); err != nil {
		t.Fatal(err)
	}
	step, cancelStep := context.WithTimeout(ctx, 20*time.Second)
	t.Cleanup(cancelStep)
	return step
}

func value[T any](t *testing.T, ctx context.Context, script string) T {
	t.Helper()
	v, err := chromedp.Run(ctx, chromedp.Evaluate[T](script))
	if err != nil {
		t.Fatal(err)
	}
	return v
}

func TestAddANote(t *testing.T) {
	t.Parallel()
	ctx := browse(t, &fake{})
	if !value[bool](t, ctx, `document.querySelector("button").disabled`) {
		t.Fatal("the button is enabled with an empty title")
	}
	if err := chromedp.Do(ctx, chromedp.SendKeys(`#title`, "milk"), chromedp.Click(`button`), chromedp.WaitVisible(`#note-1`)); err != nil {
		t.Fatal(err)
	}
	if text := value[string](t, ctx, `document.querySelector("#note-1").textContent`); text != "milk" {
		t.Fatalf("got %q", text)
	}
	if v := value[string](t, ctx, `document.querySelector("#title").value`); v != "" {
		t.Fatalf("the field was not cleared: %q", v)
	}
}

func TestAFailureIsShownAndKeepsTheTitle(t *testing.T) {
	t.Parallel()
	notes := &fake{}
	ctx := browse(t, notes)
	notes.mu.Lock()
	notes.err = errDown
	notes.mu.Unlock()
	if err := chromedp.Do(ctx, chromedp.SendKeys(`#title`, "milk"), chromedp.Click(`button`),
		chromedp.WaitVisible(`#problems p`)); err != nil {
		t.Fatal(err)
	}
	if text := value[string](t, ctx, `document.querySelector("#problems").textContent`); text != "The note was not saved. Try again in a moment." {
		t.Fatalf("got %q", text)
	}
	if n := value[int](t, ctx, `document.querySelectorAll("#notes li").length`); n != 0 {
		t.Fatalf("%d items in the list", n)
	}
	if v := value[string](t, ctx, `document.querySelector("#title").value`); v != "milk" {
		t.Fatalf("the title was lost: %q", v)
	}
}

func TestThePageHasNoAxeViolations(t *testing.T) {
	t.Parallel()
	ctx := browse(t, &fake{notes: []Note{{ID: 1, Title: "first"}}})
	if _, err := chromedp.Run(ctx, chromedp.Evaluate[chromedp.Void](axe)); err != nil {
		t.Fatal(err)
	}
	violations, err := chromedp.Run(ctx, chromedp.Evaluate[[]string](
		`axe.run().then(r => r.violations.map(v => v.id + ": " + v.help))`, chromedp.EvalAwaitPromise))
	if err != nil {
		t.Fatal(err)
	}
	if len(violations) > 0 {
		t.Fatalf("axe: %v", violations)
	}
}
