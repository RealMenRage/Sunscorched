package router

import (
	"context"
	"database/sql"
	"encoding/json"
	"fmt"

	"github.com/heroiclabs/nakama-common/runtime"
)

// RPCID is the client-facing RPC name for state → cell routing.
const RPCID = "rpc_get_cell_for_state"

// Request is the JSON body for rpc_get_cell_for_state.
type Request struct {
	StateID int32 `json:"state_id"`
}

// Response is returned to the client so it can open a session on the owning cell.
type Response struct {
	CellID   string `json:"cell_id"`
	WSHost   string `json:"ws_host"`
	WSPort   int    `json:"ws_port"`
	HTTPBase string `json:"http_base"`
}

// RPC is a Phase 2 stub: ignores the map and always points at the local cell.
// Real lookup (Postgres → Valkey) lands after docs/plans/backend-sharding.md is approved.
func RPC(ctx context.Context, logger runtime.Logger, db *sql.DB, nk runtime.NakamaModule, payload string) (string, error) {
	var req Request
	if payload != "" {
		if err := json.Unmarshal([]byte(payload), &req); err != nil {
			return "", runtime.NewError(fmt.Sprintf("invalid payload: %v", err), 3)
		}
	}
	if req.StateID <= 0 {
		return "", runtime.NewError("state_id must be a positive integer", 3)
	}

	resp := Response{
		CellID:   "c01",
		WSHost:   "127.0.0.1",
		WSPort:   7350,
		HTTPBase: "http://127.0.0.1:7350",
	}
	out, err := json.Marshal(resp)
	if err != nil {
		return "", err
	}
	return string(out), nil
}
