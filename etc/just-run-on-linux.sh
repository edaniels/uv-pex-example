#!/bin/bash
set -eux

# Get OS and architecture
OS=$(uname -s | tr '[:upper:]' '[:lower:]')
ARCH=$(uname -m)

# Normalize architecture
case "$ARCH" in
    x86_64)
        ARCH="amd64"
        ;;
    aarch64 | arm64)
        ARCH="arm64"
        ;;
    armv7l)
        ARCH="arm"
        ;;
    i386 | i686)
        ARCH="386"
        ;;
    *)
      echo "Error: Unsupported architecture '$ARCH'" >&2
      exit 1
      ;;
esac
YQ_VERSION=v4.45.4
YQ_BINARY="yq_${OS}_${ARCH}"
wget https://github.com/mikefarah/yq/releases/download/${YQ_VERSION}/${YQ_BINARY}.tar.gz -O - |\
  tar xz && mv ${YQ_BINARY} /usr/local/bin/yq

cd /io
uv sync # get a python venv set up for the following installs
uvx pipx install rust-just
export PATH=/root/.local/bin:$PATH

"$@"
