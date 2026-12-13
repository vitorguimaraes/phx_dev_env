#!/bin/bash
# Checks that Dockerfile.dev and the CI (.github/workflows/ci.yml) use the image of the builder
# stage of the production Dockerfile, so development, the CI and production run the same Elixir,
# OTP and Debian. With --print, only prints that image.
set -e
cd "$(dirname "$0")/.."

# BUILDER_IMAGE with the ELIXIR_VERSION, OTP_VERSION and DEBIAN_VERSION args expanded
builder=$(sed -nE 's/^ARG BUILDER_IMAGE="?([^"]+)"?$/\1/p' Dockerfile)
for var in ELIXIR_VERSION OTP_VERSION DEBIAN_VERSION; do
    value=$(sed -nE "s/^ARG $var=\"?([^\"]+)\"?$/\1/p" Dockerfile)
    builder=${builder//"\${$var}"/$value}
done
if [[ -z "$builder" || "$builder" == *'$'* ]]; then
    echo "Could not read the builder image (ARG BUILDER_IMAGE) from Dockerfile." >&2
    exit 1
fi

if [[ "${1:-}" == --print ]]; then
    echo "$builder"
    exit 0
fi

status=0
if ! grep -qxF "FROM $builder" Dockerfile.dev; then
    echo "Dockerfile.dev: use FROM $builder" >&2
    status=1
fi
if ! sed -nE 's/^ *container: *//p' .github/workflows/ci.yml | grep -qxF "$builder"; then
    echo ".github/workflows/ci.yml: use container: $builder" >&2
    status=1
fi
if ((status == 0)); then
    echo "Dockerfile, Dockerfile.dev and ci.yml use $builder"
fi
exit $status
