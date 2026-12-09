package router

import (
	"encoding/json"
	"testing"
)

func TestRequestDecode(t *testing.T) {
	var req Request
	if err := json.Unmarshal([]byte(`{"state_id":42}`), &req); err != nil {
		t.Fatal(err)
	}
	if req.StateID != 42 {
		t.Fatalf("StateID = %d, want 42", req.StateID)
	}
}

func TestResponseEncode(t *testing.T) {
	resp := Response{CellID: "c01", WSHost: "127.0.0.1", WSPort: 7350, HTTPBase: "http://127.0.0.1:7350"}
	b, err := json.Marshal(resp)
	if err != nil {
		t.Fatal(err)
	}
	var got map[string]any
	if err := json.Unmarshal(b, &got); err != nil {
		t.Fatal(err)
	}
	if got["cell_id"] != "c01" {
		t.Fatalf("cell_id = %v", got["cell_id"])
	}
}
