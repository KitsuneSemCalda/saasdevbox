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

// browse starts the server and a headless browser. Each step gets its own
// timeout, derived after the first Run, as chromedp's documentation requires.
func browse(t *testing.T) context.Context {
	t.Helper()
	srv := httptest.NewServer(newHandler(&memory{}))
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

func TestAddNoteInBrowser(t *testing.T) {
	ctx := browse(t)
	disabled, err := chromedp.Run(ctx, chromedp.Evaluate[bool](`document.querySelector("button").disabled`))
	if err != nil || !disabled {
		t.Fatalf("empty form: button disabled %v, err %v", disabled, err)
	}
	if err := chromedp.Do(ctx, chromedp.SendKeys(`#title`, "milk"), chromedp.Click(`button`), chromedp.WaitVisible(`#note-1`)); err != nil {
		t.Fatal(err)
	}
	text, err := chromedp.Run(ctx, chromedp.Text(`#note-1`))
	if err != nil || text != "milk" {
		t.Fatalf("got %q, %v", text, err)
	}
	value, err := chromedp.Run(ctx, chromedp.Evaluate[string](`document.querySelector("#title").value`))
	if err != nil || value != "" {
		t.Fatalf("field not cleared: %q, %v", value, err)
	}
}

func TestPageHasNoAxeViolations(t *testing.T) {
	ctx := browse(t)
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
