#!/usr/bin/env bash
set -euo pipefail

compiler="${1:-g++}"
source_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/src"
work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT

main_body() {
	awk '/^main:/{found=1} found; /\.cfi_endproc/{if(found)exit}' "$1" | sed -E 's/(LF[BE]|Lfunc_(begin|end))[0-9]+/\1/'
}

result=0
for level in O1 O2 O3; do
	"$compiler" -std=c++23 "-$level" -DCAFBERIHT_WIDTH=10 -S "$source_dir/cafberiht_example.cpp" -o "$work_dir/example.s"
	"$compiler" -std=c++23 "-$level" -S "$source_dir/baseline.cpp" -o "$work_dir/baseline.s"
	main_body "$work_dir/example.s" > "$work_dir/example.main"
	main_body "$work_dir/baseline.s" > "$work_dir/baseline.main"
	if [[ -s "$work_dir/example.main" ]] && diff "$work_dir/example.main" "$work_dir/baseline.main"; then
		echo "-$level: identical"
	else
		echo "-$level: different"
		result=1
	fi
done
exit "$result"
