package router

import (
	"context"
	"encoding/json"
	"strings"
	"testing"
)

func TestRequestDecode(t *testing.T) {
	tests := []struct {
		name    string
		payload string
		want    int32
		wantErr bool
	}{
		{name: "positive", payload: `{"state_id":42}`, want: 42},
		{name: "zero", payload: `{"state_id":0}`, want: 0},
		{name: "negative", payload: `{"state_id":-1}`, want: -1},
		{name: "missing field", payload: `{}`, want: 0},
		{name: "invalid json", payload: `{`, wantErr: true},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			var req Request
			err := json.Unmarshal([]byte(tt.payload), &req)
			if tt.wantErr {
				if err == nil {
					t.Fatal("expected decode error")
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			if req.StateID != tt.want {
				t.Fatalf("StateID = %d, want %d", req.StateID, tt.want)
			}
		})
	}
}

func TestResponseEncode(t *testing.T) {
	tests := []struct {
		name string
		resp Response
		want map[string]any
	}{
		{
			name: "local stub",
			resp: Response{CellID: "c01", WSHost: "127.0.0.1", WSPort: 7350, HTTPBase: "http://127.0.0.1:7350"},
			want: map[string]any{"cell_id": "c01", "ws_host": "127.0.0.1", "ws_port": float64(7350), "http_base": "http://127.0.0.1:7350"},
		},
		{
			name: "other cell shape",
			resp: Response{CellID: "c99", WSHost: "cell99.example", WSPort: 8443, HTTPBase: "https://cell99.example"},
			want: map[string]any{"cell_id": "c99", "ws_host": "cell99.example", "ws_port": float64(8443), "http_base": "https://cell99.example"},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			b, err := json.Marshal(tt.resp)
			if err != nil {
				t.Fatal(err)
			}
			var got map[string]any
			if err := json.Unmarshal(b, &got); err != nil {
				t.Fatal(err)
			}
			for k, v := range tt.want {
				if got[k] != v {
					t.Fatalf("%s = %v (%T), want %v (%T)", k, got[k], got[k], v, v)
				}
			}
		})
	}
}

func TestRPC(t *testing.T) {
	tests := []struct {
		name       string
		payload    string
		wantErr    string
		wantCellID string
	}{
		{name: "valid state", payload: `{"state_id":1}`, wantCellID: "c01"},
		{name: "large state", payload: `{"state_id":9999}`, wantCellID: "c01"},
		{name: "empty payload", payload: "", wantErr: "state_id must be a positive integer"},
		{name: "zero state", payload: `{"state_id":0}`, wantErr: "state_id must be a positive integer"},
		{name: "negative state", payload: `{"state_id":-3}`, wantErr: "state_id must be a positive integer"},
		{name: "invalid json", payload: `{nope`, wantErr: "invalid payload"},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			out, err := RPC(context.Background(), nil, nil, nil, tt.payload)
			if tt.wantErr != "" {
				if err == nil {
					t.Fatalf("expected error containing %q, got nil (out=%s)", tt.wantErr, out)
				}
				if !strings.Contains(err.Error(), tt.wantErr) {
					t.Fatalf("error = %q, want substring %q", err.Error(), tt.wantErr)
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			var resp Response
			if err := json.Unmarshal([]byte(out), &resp); err != nil {
				t.Fatal(err)
			}
			if resp.CellID != tt.wantCellID {
				t.Fatalf("CellID = %q, want %q", resp.CellID, tt.wantCellID)
			}
			if resp.WSHost != "127.0.0.1" || resp.WSPort != 7350 || resp.HTTPBase != "http://127.0.0.1:7350" {
				t.Fatalf("unexpected stub endpoints: %+v", resp)
			}
		})
	}
}

func TestRPCID(t *testing.T) {
	if RPCID != "rpc_get_cell_for_state" {
		t.Fatalf("RPCID = %q, want rpc_get_cell_for_state", RPCID)
	}
}
