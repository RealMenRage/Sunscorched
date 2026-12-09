package health

import (
	"context"
	"encoding/json"
	"testing"
	"time"
)

func TestHealthRPCPayload(t *testing.T) {
	tests := []struct {
		name    string
		cellID  string
		version string
		payload string
	}{
		{name: "default cell", cellID: "c01", version: "0.1.0-dev", payload: "{}"},
		{name: "other cell", cellID: "c02", version: "0.2.0", payload: ""},
		{name: "ignored client body", cellID: "c03", version: "1.0.0", payload: `{"ok":false}`},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			rpc := NewRPC(tt.cellID, tt.version, time.Now)
			out, err := rpc(context.Background(), nil, nil, nil, tt.payload)
			if err != nil {
				t.Fatal(err)
			}
			var resp Response
			if err := json.Unmarshal([]byte(out), &resp); err != nil {
				t.Fatal(err)
			}
			if !resp.OK || resp.CellID != tt.cellID || resp.Version != tt.version {
				t.Fatalf("unexpected response: %+v", resp)
			}
		})
	}
}

func TestRPCID(t *testing.T) {
	if RPCID != "rpc_health" {
		t.Fatalf("RPCID = %q, want rpc_health", RPCID)
	}
}
