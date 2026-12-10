package main

import "time"

// Clock abstracts time for table-driven expiry tests.
type Clock interface {
	Now() time.Time
}

type realClock struct{}

func (realClock) Now() time.Time { return time.Now().UTC() }

// Engine is the pure redeem validator (Phase 2 stub: memory store, no mail/DB).
type Engine struct {
	store Store
	clock Clock
}

// NewEngine wires store + clock. clock nil → UTC wall clock.
func NewEngine(store Store, clock Clock) *Engine {
	if clock == nil {
		clock = realClock{}
	}
	return &Engine{store: store, clock: clock}
}

// Redeem normalizes, checks format, claims once per account, returns server rewards.
// Client-supplied amounts are never read — RewardPayload comes only from the store.
func (e *Engine) Redeem(in RedeemInput) (RedeemResult, error) {
	if in.AccountID == "" {
		return RedeemResult{}, ErrMissingAccount
	}
	if err := validateChannel(in.Channel); err != nil {
		return RedeemResult{}, err
	}

	code := Normalize(in.Code)
	if !ValidateFormat(code) {
		return RedeemResult{}, ErrBadFormat
	}

	promo, err := e.store.TryClaim(code, in.AccountID, e.clock.Now())
	if err != nil {
		return RedeemResult{}, err
	}

	mailID, err := newMailID()
	if err != nil {
		return RedeemResult{}, err
	}

	return RedeemResult{
		MailID:  mailID,
		Rewards: promo.RewardPayload,
		Code:    promo.Code,
	}, nil
}
