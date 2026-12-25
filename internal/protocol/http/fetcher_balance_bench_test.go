package http

import (
	"bytes"
	"math/rand/v2"
	gohttp "net/http"
	"net/http/httptest"
	"os"
	"sync/atomic"
	"testing"
	"time"

	"golang.org/x/time/rate"

	"github.com/GopeedLab/gopeed/pkg/base"
	"github.com/GopeedLab/gopeed/pkg/protocol/http"
)

// Pace the response, not the client. One stream can slow down after its first 256 KiB.
type pacedResponse struct {
	gohttp.ResponseWriter
	request *gohttp.Request
	start   time.Time
	sent    int
	slowFor int
	total   *atomic.Int64
	shared  *rate.Limiter
}

func (w *pacedResponse) Write(p []byte) (int, error) {
	w.sent += len(p)
	units := w.sent
	if w.slowFor > 0 {
		units += 3 * min(w.slowFor, max(0, w.sent-256*1024))
	}
	wait := time.Duration(units)*time.Second/(5<<20) - time.Since(w.start)
	if wait > 0 {
		select {
		case <-time.After(wait):
		case <-w.request.Context().Done():
			return 0, w.request.Context().Err()
		}
	}
	if w.shared != nil {
		if err := w.shared.WaitN(w.request.Context(), len(p)); err != nil {
			return 0, err
		}
	}
	n, err := w.ResponseWriter.Write(p)
	w.total.Add(int64(n))
	return n, err
}

func BenchmarkRangeBalance(b *testing.B) {
	data := make([]byte, 16<<20)
	rng := rand.New(rand.NewPCG(1, 2))
	for i := range data {
		data[i] = byte(rng.Uint32())
	}
	for _, scenario := range []struct {
		name       string
		firstDelay time.Duration
		shared     bool
		slowRange  int32
		slowFor    int
	}{
		{name: "uniform"},
		{name: "first-delay", firstDelay: 2 * time.Second},
		{name: "shared-bandwidth", shared: true},
		{name: "slow-first", slowRange: 1, slowFor: len(data)},
		{name: "slow-second", slowRange: 2, slowFor: len(data)},
		{name: "slow-third", slowRange: 3, slowFor: len(data)},
		{name: "slow-fourth", slowRange: 4, slowFor: len(data)},
		{name: "transient", slowRange: 2, slowFor: 1 << 20},
		{name: "first-delay-slow-second", firstDelay: 2 * time.Second, slowRange: 2, slowFor: len(data)},
	} {
		b.Run(scenario.name, func(b *testing.B) {
			b.StopTimer()
			b.SetBytes(int64(len(data)))
			var totalRequests int64
			var sent atomic.Int64
			for i := 0; i < b.N; i++ {
				var requests atomic.Int64
				var ranges atomic.Int32
				var shared *rate.Limiter
				if scenario.shared {
					// One budget for the entire transfer, including Resolve and helpers.
					shared = rate.NewLimiter(8<<20, 32<<10)
				}
				server := httptest.NewServer(gohttp.HandlerFunc(func(w gohttp.ResponseWriter, r *gohttp.Request) {
					if requests.Add(1) == 1 {
						time.Sleep(scenario.firstDelay)
					}
					out := &pacedResponse{ResponseWriter: w, request: r, start: time.Now(), total: &sent, shared: shared}
					if r.Header.Get("Range") != "" && ranges.Add(1) == scenario.slowRange {
						out.slowFor = scenario.slowFor
					}
					gohttp.ServeContent(out, r, "balance.bin", time.Time{}, bytes.NewReader(data))
				}))
				f := buildFetcher()
				f.Meta().Opts = &base.Options{Path: b.TempDir(), Name: "balance.bin", Extra: &http.OptsExtra{Connections: 4}}
				b.StartTimer()
				if err := f.Resolve(&base.Request{URL: server.URL + "/balance.bin"}); err != nil {
					b.Fatal(err)
				}
				if err := f.Start(); err != nil {
					b.Fatal(err)
				}
				if err := f.Wait(); err != nil {
					b.Fatal(err)
				}
				b.StopTimer()
				server.Close() // Drain cancelled responses before reading the counters.
				totalRequests += requests.Load()
				got, err := os.ReadFile(f.meta.SingleFilepath())
				if err != nil || !bytes.Equal(got, data) || f.Progress().TotalDownloaded() != int64(len(data)) {
					b.Fatalf("incorrect file or progress: %v", err)
				}
			}
			b.ReportMetric(float64(totalRequests)/float64(b.N), "requests/op")
			b.ReportMetric(float64(sent.Load())/float64(b.N), "sent-B/op")
		})
	}
}
