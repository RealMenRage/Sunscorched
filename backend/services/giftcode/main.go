package main

import (
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"os"
	"time"
)

// redeemRequest is the HTTP body for POST /svc/giftcode/redeem.
// public_uid stands in for account_id in this stub (web portal shape from the plan).
// Any client "rewards" / "amount" fields are deliberately ignored (server authority).
type redeemRequest struct {
	PublicUID   string `json:"public_uid"`
	AccountID   string `json:"account_id"`
	CharacterID string `json:"character_id"`
	Code        string `json:"code"`
	Channel     string `json:"channel"`
}

type errorBody struct {
	Error string `json:"error"`
}

func main() {
	addr := listenAddr()
	store := NewMemoryStore()
	SeedDemoCodes(store, time.Now().UTC())
	eng := NewEngine(store, nil)

	mux := http.NewServeMux()
	mux.HandleFunc("/healthz", healthz)
	mux.HandleFunc("/svc/giftcode/redeem", redeemHandler(eng))

	log.Printf("giftcode listening on %s (in-memory redeem stub)", addr)
	log.Fatal(http.ListenAndServe(addr, mux))
}

func listenAddr() string {
	if p := os.Getenv("PORT"); p != "" {
		return ":" + p
	}
	return ":8081"
}

func healthz(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(map[string]any{"ok": true, "service": "giftcode"})
}

func redeemHandler(eng *Engine) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodPost {
			writeJSON(w, http.StatusMethodNotAllowed, errorBody{Error: "METHOD_NOT_ALLOWED"})
			return
		}

		var req redeemRequest
		if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
			writeJSON(w, http.StatusBadRequest, errorBody{Error: "BAD_REQUEST"})
			return
		}
		// redeemRequest has no rewards/amount fields: any client-supplied grant
		// payload in the JSON is dropped by encoding/json and never applied.

		accountID := req.AccountID
		if accountID == "" {
			accountID = req.PublicUID
		}
		channel := req.Channel
		if channel == "" {
			channel = "in_game"
		}

		result, err := eng.Redeem(RedeemInput{
			AccountID:   accountID,
			CharacterID: req.CharacterID,
			Code:        req.Code,
			Channel:     channel,
		})
		if err != nil {
			writeJSON(w, statusFor(err), errorBody{Error: err.Error()})
			return
		}
		writeJSON(w, http.StatusOK, result)
	}
}

func statusFor(err error) int {
	switch {
	case errors.Is(err, ErrBadFormat), errors.Is(err, ErrBadChannel), errors.Is(err, ErrMissingAccount):
		return http.StatusBadRequest
	case errors.Is(err, ErrInvalidCode), errors.Is(err, ErrCodeDisabled),
		errors.Is(err, ErrCodeNotStarted), errors.Is(err, ErrCodeExpired):
		return http.StatusNotFound
	case errors.Is(err, ErrAlreadyClaimed), errors.Is(err, ErrCodeExhausted):
		return http.StatusConflict
	default:
		return http.StatusInternalServerError
	}
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}
