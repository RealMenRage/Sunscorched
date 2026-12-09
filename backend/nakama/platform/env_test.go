package platform

import "testing"

func TestRealmCellIDDefault(t *testing.T) {
	t.Setenv(EnvRealmCellID, "")
	if got := RealmCellID(); got != DefaultRealmCellID {
		t.Fatalf("RealmCellID() = %q, want %q", got, DefaultRealmCellID)
	}
}

func TestRealmCellIDFromEnv(t *testing.T) {
	t.Setenv(EnvRealmCellID, "c02")
	if got := RealmCellID(); got != "c02" {
		t.Fatalf("RealmCellID() = %q, want c02", got)
	}
}

func TestValkeyAddrDefault(t *testing.T) {
	t.Setenv(EnvValkeyAddr, "")
	if got := ValkeyAddr(); got != DefaultValkeyAddr {
		t.Fatalf("ValkeyAddr() = %q, want %q", got, DefaultValkeyAddr)
	}
}

func TestValkeyAddrFromEnv(t *testing.T) {
	t.Setenv(EnvValkeyAddr, "127.0.0.1:6379")
	if got := ValkeyAddr(); got != "127.0.0.1:6379" {
		t.Fatalf("ValkeyAddr() = %q, want 127.0.0.1:6379", got)
	}
}
