#!/usr/bin/env bash
# Copyright (C) 2026 Azmathulla Shaik (@BangerSoul)
# SPDX-License-Identifier: Apache-2.0
set -euo pipefail
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export RECOVERY_VARIANT=orangefox
exec bash "$script_dir/build-common.sh" "$@"
