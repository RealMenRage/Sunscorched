#!/usr/bin/env bash
# Build the Sunscorch Nakama Go runtime plugin into backend/nakama/modules/sunscorch.so
#
# Preferred path (Linux/amd64, matches heroiclabs/nakama:3.42.0 exactly):
#   docker run heroiclabs/nakama-pluginbuilder:3.42.0 …
#
# Local fallback (GOTOOLCHAIN=auto -buildmode=plugin) often produces a .so that
# Nakama rejects with "plugin was built with a different version of package
# internal/goarch" even when `go version` matches. Use the Docker builder.
#
# If plugin mode is unavailable (Windows host, no Docker): unit tests still work:
#   cd backend/nakama && GOTOOLCHAIN=auto go test ./...
# Custom Nakama images that compile RPCs into the binary are out of scope here.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MOD_DIR="${ROOT}/backend/nakama"
OUT_DIR="${MOD_DIR}/modules"
OUT_SO="${OUT_DIR}/sunscorch.so"
NAKAMA_VERSION="${NAKAMA_VERSION:-3.42.0}"
PLUGINBUILDER_IMAGE="${PLUGINBUILDER_IMAGE:-heroiclabs/nakama-pluginbuilder:${NAKAMA_VERSION}}"
USE_DOCKER="${USE_DOCKER:-auto}" # auto | 1 | 0

mkdir -p "${OUT_DIR}"

have_docker() {
  command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1
}

build_with_docker() {
  echo "building via ${PLUGINBUILDER_IMAGE}"
  docker pull "${PLUGINBUILDER_IMAGE}" >/dev/null
  # ENTRYPOINT is `go`; pass build args after the image name.
  docker run --rm \
    -v "${MOD_DIR}:/backend" \
    -w /backend \
    -e CGO_ENABLED=1 \
    -e GOTOOLCHAIN=local \
    "${PLUGINBUILDER_IMAGE}" \
    build -trimpath -buildmode=plugin -o /backend/modules/sunscorch.so .
}

build_local() {
  export GOTOOLCHAIN="${GOTOOLCHAIN:-auto}"
  export CGO_ENABLED="${CGO_ENABLED:-1}"
  echo "WARNING: local plugin build may not load into heroiclabs/nakama:${NAKAMA_VERSION}" >&2
  echo "go: $(cd "${MOD_DIR}" && go env GOVERSION GOOS GOARCH)"
  (cd "${MOD_DIR}" && go build -trimpath -buildmode=plugin -o "${OUT_SO}" .)
}

case "${USE_DOCKER}" in
  1|true|yes)
    build_with_docker
    ;;
  0|false|no)
    build_local
    ;;
  auto)
    if have_docker; then
      build_with_docker
    else
      echo "docker unavailable; falling back to local go build" >&2
      build_local
    fi
    ;;
  *)
    echo "USE_DOCKER must be auto|1|0, got: ${USE_DOCKER}" >&2
    exit 2
    ;;
esac

if [[ ! -f "${OUT_SO}" ]]; then
  cat <<'EOF' >&2

ERROR: sunscorch.so was not produced.

Alternative paths:
  1. USE_DOCKER=1 ./scripts/backend/build_nakama_plugin.sh
     (requires Docker + heroiclabs/nakama-pluginbuilder matching Nakama tag)
  2. Unit tests without a plugin:
       cd backend/nakama && GOTOOLCHAIN=auto go test ./...
  3. Shared-object note: Nakama's Go runtime only loads -buildmode=plugin
     .so files built with the exact same Go toolchain as the server binary.
     A plain `go build -buildmode=c-shared` object will not register InitModule.

EOF
  exit 1
fi

file "${OUT_SO}"
ls -lh "${OUT_SO}"
echo "ok: ${OUT_SO} (mount at /nakama/data/modules via docker-compose)"
