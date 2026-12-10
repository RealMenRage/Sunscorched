package main

import (
	"sync"
	"time"
)

// Store is the redeem dependency. MemoryStore is the Phase 2 stub; Postgres comes later.
type Store interface {
	Lookup(code string) (PromoCode, bool)
	TryClaim(code, accountID string, now time.Time) (PromoCode, error)
}

// MemoryStore holds promo codes and per-account redemptions in process memory.
// Concurrent-safe for stub race tests; not durable across restarts.
type MemoryStore struct {
	mu          sync.Mutex
	codes       map[string]*PromoCode
	redemptions map[string]struct{} // key: code + "\x00" + accountID
}

// NewMemoryStore builds an empty store. Seed with SeedDemoCodes for local HTTP.
func NewMemoryStore() *MemoryStore {
	return &MemoryStore{
		codes:       make(map[string]*PromoCode),
		redemptions: make(map[string]struct{}),
	}
}

func redemptionKey(code, accountID string) string {
	return code + "\x00" + accountID
}

// Put registers or replaces a promo code (tests / seed).
func (s *MemoryStore) Put(p PromoCode) {
	s.mu.Lock()
	defer s.mu.Unlock()
	cp := p
	if cp.PerAccount <= 0 {
		cp.PerAccount = 1
	}
	s.codes[Normalize(cp.Code)] = &cp
}

// Lookup returns a copy of the promo row if present.
func (s *MemoryStore) Lookup(code string) (PromoCode, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	p, ok := s.codes[Normalize(code)]
	if !ok {
		return PromoCode{}, false
	}
	out := *p
	out.RewardPayload = clonePayload(p.RewardPayload)
	return out, true
}

// TryClaim validates window / caps / one-time use and records the redemption.
// Rewards are taken from the stored promo only (server authority).
func (s *MemoryStore) TryClaim(code, accountID string, now time.Time) (PromoCode, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	norm := Normalize(code)
	p, ok := s.codes[norm]
	if !ok {
		return PromoCode{}, ErrInvalidCode
	}
	if p.Disabled {
		return PromoCode{}, ErrCodeDisabled
	}
	if now.Before(p.StartsAt) {
		return PromoCode{}, ErrCodeNotStarted
	}
	if !now.Before(p.ExpiresAt) {
		return PromoCode{}, ErrCodeExpired
	}
	key := redemptionKey(norm, accountID)
	if _, claimed := s.redemptions[key]; claimed {
		return PromoCode{}, ErrAlreadyClaimed
	}
	if p.MaxGlobal != nil && p.ClaimedCount >= *p.MaxGlobal {
		return PromoCode{}, ErrCodeExhausted
	}

	p.ClaimedCount++
	s.redemptions[key] = struct{}{}

	out := *p
	out.RewardPayload = clonePayload(p.RewardPayload)
	return out, nil
}

// SeedDemoCodes loads short-lived demo promos for local curl (not production data).
func SeedDemoCodes(s *MemoryStore, now time.Time) {
	maxOne := 1
	s.Put(PromoCode{
		Code:     "SCORCH-WK01",
		Campaign: "weekly",
		RewardPayload: RewardPayload{Items: []RewardItem{
			{ItemID: "amber_cells", Qty: 100},
			{ItemID: "speedup_min_5", Qty: 3},
		}},
		StartsAt:  now.Add(-24 * time.Hour),
		ExpiresAt: now.Add(7 * 24 * time.Hour),
		MaxGlobal: nil,
		Disabled:  false,
	})
	s.Put(PromoCode{
		Code:     "OASIS-DROP",
		Campaign: "weekly",
		RewardPayload: RewardPayload{Items: []RewardItem{
			{ItemID: "amber_cells", Qty: 50},
		}},
		StartsAt:  now.Add(-time.Hour),
		ExpiresAt: now.Add(48 * time.Hour),
		MaxGlobal: &maxOne,
		Disabled:  false,
	})
	s.Put(PromoCode{
		Code:     "GLASS-DAWN",
		Campaign: "support",
		RewardPayload: RewardPayload{Items: []RewardItem{
			{ItemID: "speedup_min_5", Qty: 1},
		}},
		StartsAt:  now.Add(-time.Hour),
		ExpiresAt: now.Add(-time.Minute), // already expired
		Disabled:  false,
	})
}
