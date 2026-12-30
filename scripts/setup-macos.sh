#!/bin/bash
# Install the project-pinned compiler locally. Never run a downloaded installer.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $(uname -s) != Darwin || $(uname -m) != arm64 ]]; then
    echo "This compiler archive is for Apple Silicon Macs. See Blood's platform guide." >&2
    exit 2
fi
xcrun --find clang >/dev/null || { echo "Install Xcode Command Line Tools first" >&2; exit 2; }
if [[ -L .local || -L .local/toolchain || -e .local/toolchain ]]; then
    echo "Leaving .local/toolchain untouched. Use an existing Blood 0.0.27 or move it aside." >&2
    exit 2
fi
mkdir -p .local
work=$(mktemp -d "$PWD/.local/setup.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
url=https://github.com/anomalyco/blood/releases/download/v0.0.27/blood-0.0.27-macos-arm64.tar.gz
sha256=cc95dee3f8a31e936fe7514a99278d6b0498cbb72079a117b37cb08515e1ce2a
(
    cd "$work"
    curl --fail --location --show-error --silent --proto '=https' --proto-redir '=https' \
        "$url" -o blood.tar.gz
    echo "$sha256  blood.tar.gz" | shasum -a 256 -c -
    mkdir toolchain
    tar -xzf blood.tar.gz -C toolchain
)
mv "$work/toolchain" .local/toolchain
echo 'Installed Blood 0.0.27 here. From the repository root, run'
echo '  export PATH="$PWD/.local/toolchain:$PATH"'
echo '  blood pkg fetch'
