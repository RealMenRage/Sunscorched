package main

import (
	"errors"
	"testing"
	"time"
)

type fixedClock struct{ t time.Time }

func (c fixedClock) Now() time.Time { return c.t }

func TestNormalize(t *testing.T) {
	tests := []struct {
		name string
		in   string
		want string
	}{
		{name: "upper", in: "scorch-wk01", want: "SCORCH-WK01"},
		{name: "strip spaces", in: "  OASIS DROP  ", want: "OASISDROP"},
		{name: "mixed", in: " glass-dawn ", want: "GLASS-DAWN"},
		{name: "empty", in: "   ", want: ""},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			if got := Normalize(tt.in); got != tt.want {
				t.Fatalf("Normalize(%q) = %q, want %q", tt.in, got, tt.want)
			}
		})
	}
}

func TestValidateFormat(t *testing.T) {
	tests := []struct {
		code string
		ok   bool
	}{
		{code: "SCORCH-WK01", ok: true},
		{code: "AB12", ok: true},
		{code: "ABCDEFGHIJKLMNOPQRSTUVWX", ok: true}, // 24
		{code: "ABC", ok: false},                      // <4
		{code: "ABCDEFGHIJKLMNOPQRSTUVWXY", ok: false}, // 25
		{code: "bad code!", ok: false},
		{code: "lower-ok-after-norm", ok: false}, // ValidateFormat expects normalized
		{code: "HAS_UNDER", ok: false},
		{code: "", ok: false},
	}
	for _, tt := range tests {
		t.Run(tt.code, func(t *testing.T) {
			if got := ValidateFormat(tt.code); got != tt.ok {
				t.Fatalf("ValidateFormat(%q) = %v, want %v", tt.code, got, tt.ok)
			}
		})
	}
}

func TestRedeemTable(t *testing.T) {
	now := time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)
	maxTwo := 2

	tests := []struct {
		name      string
		seed      []PromoCode
		prior     []RedeemInput // redemptions before the subject call
		in        RedeemInput
		wantErr   error
		wantItems int
		wantQty   int64 // first item qty when success
	}{
		{
			name: "happy path",
			seed: []PromoCode{{
				Code: "SCORCH-WK01", Campaign: "weekly",
				RewardPayload: RewardPayload{Items: []RewardItem{{ItemID: "amber_cells", Qty: 100}}},
				StartsAt: now.Add(-time.Hour), ExpiresAt: now.Add(time.Hour),
			}},
			in:        RedeemInput{AccountID: "acct-1", CharacterID: "char-1", Code: "scorch-wk01", Channel: "in_game"},
			wantItems: 1,
			wantQty:   100,
		},
		{
			name: "bad format",
			seed: nil,
			in:   RedeemInput{AccountID: "acct-1", Code: "!!", Channel: "in_game"},
			wantErr: ErrBadFormat,
		},
		{
			name: "missing account",
			seed: []PromoCode{{
				Code: "SCORCH-WK01",
				RewardPayload: RewardPayload{Items: []RewardItem{{ItemID: "amber_cells", Qty: 1}}},
				StartsAt: now.Add(-time.Hour), ExpiresAt: now.Add(time.Hour),
			}},
			in:      RedeemInput{Code: "SCORCH-WK01", Channel: "in_game"},
			wantErr: ErrMissingAccount,
		},
		{
			name: "bad channel",
			seed: []PromoCode{{
				Code: "SCORCH-WK01",
				RewardPayload: RewardPayload{Items: []RewardItem{{ItemID: "amber_cells", Qty: 1}}},
				StartsAt: now.Add(-time.Hour), ExpiresAt: now.Add(time.Hour),
			}},
			in:      RedeemInput{AccountID: "a", Code: "SCORCH-WK01", Channel: "sms"},
			wantErr: ErrBadChannel,
		},
		{
			name:    "unknown code",
			seed:    nil,
			in:      RedeemInput{AccountID: "a", Code: "NOPE-CODE", Channel: "in_game"},
			wantErr: ErrInvalidCode,
		},
		{
			name: "expired",
			seed: []PromoCode{{
				Code: "OLD-CODE",
				RewardPayload: RewardPayload{Items: []RewardItem{{ItemID: "amber_cells", Qty: 1}}},
				StartsAt: now.Add(-48 * time.Hour), ExpiresAt: now.Add(-time.Hour),
			}},
			in:      RedeemInput{AccountID: "a", Code: "OLD-CODE", Channel: "web_portal"},
			wantErr: ErrCodeExpired,
		},
		{
			name: "not started",
			seed: []PromoCode{{
				Code: "FUTURE-1",
				RewardPayload: RewardPayload{Items: []RewardItem{{ItemID: "amber_cells", Qty: 1}}},
				StartsAt: now.Add(time.Hour), ExpiresAt: now.Add(48 * time.Hour),
			}},
			in:      RedeemInput{AccountID: "a", Code: "FUTURE-1", Channel: "in_game"},
			wantErr: ErrCodeNotStarted,
		},
		{
			name: "disabled",
			seed: []PromoCode{{
				Code: "OFF-CODE", Disabled: true,
				RewardPayload: RewardPayload{Items: []RewardItem{{ItemID: "amber_cells", Qty: 1}}},
				StartsAt: now.Add(-time.Hour), ExpiresAt: now.Add(time.Hour),
			}},
			in:      RedeemInput{AccountID: "a", Code: "OFF-CODE", Channel: "in_game"},
			wantErr: ErrCodeDisabled,
		},
		{
			name: "one-time per account",
			seed: []PromoCode{{
				Code: "ONCE-1",
				RewardPayload: RewardPayload{Items: []RewardItem{{ItemID: "amber_cells", Qty: 5}}},
				StartsAt: now.Add(-time.Hour), ExpiresAt: now.Add(time.Hour),
			}},
			prior: []RedeemInput{
				{AccountID: "acct-1", Code: "ONCE-1", Channel: "in_game"},
			},
			in:      RedeemInput{AccountID: "acct-1", Code: "ONCE-1", Channel: "in_game"},
			wantErr: ErrAlreadyClaimed,
		},
		{
			name: "same code different accounts ok",
			seed: []PromoCode{{
				Code: "SHARE-1",
				RewardPayload: RewardPayload{Items: []RewardItem{{ItemID: "amber_cells", Qty: 7}}},
				StartsAt: now.Add(-time.Hour), ExpiresAt: now.Add(time.Hour),
			}},
			prior: []RedeemInput{
				{AccountID: "acct-1", Code: "SHARE-1", Channel: "in_game"},
			},
			in:        RedeemInput{AccountID: "acct-2", Code: "SHARE-1", Channel: "web_portal"},
			wantItems: 1,
			wantQty:   7,
		},
		{
			name: "global cap exhausted",
			seed: []PromoCode{{
				Code: "CAP-1", MaxGlobal: &maxTwo,
				RewardPayload: RewardPayload{Items: []RewardItem{{ItemID: "amber_cells", Qty: 1}}},
				StartsAt: now.Add(-time.Hour), ExpiresAt: now.Add(time.Hour),
			}},
			prior: []RedeemInput{
				{AccountID: "a1", Code: "CAP-1", Channel: "in_game"},
				{AccountID: "a2", Code: "CAP-1", Channel: "in_game"},
			},
			in:      RedeemInput{AccountID: "a3", Code: "CAP-1", Channel: "in_game"},
			wantErr: ErrCodeExhausted,
		},
		{
			name: "server qty not client qty",
			seed: []PromoCode{{
				Code: "AUTH-1",
				RewardPayload: RewardPayload{Items: []RewardItem{{ItemID: "amber_cells", Qty: 42}}},
				StartsAt: now.Add(-time.Hour), ExpiresAt: now.Add(time.Hour),
			}},
			in:        RedeemInput{AccountID: "a", Code: "AUTH-1", Channel: "in_game"},
			wantItems: 1,
			wantQty:   42, // would stay 42 even if a client asked for 9999
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			store := NewMemoryStore()
			for _, p := range tt.seed {
				store.Put(p)
			}
			eng := NewEngine(store, fixedClock{t: now})
			for _, prev := range tt.prior {
				if _, err := eng.Redeem(prev); err != nil {
					t.Fatalf("prior redeem: %v", err)
				}
			}

			got, err := eng.Redeem(tt.in)
			if tt.wantErr != nil {
				if !errors.Is(err, tt.wantErr) {
					t.Fatalf("err = %v, want %v", err, tt.wantErr)
				}
				return
			}
			if err != nil {
				t.Fatalf("unexpected err: %v", err)
			}
			if got.MailID == "" {
				t.Fatal("mail_id empty")
			}
			if len(got.Rewards.Items) != tt.wantItems {
				t.Fatalf("items = %d, want %d", len(got.Rewards.Items), tt.wantItems)
			}
			if tt.wantItems > 0 && got.Rewards.Items[0].Qty != tt.wantQty {
				t.Fatalf("qty = %d, want %d (server authority)", got.Rewards.Items[0].Qty, tt.wantQty)
			}
		})
	}
}

func TestRedeemIgnoresMutatingClientPayload(t *testing.T) {
	// Engine.Redeem has no Rewards field on input: compile-time proof that
	// callers cannot inject amounts through the redeem API surface.
	now := time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)
	store := NewMemoryStore()
	store.Put(PromoCode{
		Code: "AUTH-2",
		RewardPayload: RewardPayload{Items: []RewardItem{{ItemID: "amber_cells", Qty: 3}}},
		StartsAt: now.Add(-time.Hour), ExpiresAt: now.Add(time.Hour),
	})
	eng := NewEngine(store, fixedClock{t: now})
	got, err := eng.Redeem(RedeemInput{
		AccountID: "a",
		Code:      "AUTH-2",
		Channel:   "in_game",
	})
	if err != nil {
		t.Fatal(err)
	}
	if got.Rewards.Items[0].Qty != 3 {
		t.Fatalf("qty = %d, want 3", got.Rewards.Items[0].Qty)
	}
}
