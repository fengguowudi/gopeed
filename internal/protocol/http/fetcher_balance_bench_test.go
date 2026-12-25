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
	for _, scenario := range []string{"uniform", "slow-second", "transient"} {
		b.Run(scenario, func(b *testing.B) {
			var requests, sent atomic.Int64
			var ranges atomic.Int32
			server := httptest.NewServer(gohttp.HandlerFunc(func(w gohttp.ResponseWriter, r *gohttp.Request) {
				requests.Add(1)
				out := &pacedResponse{ResponseWriter: w, request: r, start: time.Now(), total: &sent}
				if r.Header.Get("Range") != "" && ranges.Add(1) == 2 {
					switch scenario {
					case "slow-second":
						out.slowFor = len(data)
					case "transient":
						out.slowFor = 1 << 20
					}
				}
				gohttp.ServeContent(out, r, "balance.bin", time.Time{}, bytes.NewReader(data))
			}))
			defer server.Close()
			b.SetBytes(int64(len(data)))
			b.ResetTimer()
			for i := 0; i < b.N; i++ {
				ranges.Store(0)
				f := buildFetcher()
				f.Meta().Opts = &base.Options{Path: b.TempDir(), Name: "balance.bin", Extra: &http.OptsExtra{Connections: 4}}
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
				got, err := os.ReadFile(f.meta.SingleFilepath())
				if err != nil || !bytes.Equal(got, data) || f.Progress().TotalDownloaded() != int64(len(data)) {
					b.Fatalf("incorrect file or progress: %v", err)
				}
				b.StartTimer()
			}
			b.StopTimer()
			b.ReportMetric(float64(requests.Load())/float64(b.N), "requests/op")
			b.ReportMetric(float64(sent.Load())/float64(b.N), "sent-B/op")
		})
	}
}
