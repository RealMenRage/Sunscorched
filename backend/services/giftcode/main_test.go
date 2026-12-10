package main

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"
)

func TestListenAddr(t *testing.T) {
	tests := []struct {
		name string
		port string
		want string
	}{
		{name: "default", port: "", want: ":8081"},
		{name: "custom", port: "9090", want: ":9090"},
		{name: "high port", port: "18081", want: ":18081"},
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
	req := httptest.NewRequest(http.MethodGet, "/healthz", nil)
	rr := httptest.NewRecorder()
	healthz(rr, req)

	if rr.Code != http.StatusOK {
		t.Fatalf("status = %d, want %d", rr.Code, http.StatusOK)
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
	if body["service"] != "giftcode" {
		t.Fatalf("service = %v, want giftcode", body["service"])
	}
}

func TestRedeemHTTP(t *testing.T) {
	now := time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)
	store := NewMemoryStore()
	store.Put(PromoCode{
		Code: "SCORCH-WK01",
		RewardPayload: RewardPayload{Items: []RewardItem{
			{ItemID: "amber_cells", Qty: 100},
		}},
		StartsAt:  now.Add(-time.Hour),
		ExpiresAt: now.Add(time.Hour),
	})
	eng := NewEngine(store, fixedClock{t: now})
	handler := redeemHandler(eng)

	tests := []struct {
		name       string
		method     string
		body       string
		wantStatus int
		wantErr    string
		wantQty    int64
	}{
		{
			name:       "success public_uid",
			method:     http.MethodPost,
			body:       `{"public_uid":"1000000001","code":"scorch-wk01","character_id":"c1","channel":"web_portal"}`,
			wantStatus: http.StatusOK,
			wantQty:    100,
		},
		{
			name:       "client rewards ignored",
			method:     http.MethodPost,
			body:       `{"account_id":"acct-x","code":"SCORCH-WK01","channel":"in_game","rewards":{"items":[{"item_id":"amber_cells","qty":9999}]},"amount":9999}`,
			wantStatus: http.StatusOK,
			wantQty:    100,
		},
		{
			name:       "already redeemed",
			method:     http.MethodPost,
			body:       `{"account_id":"acct-x","code":"SCORCH-WK01","channel":"in_game"}`,
			wantStatus: http.StatusConflict,
			wantErr:    "ALREADY_REDEEMED",
		},
		{
			name:       "bad format",
			method:     http.MethodPost,
			body:       `{"account_id":"a","code":"no","channel":"in_game"}`,
			wantStatus: http.StatusBadRequest,
			wantErr:    "BAD_FORMAT",
		},
		{
			name:       "method not allowed",
			method:     http.MethodGet,
			body:       ``,
			wantStatus: http.StatusMethodNotAllowed,
			wantErr:    "METHOD_NOT_ALLOWED",
		},
		{
			name:       "bad json",
			method:     http.MethodPost,
			body:       `{`,
			wantStatus: http.StatusBadRequest,
			wantErr:    "BAD_REQUEST",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			req := httptest.NewRequest(tt.method, "/svc/giftcode/redeem", bytes.NewBufferString(tt.body))
			rr := httptest.NewRecorder()
			handler(rr, req)
			if rr.Code != tt.wantStatus {
				t.Fatalf("status = %d, want %d; body=%s", rr.Code, tt.wantStatus, rr.Body.String())
			}
			if tt.wantErr != "" {
				var eb errorBody
				if err := json.Unmarshal(rr.Body.Bytes(), &eb); err != nil {
					t.Fatal(err)
				}
				if eb.Error != tt.wantErr {
					t.Fatalf("error = %q, want %q", eb.Error, tt.wantErr)
				}
				return
			}
			var got RedeemResult
			if err := json.Unmarshal(rr.Body.Bytes(), &got); err != nil {
				t.Fatal(err)
			}
			if len(got.Rewards.Items) != 1 || got.Rewards.Items[0].Qty != tt.wantQty {
				t.Fatalf("rewards = %+v, want qty %d", got.Rewards, tt.wantQty)
			}
		})
	}
}

func TestStatusFor(t *testing.T) {
	tests := []struct {
		err  error
		code int
	}{
		{ErrBadFormat, http.StatusBadRequest},
		{ErrMissingAccount, http.StatusBadRequest},
		{ErrInvalidCode, http.StatusNotFound},
		{ErrCodeExpired, http.StatusNotFound},
		{ErrAlreadyClaimed, http.StatusConflict},
		{ErrCodeExhausted, http.StatusConflict},
	}
	for _, tt := range tests {
		if got := statusFor(tt.err); got != tt.code {
			t.Fatalf("statusFor(%v) = %d, want %d", tt.err, got, tt.code)
		}
	}
}
