package platform

import "os"

const (
	EnvRealmCellID = "REALM_CELL_ID"
	EnvValkeyAddr  = "VALKEY_ADDR"

	DefaultRealmCellID = "c01"
	DefaultValkeyAddr  = "valkey:6379"
)

// RealmCellID returns this process's realm cell id from the environment.
func RealmCellID() string {
	return envOr(EnvRealmCellID, DefaultRealmCellID)
}

// ValkeyAddr returns the Valkey host:port used for cellmap and cross-cell pub/sub.
func ValkeyAddr() string {
	return envOr(EnvValkeyAddr, DefaultValkeyAddr)
}

func envOr(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}
