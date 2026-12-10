package main

import (
	"encoding/json"
	"fmt"
)

// Stub Phase 2 bounds until expedition_bounds.json + full sim land
// (docs/plans/expedition-run.md: empty/short input_log rejected; duration window).
const (
	defaultMinDurationMs = 1_000
	defaultMaxDurationMs = 180_000
	defaultMinEvents     = 5
	defaultMaxEvents     = 10_000
)

// Bounds are hard limits applied before any headless re-sim.
type Bounds struct {
	MinDurationMs int32
	MaxDurationMs int32
	MinEvents     int
	MaxEvents     int
}

// DefaultBounds returns the in-memory Phase 2 stub limits.
func DefaultBounds() Bounds {
	return Bounds{
		MinDurationMs: defaultMinDurationMs,
		MaxDurationMs: defaultMaxDurationMs,
		MinEvents:     defaultMinEvents,
		MaxEvents:     defaultMaxEvents,
	}
}

// ResultSummary mirrors the expedition-run plan summary (no reward amounts).
type ResultSummary struct {
	DurationMs   int32 `json:"duration_ms"`
	SquadEnd     int32 `json:"squad_end"`
	SquadPeak    int32 `json:"squad_peak"`
	BossKilled   bool  `json:"boss_killed"`
	ShieldBreaks int16 `json:"shield_breaks"`
	Score        int64 `json:"score"`
	Stars        int8  `json:"stars"`
}

// ReplayEvent is a stub input-log sample (lane @ ~20 Hz or a gate choice).
type ReplayEvent struct {
	TMs  int32   `json:"t_ms"`
	Kind string  `json:"kind"`
	Lane float64 `json:"lane,omitempty"`
	Gate string  `json:"gate,omitempty"`
}

// ReplayStub is the Phase 2 JSON body for POST /verify.
type ReplayStub struct {
	TicketID string        `json:"ticket_id"`
	StageID  string        `json:"stage_id"`
	Summary  ResultSummary `json:"summary"`
	Events   []ReplayEvent `json:"events"`
}

// VerifyStatus values align lightly with run_submissions.verify_status.
const (
	StatusAccepted = "accepted"
	StatusRejected = "rejected"
	StatusError    = "error"
)

// VerifyResult is the in-memory response (no queue / DB yet).
type VerifyResult struct {
	OK         bool     `json:"ok"`
	Status     string   `json:"status"`
	Reasons    []string `json:"reasons,omitempty"`
	TicketID   string   `json:"ticket_id,omitempty"`
	StageID    string   `json:"stage_id,omitempty"`
	EventCount int      `json:"event_count"`
	DurationMs int32    `json:"duration_ms"`
}

// ParseReplay decodes stub replay JSON.
func ParseReplay(raw []byte) (ReplayStub, error) {
	var r ReplayStub
	if len(raw) == 0 {
		return r, fmt.Errorf("empty body")
	}
	if err := json.Unmarshal(raw, &r); err != nil {
		return r, fmt.Errorf("invalid replay json: %w", err)
	}
	return r, nil
}

// CheckBounds validates duration and event-count anti-cheat gates.
func CheckBounds(r ReplayStub, b Bounds) []string {
	var reasons []string
	n := len(r.Events)
	if n < b.MinEvents {
		reasons = append(reasons, fmt.Sprintf("event_count %d below min %d", n, b.MinEvents))
	}
	if n > b.MaxEvents {
		reasons = append(reasons, fmt.Sprintf("event_count %d above max %d", n, b.MaxEvents))
	}
	d := r.Summary.DurationMs
	if d < b.MinDurationMs {
		reasons = append(reasons, fmt.Sprintf("duration_ms %d below min %d", d, b.MinDurationMs))
	}
	if d > b.MaxDurationMs {
		reasons = append(reasons, fmt.Sprintf("duration_ms %d above max %d", d, b.MaxDurationMs))
	}
	return reasons
}

// VerifyReplay parses and applies in-memory bounds only (no headless sim yet).
func VerifyReplay(raw []byte, b Bounds) VerifyResult {
	r, err := ParseReplay(raw)
	if err != nil {
		return VerifyResult{
			OK:     false,
			Status: StatusError,
			Reasons: []string{err.Error()},
		}
	}
	if r.TicketID == "" || r.StageID == "" {
		return VerifyResult{
			OK:         false,
			Status:     StatusRejected,
			Reasons:    []string{"ticket_id and stage_id required"},
			TicketID:   r.TicketID,
			StageID:    r.StageID,
			EventCount: len(r.Events),
			DurationMs: r.Summary.DurationMs,
		}
	}
	reasons := CheckBounds(r, b)
	out := VerifyResult{
		TicketID:   r.TicketID,
		StageID:    r.StageID,
		EventCount: len(r.Events),
		DurationMs: r.Summary.DurationMs,
		Reasons:    reasons,
	}
	if len(reasons) > 0 {
		out.OK = false
		out.Status = StatusRejected
		return out
	}
	out.OK = true
	out.Status = StatusAccepted
	return out
}
