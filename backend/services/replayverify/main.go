package main

import (
	"encoding/json"
	"io"
	"log"
	"net/http"
	"os"
)

func main() {
	addr := listenAddr()
	mux := newMux(DefaultBounds())
	log.Printf("replayverify listening on %s", addr)
	log.Fatal(http.ListenAndServe(addr, mux))
}

func listenAddr() string {
	if p := os.Getenv("PORT"); p != "" {
		return ":" + p
	}
	return ":8085"
}

func newMux(b Bounds) *http.ServeMux {
	mux := http.NewServeMux()
	mux.HandleFunc("/healthz", healthz)
	mux.HandleFunc("/verify", verifyHandler(b))
	return mux
}

func healthz(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet && r.Method != http.MethodHead {
		http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(map[string]any{"ok": true, "service": "replayverify"})
}

func verifyHandler(b Bounds) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodPost {
			http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
			return
		}
		raw, err := io.ReadAll(io.LimitReader(r.Body, 1<<20)) // 1 MiB stub cap
		if err != nil {
			writeVerify(w, http.StatusBadRequest, VerifyResult{
				OK:      false,
				Status:  StatusError,
				Reasons: []string{"failed to read body"},
			})
			return
		}
		result := VerifyReplay(raw, b)
		code := http.StatusOK
		switch result.Status {
		case StatusError:
			code = http.StatusBadRequest
		case StatusRejected:
			code = http.StatusUnprocessableEntity
		}
		writeVerify(w, code, result)
	}
}

func writeVerify(w http.ResponseWriter, code int, result VerifyResult) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(code)
	_ = json.NewEncoder(w).Encode(result)
}
