package platform

import "testing"

func TestRealmCellID(t *testing.T) {
	tests := []struct {
		name string
		env  string
		want string
	}{
		{name: "default when empty", env: "", want: DefaultRealmCellID},
		{name: "from env", env: "c02", want: "c02"},
		{name: "custom id", env: "realm-west-1", want: "realm-west-1"},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			t.Setenv(EnvRealmCellID, tt.env)
			if got := RealmCellID(); got != tt.want {
				t.Fatalf("RealmCellID() = %q, want %q", got, tt.want)
			}
		})
	}
}

func TestValkeyAddr(t *testing.T) {
	tests := []struct {
		name string
		env  string
		want string
	}{
		{name: "default when empty", env: "", want: DefaultValkeyAddr},
		{name: "localhost", env: "127.0.0.1:6379", want: "127.0.0.1:6379"},
		{name: "custom host", env: "valkey.internal:6380", want: "valkey.internal:6380"},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			t.Setenv(EnvValkeyAddr, tt.env)
			if got := ValkeyAddr(); got != tt.want {
				t.Fatalf("ValkeyAddr() = %q, want %q", got, tt.want)
			}
		})
	}
}

func TestEnvOrConstants(t *testing.T) {
	if EnvRealmCellID != "REALM_CELL_ID" {
		t.Fatalf("EnvRealmCellID = %q", EnvRealmCellID)
	}
	if EnvValkeyAddr != "VALKEY_ADDR" {
		t.Fatalf("EnvValkeyAddr = %q", EnvValkeyAddr)
	}
	if DefaultRealmCellID != "c01" {
		t.Fatalf("DefaultRealmCellID = %q", DefaultRealmCellID)
	}
	if DefaultValkeyAddr != "valkey:6379" {
		t.Fatalf("DefaultValkeyAddr = %q", DefaultValkeyAddr)
	}
}
