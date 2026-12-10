package main

import (
	"context"
	"database/sql"
	"time"

	"github.com/RealMenRage/Sunscorched/backend/nakama/features/accounts"
	"github.com/RealMenRage/Sunscorched/backend/nakama/features/health"
	"github.com/RealMenRage/Sunscorched/backend/nakama/features/router"
	"github.com/RealMenRage/Sunscorched/backend/nakama/platform"
	"github.com/heroiclabs/nakama-common/runtime"
)

const moduleVersion = "0.1.0-dev"

// InitModule is the Nakama Go runtime entrypoint. Every realm cell loads this shared object.
func InitModule(ctx context.Context, logger runtime.Logger, db *sql.DB, nk runtime.NakamaModule, initializer runtime.Initializer) error {
	cellID := platform.RealmCellID()
	logger.Info("sunscorch module init cell=%s version=%s valkey=%s", cellID, moduleVersion, platform.ValkeyAddr())

	if err := initializer.RegisterRpc(router.RPCID, router.RPC); err != nil {
		return err
	}
	if err := initializer.RegisterRpc(health.RPCID, health.NewRPC(cellID, moduleVersion, time.Now)); err != nil {
		return err
	}
	if err := initializer.RegisterRpc(accounts.RPCIDBootstrapGuest, accounts.NewBootstrapGuestRPC(time.Now)); err != nil {
		return err
	}

	logger.Info("registered rpcs: %s, %s, %s", router.RPCID, health.RPCID, accounts.RPCIDBootstrapGuest)
	return nil
}
