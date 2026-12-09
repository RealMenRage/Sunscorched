package health

import (
	"context"
	"encoding/json"
	"testing"
	"time"
)

func TestHealthRPCPayload(t *testing.T) {
	rpc := NewRPC("c01", "0.1.0-dev", time.Now)
	out, err := rpc(context.Background(), nil, nil, nil, "{}")
	if err != nil {
		t.Fatal(err)
	}
	var resp Response
	if err := json.Unmarshal([]byte(out), &resp); err != nil {
		t.Fatal(err)
	}
	if !resp.OK || resp.CellID != "c01" || resp.Version != "0.1.0-dev" {
		t.Fatalf("unexpected response: %+v", resp)
	}
}
