package main

import (
	"crypto/rand"
	"encoding/hex"
	"errors"
	"fmt"
	"regexp"
	"strings"
	"time"
)

// Code format from GDD 07 / docs/plans/giftcodes.md.
var codeFormat = regexp.MustCompile(`^[A-Z0-9-]{4,24}$`)

// Typed redeem failures (Phase 2 stub; full engine uses the same codes).
var (
	ErrBadFormat      = errors.New("BAD_FORMAT")
	ErrInvalidCode    = errors.New("INVALID_CODE")
	ErrCodeDisabled   = errors.New("CODE_DISABLED")
	ErrCodeNotStarted = errors.New("CODE_NOT_STARTED")
	ErrCodeExpired    = errors.New("CODE_EXPIRED")
	ErrCodeExhausted  = errors.New("CODE_EXHAUSTED")
	ErrAlreadyClaimed = errors.New("ALREADY_REDEEMED")
	ErrBadChannel     = errors.New("BAD_CHANNEL")
	ErrMissingAccount = errors.New("MISSING_ACCOUNT")
)

// RewardItem is one grant line. Qty is always server-authored.
type RewardItem struct {
	ItemID string `json:"item_id"`
	Qty    int64  `json:"qty"`
}

// RewardPayload matches docs/plans/giftcodes.md. Never accept this from the client.
type RewardPayload struct {
	Items []RewardItem `json:"items"`
}

// PromoCode is the in-memory shape of a promo_codes row (no DB in this stub).
type PromoCode struct {
	Code          string
	Campaign      string
	RewardPayload RewardPayload
	StartsAt      time.Time
	ExpiresAt     time.Time
	MaxGlobal     *int // nil = unlimited
	ClaimedCount  int
	Disabled      bool
	PerAccount    int // stub enforces 1 when unset/<=0
}

// RedeemInput is what the client may send. No reward amounts.
type RedeemInput struct {
	AccountID   string
	CharacterID string
	Code        string
	Channel     string // in_game | web_portal
}

// RedeemResult is returned on success. Rewards come only from the store.
type RedeemResult struct {
	MailID  string        `json:"mail_id"`
	Rewards RewardPayload `json:"rewards"`
	Code    string        `json:"code"`
}

// Normalize uppercases and strips spaces (GDD 07 step 2).
func Normalize(code string) string {
	code = strings.ToUpper(strings.TrimSpace(code))
	code = strings.ReplaceAll(code, " ", "")
	return code
}

// ValidateFormat checks the GDD CHECK constraint without a DB.
func ValidateFormat(code string) bool {
	return codeFormat.MatchString(code)
}

func newMailID() (string, error) {
	var b [16]byte
	if _, err := rand.Read(b[:]); err != nil {
		return "", err
	}
	// UUID-ish hex for stub mail_id (Oasis Mail insert deferred to Phase 2b).
	return fmt.Sprintf("%s-%s-%s-%s-%s",
		hex.EncodeToString(b[0:4]),
		hex.EncodeToString(b[4:6]),
		hex.EncodeToString(b[6:8]),
		hex.EncodeToString(b[8:10]),
		hex.EncodeToString(b[10:16]),
	), nil
}

func clonePayload(p RewardPayload) RewardPayload {
	out := RewardPayload{Items: make([]RewardItem, len(p.Items))}
	copy(out.Items, p.Items)
	return out
}

func validateChannel(ch string) error {
	switch ch {
	case "in_game", "web_portal":
		return nil
	default:
		return ErrBadChannel
	}
}
