#!/usr/bin/env bash
# Create the password files the controller reads, in ./secrets (git-ignored).
# Safe to re-run: it never overwrites an existing value.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
mkdir -p secrets
# 0711, not 0700: the controller container runs as uid 1000 and must be able to traverse this
# directory to open the files by name. Other local users can read a file if they know its name:
# on a shared host keep it 0700 and chown it to uid 1000 instead.
chmod 711 secrets
random_secret() { printf '%s' "$(openssl rand -base64 36 | tr -d '/+=\n' | cut -c1-32)"; }
for name in jenkins_admin_password gitops_bot_password build_runner_password; do
  [ -s "secrets/$name" ] || { random_secret > "secrets/$name"; echo "created secrets/$name"; }
done
# May be empty (a public fork) but the file must exist, or Docker creates a
# DIRECTORY of that name when it bind-mounts it. For a private fork, put a
# read-only token in it.
[ -e secrets/gitops_token ] || { : > secrets/gitops_token; echo "created secrets/gitops_token (empty)"; }
chmod 644 secrets/*
echo "admin password: secrets/jenkins_admin_password"
