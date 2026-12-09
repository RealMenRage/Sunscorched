package main

import (
	"encoding/json"
	"log"
	"net/http"
	"os"
)

func main() {
	addr := listenAddr()
	mux := http.NewServeMux()
	mux.HandleFunc("/healthz", healthz)
	log.Printf("replayverify listening on %s", addr)
	log.Fatal(http.ListenAndServe(addr, mux))
}

func listenAddr() string {
	if p := os.Getenv("PORT"); p != "" {
		return ":" + p
	}
	return ":8085"
}

func healthz(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(map[string]any{"ok": true, "service": "replayverify"})
}
