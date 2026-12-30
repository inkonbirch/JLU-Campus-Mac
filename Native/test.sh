#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
opts=()
if [[ "$(uname -s)" == Linux ]]; then opts+=(-use-ld=lld); fi
swiftc "${opts[@]}" Native/Recovery.swift Native/Tests/Policy.swift -o "$tmp/policy"
"$tmp/policy"
"${CXX:-c++}" -std=c++17 -pthread -I. Native/Core/Session.cpp Native/Tests/Session.cpp \
    encrypt/{md4,md5,sha1}.cpp -o "$tmp/session"
"$tmp/session"
