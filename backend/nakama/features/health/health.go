package health

import (
	"context"
	"database/sql"
	"encoding/json"
	"time"

	"github.com/heroiclabs/nakama-common/runtime"
)

// RPCID is the client-facing health RPC name.
const RPCID = "rpc_health"

// Response is returned by rpc_health.
type Response struct {
	OK      bool   `json:"ok"`
	CellID  string `json:"cell_id"`
	Version string `json:"version"`
}

// NewRPC builds the health RPC closed over this cell's identity.
func NewRPC(cellID, version string, now func() time.Time) func(context.Context, runtime.Logger, *sql.DB, runtime.NakamaModule, string) (string, error) {
	_ = now // reserved for future heartbeat / uptime fields
	return func(ctx context.Context, logger runtime.Logger, db *sql.DB, nk runtime.NakamaModule, payload string) (string, error) {
		resp := Response{OK: true, CellID: cellID, Version: version}
		out, err := json.Marshal(resp)
		if err != nil {
			return "", err
		}
		return string(out), nil
	}
}
