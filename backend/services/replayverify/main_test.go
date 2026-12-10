package main

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestListenAddr(t *testing.T) {
	tests := []struct {
		name string
		port string
		want string
	}{
		{name: "default", port: "", want: ":8085"},
		{name: "custom", port: "9090", want: ":9090"},
		{name: "high port", port: "18085", want: ":18085"},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			t.Setenv("PORT", tt.port)
			if got := listenAddr(); got != tt.want {
				t.Fatalf("listenAddr() = %q, want %q", got, tt.want)
			}
		})
	}
}

func TestHealthz(t *testing.T) {
	tests := []struct {
		name   string
		method string
		want   int
	}{
		{name: "get ok", method: http.MethodGet, want: http.StatusOK},
		{name: "head ok", method: http.MethodHead, want: http.StatusOK},
		{name: "post rejected", method: http.MethodPost, want: http.StatusMethodNotAllowed},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			req := httptest.NewRequest(tt.method, "/healthz", nil)
			rr := httptest.NewRecorder()
			healthz(rr, req)
			if rr.Code != tt.want {
				t.Fatalf("status = %d, want %d", rr.Code, tt.want)
			}
			if tt.want != http.StatusOK {
				return
			}
			if tt.method == http.MethodHead {
				return
			}
			if ct := rr.Header().Get("Content-Type"); ct != "application/json" {
				t.Fatalf("Content-Type = %q, want application/json", ct)
			}
			var body map[string]any
			if err := json.Unmarshal(rr.Body.Bytes(), &body); err != nil {
				t.Fatal(err)
			}
			if body["ok"] != true {
				t.Fatalf("ok = %v, want true", body["ok"])
			}
			if body["service"] != "replayverify" {
				t.Fatalf("service = %v, want replayverify", body["service"])
			}
		})
	}
}

func stubEvents(n int, lastMs int32) []ReplayEvent {
	ev := make([]ReplayEvent, n)
	for i := range ev {
		t := int32(i) * 50
		if i == n-1 {
			t = lastMs
		}
		ev[i] = ReplayEvent{TMs: t, Kind: "lane", Lane: 0.1 * float64(i%5)}
	}
	return ev
}

func TestParseAndCheckBounds(t *testing.T) {
	b := DefaultBounds()
	tests := []struct {
		name        string
		raw         string
		wantStatus  string
		wantOK      bool
		reasonSub   string
		wantErrParse bool
	}{
		{
			name: "accepted in bounds",
			raw: mustJSON(ReplayStub{
				TicketID: "t1",
				StageID:  "glass_flats_01",
				Summary:  ResultSummary{DurationMs: 90_000, Score: 100, SquadEnd: 8, Stars: 1},
				Events:   stubEvents(20, 90_000),
			}),
			wantStatus: StatusAccepted,
			wantOK:     true,
		},
		{
			name:         "empty body",
			raw:          "",
			wantStatus:   StatusError,
			wantOK:       false,
			reasonSub:    "empty body",
			wantErrParse: true,
		},
		{
			name:       "invalid json",
			raw:        "{",
			wantStatus: StatusError,
			wantOK:     false,
			reasonSub:  "invalid replay json",
		},
		{
			name: "missing ticket",
			raw: mustJSON(ReplayStub{
				StageID: "glass_flats_01",
				Summary: ResultSummary{DurationMs: 90_000},
				Events:  stubEvents(20, 90_000),
			}),
			wantStatus: StatusRejected,
			wantOK:     false,
			reasonSub:  "ticket_id and stage_id required",
		},
		{
			name: "too few events (ticket farm)",
			raw: mustJSON(ReplayStub{
				TicketID: "t1",
				StageID:  "glass_flats_01",
				Summary:  ResultSummary{DurationMs: 90_000},
				Events:   stubEvents(2, 90_000),
			}),
			wantStatus: StatusRejected,
			wantOK:     false,
			reasonSub:  "event_count 2 below min",
		},
		{
			name: "duration too short (speed hack)",
			raw: mustJSON(ReplayStub{
				TicketID: "t1",
				StageID:  "glass_flats_01",
				Summary:  ResultSummary{DurationMs: 100},
				Events:   stubEvents(20, 100),
			}),
			wantStatus: StatusRejected,
			wantOK:     false,
			reasonSub:  "duration_ms 100 below min",
		},
		{
			name: "duration too long",
			raw: mustJSON(ReplayStub{
				TicketID: "t1",
				StageID:  "glass_flats_01",
				Summary:  ResultSummary{DurationMs: 200_000},
				Events:   stubEvents(20, 200_000),
			}),
			wantStatus: StatusRejected,
			wantOK:     false,
			reasonSub:  "duration_ms 200000 above max",
		},
		{
			name: "too many events",
			raw: mustJSON(ReplayStub{
				TicketID: "t1",
				StageID:  "glass_flats_01",
				Summary:  ResultSummary{DurationMs: 90_000},
				Events:   stubEvents(defaultMaxEvents+1, 90_000),
			}),
			wantStatus: StatusRejected,
			wantOK:     false,
			reasonSub:  "event_count",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got := VerifyReplay([]byte(tt.raw), b)
			if got.OK != tt.wantOK {
				t.Fatalf("ok = %v, want %v; reasons=%v", got.OK, tt.wantOK, got.Reasons)
			}
			if got.Status != tt.wantStatus {
				t.Fatalf("status = %q, want %q; reasons=%v", got.Status, tt.wantStatus, got.Reasons)
			}
			if tt.reasonSub != "" {
				joined := strings.Join(got.Reasons, "; ")
				if !strings.Contains(joined, tt.reasonSub) {
					t.Fatalf("reasons %q missing %q", joined, tt.reasonSub)
				}
			}
			if tt.wantOK && len(got.Reasons) != 0 {
				t.Fatalf("accepted but reasons=%v", got.Reasons)
			}
		})
	}
}

func TestVerifyHTTP(t *testing.T) {
	mux := newMux(DefaultBounds())
	tests := []struct {
		name   string
		method string
		body   string
		want   int
		status string
	}{
		{
			name:   "post accepted",
			method: http.MethodPost,
			body: mustJSON(ReplayStub{
				TicketID: "t-http",
				StageID:  "glass_flats_01",
				Summary:  ResultSummary{DurationMs: 50_000, Score: 10},
				Events:   stubEvents(10, 50_000),
			}),
			want:   http.StatusOK,
			status: StatusAccepted,
		},
		{
			name:   "post rejected short",
			method: http.MethodPost,
			body: mustJSON(ReplayStub{
				TicketID: "t-http",
				StageID:  "glass_flats_01",
				Summary:  ResultSummary{DurationMs: 50},
				Events:   stubEvents(10, 50),
			}),
			want:   http.StatusUnprocessableEntity,
			status: StatusRejected,
		},
		{
			name:   "bad json",
			method: http.MethodPost,
			body:   "not-json",
			want:   http.StatusBadRequest,
			status: StatusError,
		},
		{
			name:   "get not allowed",
			method: http.MethodGet,
			body:   "",
			want:   http.StatusMethodNotAllowed,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			var body *bytes.Reader
			if tt.body == "" {
				body = bytes.NewReader(nil)
			} else {
				body = bytes.NewReader([]byte(tt.body))
			}
			req := httptest.NewRequest(tt.method, "/verify", body)
			rr := httptest.NewRecorder()
			mux.ServeHTTP(rr, req)
			if rr.Code != tt.want {
				t.Fatalf("status = %d, want %d; body=%s", rr.Code, tt.want, rr.Body.String())
			}
			if tt.status == "" {
				return
			}
			var got VerifyResult
			if err := json.Unmarshal(rr.Body.Bytes(), &got); err != nil {
				t.Fatal(err)
			}
			if got.Status != tt.status {
				t.Fatalf("verify status = %q, want %q", got.Status, tt.status)
			}
		})
	}
}

func mustJSON(v any) string {
	b, err := json.Marshal(v)
	if err != nil {
		panic(err)
	}
	return string(b)
}
