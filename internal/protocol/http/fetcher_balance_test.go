package http

import (
	"bytes"
	"context"
	"io"
	gohttp "net/http"
	"testing"
	"time"

	"github.com/GopeedLab/gopeed/pkg/base"
)

func TestStealSize(t *testing.T) {
	const mb = 1 << 20
	for _, tc := range []struct {
		name                string
		left, owner, helper int64
		latency             time.Duration
		want                int64
	}{
		{"equal rates", 4 * mb, mb, mb, 0, 2 * mb},
		{"faster helper", 5 * mb, mb, 4 * mb, 0, 4 * mb},
		{"slower helper", 5 * mb, 4 * mb, mb, 0, mb},
		{"startup cost", 5 * mb, mb, mb, time.Second, 2 * mb},
		{"response too late", 2 * mb, 4 * mb, 4 * mb, time.Second, 0},
		{"negligible gain", 2 * mb, 32 * mb, 32 * mb, 0, 0},
		{"tiny tail", mb - 1, mb, 4 * mb, 0, 0},
		{"cold start", 4 * mb, 0, 0, 0, 2 * mb},
	} {
		t.Run(tc.name, func(t *testing.T) {
			if got := stealSize(tc.left, tc.owner, tc.helper, tc.latency); got != tc.want {
				t.Fatalf("helper got %d bytes, want %d", got, tc.want)
			}
		})
	}
}

func TestHelpLongestRange(t *testing.T) {
	const mb = 1 << 20
	slow := &connection{State: connDownloading, Chunk: newChunk(0, 6*mb-1), speed: mb}
	slow.Chunk.Downloaded, slow.Chunk.pending = mb/2, mb/2
	fast := &connection{State: connDownloading, Chunk: newChunk(6*mb, 14*mb-1), speed: 8 * mb}
	helper := &connection{State: connDownloading, speed: 4 * mb, Downloaded: mb}
	f := &Fetcher{connections: []*connection{fast, slow, helper}}
	if !f.helpOtherConnection(helper) || slow.Chunk.remain() != mb || helper.Chunk.Begin != 2*mb ||
		*helper.Chunk.End != 6*mb-1 || helper.Downloaded != mb || helper.Chunk.Downloaded != 0 {
		t.Fatal("expected a contiguous 4 MiB handoff excluding the pending write")
	}
	end := *helper.Chunk.End
	if !f.helpOtherConnection(&connection{speed: 4 * mb}) || *helper.Chunk.End != end {
		t.Fatal("a second helper must not re-split the connecting worker")
	}
}

func TestHelpUsesRecentRequestLatency(t *testing.T) {
	const mb = 1 << 20
	owner := &connection{State: connDownloading, Chunk: newChunk(0, 2*mb-1), speed: mb}
	helper := &connection{speed: 4 * mb, requestLatency: 2 * time.Second}
	f := &Fetcher{connections: []*connection{owner, helper}}
	f.maxConnTime.Store(int64(2 * time.Second))
	if f.helpOtherConnection(helper) {
		t.Fatal("a slow helper would arrive too late")
	}
	helper.requestLatency = 125 * time.Millisecond
	if !f.helpOtherConnection(helper) || helper.Chunk.remain() != 3*mb/2 {
		t.Fatal("an earlier slow request must not prevent a 1.5 MiB handoff after recovery")
	}
	if time.Duration(f.maxConnTime.Load()) != 2*time.Second {
		t.Fatal("handoff changed the fast-fail timeout estimate")
	}
}

// A helper can take the tail while the original request is in flight. Once the
// writer reaches the new boundary it must not wait for a byte from that tail.
func TestSplitAtReadBoundary(t *testing.T) {
	const size = 2 << 20
	f := buildFetcher()
	f.meta.Req = &base.Request{URL: "http://split.test/file"}
	f.meta.Res = &base.Resource{Size: size, Range: true}
	file := newGatedTargetFile(size)
	close(file.release)
	f.file = file
	owner := &connection{ID: 0, Role: rolePrimary, Chunk: newChunk(0, size-1), ctx: context.Background()}
	payload := testPayload(size)
	client := &gohttp.Client{Transport: roundTripFunc(func(req *gohttp.Request) (*gohttp.Response, error) {
		resp, err := (staticResponseTransport{payload: payload}).RoundTrip(req)
		f.connMu.Lock()
		owner.Chunk.setEnd(size/2 - 1)
		f.connMu.Unlock()
		resp.Body = io.NopCloser(bytes.NewReader(payload[:size/2]))
		return resp, err
	})}
	if err := f.downloadChunkOnce(owner, client, make([]byte, connReadBufferSize), f.newRetryPolicy(nil)); err != nil {
		t.Fatal(err)
	}
	if owner.Downloaded != size/2 || !bytes.Equal(file.data[:size/2], payload[:size/2]) {
		t.Fatal("wrong committed prefix")
	}
}
