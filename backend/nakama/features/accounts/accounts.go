package accounts

import (
	"context"
	"crypto/sha256"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"strings"
	"time"

	"github.com/heroiclabs/nakama-common/runtime"
)

// RPCIDBootstrapGuest is the client-facing guest bootstrap RPC name (docs/plans/auth.md).
const RPCIDBootstrapGuest = "rpc_bootstrap_guest"

// BootstrapGuestRequest is the JSON body for rpc_bootstrap_guest.
// device_attest is a client attestation blob placeholder (App Attest / Play Integrity later).
// Stub does not verify attestation or issue real secrets.
type BootstrapGuestRequest struct {
	DeviceAttest string `json:"device_attest"`
	AgeOK        bool   `json:"age_ok"`
}

// SessionPayload is the session shape returned to the client.
// Tokens are opaque stub strings only — never real JWT secrets or key material.
type SessionPayload struct {
	Token            string `json:"token"`
	RefreshToken     string `json:"refresh_token"`
	ExpiresAt        int64  `json:"expires_at"`
	RefreshExpiresAt int64  `json:"refresh_expires_at"`
}

// BootstrapGuestResponse matches docs/plans/auth.md rpc_bootstrap_guest response.
type BootstrapGuestResponse struct {
	Session    SessionPayload `json:"session"`
	AccountID  string         `json:"account_id"`
	PublicUID  string         `json:"public_uid"`
	NeedsLink  bool           `json:"needs_link"`
	Stub       bool           `json:"stub"`
}

// NewBootstrapGuestRPC builds the Phase 2 stub for guest registration.
// Real device-secret + attestation lands after docs/plans/auth.md is approved.
func NewBootstrapGuestRPC(now func() time.Time) func(context.Context, runtime.Logger, *sql.DB, runtime.NakamaModule, string) (string, error) {
	if now == nil {
		now = time.Now
	}
	return func(ctx context.Context, logger runtime.Logger, db *sql.DB, nk runtime.NakamaModule, payload string) (string, error) {
		_ = ctx
		_ = logger
		_ = db
		_ = nk

		req, err := DecodeBootstrapGuestRequest(payload)
		if err != nil {
			return "", runtime.NewError(fmt.Sprintf("invalid payload: %v", err), 3)
		}
		if err := ValidateBootstrapGuestRequest(req); err != nil {
			return "", runtime.NewError(err.Error(), 3)
		}

		resp := BuildBootstrapGuestResponse(req.DeviceAttest, now())
		out, err := json.Marshal(resp)
		if err != nil {
			return "", err
		}
		return string(out), nil
	}
}

// DecodeBootstrapGuestRequest parses the RPC JSON body.
func DecodeBootstrapGuestRequest(payload string) (BootstrapGuestRequest, error) {
	var req BootstrapGuestRequest
	if strings.TrimSpace(payload) == "" {
		return req, fmt.Errorf("empty payload")
	}
	if err := json.Unmarshal([]byte(payload), &req); err != nil {
		return req, err
	}
	return req, nil
}

// ValidateBootstrapGuestRequest enforces stub-level input rules (no attestation crypto yet).
func ValidateBootstrapGuestRequest(req BootstrapGuestRequest) error {
	if !req.AgeOK {
		return fmt.Errorf("age_ok must be true")
	}
	attest := strings.TrimSpace(req.DeviceAttest)
	if attest == "" {
		return fmt.Errorf("device_attest required")
	}
	if len(attest) < 8 {
		return fmt.Errorf("device_attest too short")
	}
	return nil
}

// BuildBootstrapGuestResponse returns a deterministic stub session payload for a device attest string.
// IDs and tokens are derived hashes prefixed with stub- — not usable as real credentials.
func BuildBootstrapGuestResponse(deviceAttest string, at time.Time) BootstrapGuestResponse {
	digest := sha256.Sum256([]byte("sunscorch-guest-stub|" + strings.TrimSpace(deviceAttest)))
	hexID := hex.EncodeToString(digest[:16])
	accountID := "00000000-0000-4000-8000-" + hexID[:12]
	publicUID := "guest_" + hexID[:10]

	accessTTL := int64(3600)      // 1 h access (plan)
	refreshTTL := int64(30 * 86400) // 30 d refresh (plan)
	unix := at.UTC().Unix()

	return BootstrapGuestResponse{
		Session: SessionPayload{
			Token:            "stub-access:" + hexID,
			RefreshToken:     "stub-refresh:" + hexID,
			ExpiresAt:        unix + accessTTL,
			RefreshExpiresAt: unix + refreshTTL,
		},
		AccountID: accountID,
		PublicUID: publicUID,
		NeedsLink: true,
		Stub:      true,
	}
}
