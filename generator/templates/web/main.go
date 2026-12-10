// Command __NAME__ serves the web client: Go and Templ render HTML, htmx swaps
// fragments and Alpine keeps local form state. Notes come from the Rails API at
// API_URL (default http://127.0.0.1:3000); WEB_ADDR is where it listens.
package main

import (
	"log"
	"net/http"
	"os"
	"time"
)

func main() {
	notes := &api{base: env("API_URL", "http://127.0.0.1:3000"), client: &http.Client{Timeout: 5 * time.Second}}
	server := &http.Server{
		Addr:              env("WEB_ADDR", "127.0.0.1:8080"),
		Handler:           newHandler(notes),
		ReadHeaderTimeout: 5 * time.Second,
	}
	log.Printf("listening on http://%s, API at %s", server.Addr, notes.base)
	log.Fatal(server.ListenAndServe())
}

func env(key, fallback string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return fallback
}
