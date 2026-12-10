package accounts

import (
	"context"
	"encoding/json"
	"strings"
	"testing"
	"time"
)

func TestRPCIDBootstrapGuest(t *testing.T) {
	if RPCIDBootstrapGuest != "rpc_bootstrap_guest" {
		t.Fatalf("RPCIDBootstrapGuest = %q, want rpc_bootstrap_guest", RPCIDBootstrapGuest)
	}
}

func TestDecodeBootstrapGuestRequest(t *testing.T) {
	tests := []struct {
		name    string
		payload string
		want    BootstrapGuestRequest
		wantErr bool
	}{
		{
			name:    "valid",
			payload: `{"device_attest":"attest-abcdef","age_ok":true}`,
			want:    BootstrapGuestRequest{DeviceAttest: "attest-abcdef", AgeOK: true},
		},
		{
			name:    "age false",
			payload: `{"device_attest":"attest-abcdef","age_ok":false}`,
			want:    BootstrapGuestRequest{DeviceAttest: "attest-abcdef", AgeOK: false},
		},
		{
			name:    "missing fields",
			payload: `{}`,
			want:    BootstrapGuestRequest{},
		},
		{name: "empty payload", payload: "", wantErr: true},
		{name: "whitespace payload", payload: "   ", wantErr: true},
		{name: "invalid json", payload: `{nope`, wantErr: true},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			got, err := DecodeBootstrapGuestRequest(tt.payload)
			if tt.wantErr {
				if err == nil {
					t.Fatal("expected decode error")
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			if got != tt.want {
				t.Fatalf("got %+v, want %+v", got, tt.want)
			}
		})
	}
}

func TestValidateBootstrapGuestRequest(t *testing.T) {
	tests := []struct {
		name    string
		req     BootstrapGuestRequest
		wantErr string
	}{
		{name: "ok", req: BootstrapGuestRequest{DeviceAttest: "attest-ok-1", AgeOK: true}},
		{name: "age not ok", req: BootstrapGuestRequest{DeviceAttest: "attest-ok-1", AgeOK: false}, wantErr: "age_ok must be true"},
		{name: "missing attest", req: BootstrapGuestRequest{DeviceAttest: "", AgeOK: true}, wantErr: "device_attest required"},
		{name: "whitespace attest", req: BootstrapGuestRequest{DeviceAttest: "   ", AgeOK: true}, wantErr: "device_attest required"},
		{name: "short attest", req: BootstrapGuestRequest{DeviceAttest: "short", AgeOK: true}, wantErr: "device_attest too short"},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			err := ValidateBootstrapGuestRequest(tt.req)
			if tt.wantErr == "" {
				if err != nil {
					t.Fatalf("unexpected err: %v", err)
				}
				return
			}
			if err == nil {
				t.Fatalf("expected error containing %q", tt.wantErr)
			}
			if !strings.Contains(err.Error(), tt.wantErr) {
				t.Fatalf("error = %q, want substring %q", err.Error(), tt.wantErr)
			}
		})
	}
}

func TestBuildBootstrapGuestResponse(t *testing.T) {
	fixed := time.Date(2026, 12, 10, 6, 0, 0, 0, time.UTC)
	tests := []struct {
		name         string
		deviceAttest string
		wantLink     bool
		wantStub     bool
	}{
		{name: "deterministic a", deviceAttest: "device-attest-aaa", wantLink: true, wantStub: true},
		{name: "deterministic b", deviceAttest: "device-attest-bbb", wantLink: true, wantStub: true},
		{name: "trim whitespace", deviceAttest: "  device-attest-aaa  ", wantLink: true, wantStub: true},
	}

	var firstAccount string
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			resp := BuildBootstrapGuestResponse(tt.deviceAttest, fixed)
			if resp.NeedsLink != tt.wantLink || resp.Stub != tt.wantStub {
				t.Fatalf("flags: NeedsLink=%v Stub=%v", resp.NeedsLink, resp.Stub)
			}
			if !strings.HasPrefix(resp.Session.Token, "stub-access:") {
				t.Fatalf("token = %q, want stub-access: prefix", resp.Session.Token)
			}
			if !strings.HasPrefix(resp.Session.RefreshToken, "stub-refresh:") {
				t.Fatalf("refresh = %q, want stub-refresh: prefix", resp.Session.RefreshToken)
			}
			if resp.Session.ExpiresAt != fixed.Unix()+3600 {
				t.Fatalf("ExpiresAt = %d", resp.Session.ExpiresAt)
			}
			if resp.Session.RefreshExpiresAt != fixed.Unix()+30*86400 {
				t.Fatalf("RefreshExpiresAt = %d", resp.Session.RefreshExpiresAt)
			}
			if resp.AccountID == "" || resp.PublicUID == "" {
				t.Fatalf("missing ids: %+v", resp)
			}
			if !strings.HasPrefix(resp.PublicUID, "guest_") {
				t.Fatalf("PublicUID = %q", resp.PublicUID)
			}
			// Same trimmed attest → same account_id
			if strings.TrimSpace(tt.deviceAttest) == "device-attest-aaa" {
				if firstAccount == "" {
					firstAccount = resp.AccountID
				} else if resp.AccountID != firstAccount {
					t.Fatalf("trimmed attest not stable: %q vs %q", firstAccount, resp.AccountID)
				}
			}
			// Encode round-trip preserves plan field names.
			raw, err := json.Marshal(resp)
			if err != nil {
				t.Fatal(err)
			}
			var asMap map[string]any
			if err := json.Unmarshal(raw, &asMap); err != nil {
				t.Fatal(err)
			}
			for _, key := range []string{"session", "account_id", "public_uid", "needs_link", "stub"} {
				if _, ok := asMap[key]; !ok {
					t.Fatalf("missing key %q in %s", key, raw)
				}
			}
			session, ok := asMap["session"].(map[string]any)
			if !ok {
				t.Fatalf("session not object: %T", asMap["session"])
			}
			for _, key := range []string{"token", "refresh_token", "expires_at", "refresh_expires_at"} {
				if _, ok := session[key]; !ok {
					t.Fatalf("missing session.%s", key)
				}
			}
		})
	}
}

func TestBootstrapGuestRPC(t *testing.T) {
	fixed := time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)
	rpc := NewBootstrapGuestRPC(func() time.Time { return fixed })

	tests := []struct {
		name    string
		payload string
		wantErr string
		check   func(t *testing.T, resp BootstrapGuestResponse)
	}{
		{
			name:    "happy path",
			payload: `{"device_attest":"live-attest-001","age_ok":true}`,
			check: func(t *testing.T, resp BootstrapGuestResponse) {
				t.Helper()
				if !resp.Stub || !resp.NeedsLink {
					t.Fatalf("unexpected flags: %+v", resp)
				}
				if resp.Session.ExpiresAt != fixed.Unix()+3600 {
					t.Fatalf("expires_at = %d", resp.Session.ExpiresAt)
				}
			},
		},
		{
			name:    "age gate",
			payload: `{"device_attest":"live-attest-001","age_ok":false}`,
			wantErr: "age_ok must be true",
		},
		{
			name:    "missing attest",
			payload: `{"age_ok":true}`,
			wantErr: "device_attest required",
		},
		{
			name:    "empty payload",
			payload: "",
			wantErr: "invalid payload",
		},
		{
			name:    "bad json",
			payload: `{`,
			wantErr: "invalid payload",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			out, err := rpc(context.Background(), nil, nil, nil, tt.payload)
			if tt.wantErr != "" {
				if err == nil {
					t.Fatalf("expected error containing %q, got out=%s", tt.wantErr, out)
				}
				if !strings.Contains(err.Error(), tt.wantErr) {
					t.Fatalf("error = %q, want substring %q", err.Error(), tt.wantErr)
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			var resp BootstrapGuestResponse
			if err := json.Unmarshal([]byte(out), &resp); err != nil {
				t.Fatal(err)
			}
			if tt.check != nil {
				tt.check(t, resp)
			}
		})
	}
}

func TestDistinctDevicesGetDistinctAccounts(t *testing.T) {
	fixed := time.Unix(1_700_000_000, 0).UTC()
	a := BuildBootstrapGuestResponse("device-one-xxxx", fixed)
	b := BuildBootstrapGuestResponse("device-two-yyyy", fixed)
	if a.AccountID == b.AccountID || a.PublicUID == b.PublicUID {
		t.Fatalf("expected distinct stub ids: a=%+v b=%+v", a, b)
	}
	if a.Session.Token == b.Session.Token {
		t.Fatal("expected distinct stub tokens")
	}
}
