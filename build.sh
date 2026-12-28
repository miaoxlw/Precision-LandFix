#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
compiler=$(realpath "${1:?Usage: bash build.sh /path/to/spcomp64}")
include_dir="$(dirname "$compiler")/include"
source="$root/addons/sourcemod/scripting/precision_landfix.sp"
out_dir="$root/addons/sourcemod/plugins/disabled"
out="$out_dir/precision_landfix.smx"

[[ -x "$compiler" ]] || { echo "Compiler is not executable: $compiler" >&2; exit 1; }
[[ -d "$include_dir" ]] || { echo "Missing compiler include directory: $include_dir" >&2; exit 1; }
for inc in sourcemod.inc sdktools.inc dhooks.inc profiler.inc; do
    [[ -f "$include_dir/$inc" ]] || { echo "Missing required include: $include_dir/$inc" >&2; exit 1; }
done
mkdir -p "$out_dir"
tmp=$(mktemp "$out_dir/.precision_landfix.smx.XXXXXX")
trap 'rm -f "$tmp"' EXIT
"$compiler" "$source" -i "$include_dir" -o "$tmp"
[[ -s "$tmp" ]] || { echo "Compiler did not produce a non-empty SMX" >&2; exit 1; }
mv -f "$tmp" "$out"
trap - EXIT
echo "Built: $out"
