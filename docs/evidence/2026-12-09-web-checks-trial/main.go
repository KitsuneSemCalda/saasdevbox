// Command notesweb serves the notes screen: Go and Templ render HTML, HTMX swaps
// fragments, Alpine keeps local form state. Notes come from the Rails API when
// NOTES_API is set, and from memory otherwise.
package main

import (
	"log"
	"net/http"
	"os"
	"time"
)

func main() {
	var notes store = &memory{}
	if api := os.Getenv("NOTES_API"); api != "" {
		notes = &remote{base: api, client: &http.Client{Timeout: 5 * time.Second}}
	}
	addr := os.Getenv("ADDR")
	if addr == "" {
		addr = "127.0.0.1:8080"
	}
	server := &http.Server{Addr: addr, Handler: newHandler(notes), ReadHeaderTimeout: 5 * time.Second}
	log.Fatal(server.ListenAndServe())
}
