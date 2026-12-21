#!/bin/sh
# Builds the identity-export helper and links masg into ~/.local/bin.
set -eu
cd "$(dirname "$0")"
[ "$(uname)" = Darwin ] || { echo "masg only runs on macOS" >&2; exit 1; }
command -v swiftc >/dev/null || { echo "swiftc not found; install Xcode first" >&2; exit 1; }
mkdir -p libexec "$HOME/.local/bin"
swiftc -O src/export-identity.swift -o libexec/masg-export-identity
ln -sf "$PWD/masg" "$HOME/.local/bin/masg"
echo "installed masg -> $HOME/.local/bin/masg"
case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) echo "note: $HOME/.local/bin is not in your PATH; add it to run masg by name" ;;
esac
