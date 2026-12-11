// Closed-loop load generator, standard library only. Each worker sends one request at a
// time for the whole duration. Usage: loadgen -url http://127.0.0.1:8080 -c 64 -d 10s -writes 10
package main

import (
	"flag"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"sort"
	"strings"
	"sync"
	"time"
)

func main() {
	base := flag.String("url", "http://127.0.0.1:8080", "server")
	workers := flag.Int("c", 16, "concurrent workers")
	dur := flag.Duration("d", 10*time.Second, "duration")
	path := flag.String("path", "/", "path of the GET requests")
	writes := flag.Int("writes", 10, "percent of requests that POST a note")
	flag.Parse()

	client := &http.Client{Transport: &http.Transport{MaxIdleConnsPerHost: *workers, MaxConnsPerHost: *workers}}
	var mu sync.Mutex
	var lat []time.Duration
	errs, bytes := 0, int64(0)
	stop := time.Now().Add(*dur)
	var wg sync.WaitGroup
	for w := 0; w < *workers; w++ {
		wg.Add(1)
		go func(w int) {
			defer wg.Done()
			for i := 0; time.Now().Before(stop); i++ {
				start := time.Now()
				var resp *http.Response
				var err error
				if (i*7+w)%100 < *writes {
					resp, err = client.Post(*base+"/notes", "application/x-www-form-urlencoded",
						strings.NewReader(url.Values{"title": {fmt.Sprintf("load %d-%d", w, i)}}.Encode()))
				} else {
					resp, err = client.Get(*base + *path)
				}
				var n int64
				bad := err != nil
				if err == nil {
					n, _ = io.Copy(io.Discard, resp.Body)
					resp.Body.Close()
					bad = resp.StatusCode >= 400
				}
				d := time.Since(start)
				mu.Lock()
				lat = append(lat, d)
				bytes += n
				if bad {
					errs++
				}
				mu.Unlock()
			}
		}(w)
	}
	wg.Wait()
	sort.Slice(lat, func(i, j int) bool { return lat[i] < lat[j] })
	q := func(p float64) time.Duration { return lat[int(float64(len(lat)-1)*p)] }
	fmt.Printf("c=%d writes=%d%% requests=%d rps=%.0f errors=%d p50=%s p95=%s p99=%s max=%s mb=%.1f\n",
		*workers, *writes, len(lat), float64(len(lat))/dur.Seconds(), errs,
		q(.5).Round(10*time.Microsecond), q(.95).Round(10*time.Microsecond), q(.99).Round(10*time.Microsecond),
		lat[len(lat)-1].Round(10*time.Microsecond), float64(bytes)/1e6)
}
