#!/usr/bin/env bash
# run_tests.sh — Test runner for yoke
set -euo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

VERBOSE=0
PATTERN="test_*.sh"
TOTAL_PASSED=0
TOTAL_FAILED=0
TOTAL_FILES=0
FAILED_FILES=()

# Parse arguments
while [[ $# -gt 0 ]]; do
  case "${1}" in
    --verbose|-v) VERBOSE=1; shift ;;
    *) PATTERN="${1}"; shift ;;
  esac
done

export VERBOSE

echo "Running yoke tests..."
echo ""

# Find and run test files
for test_file in "${TESTS_DIR}"/${PATTERN}; do
  if [[ ! -f "${test_file}" ]]; then
    continue
  fi

  (( TOTAL_FILES++ )) || true
  file_name="$(basename "${test_file}")"
  echo "--- ${file_name} ---"

  if bash "${test_file}"; then
    : # file passed
  else
    FAILED_FILES+=("${file_name}")
  fi
  echo ""
done

# Summary
echo "=============================="
echo "Test files run: ${TOTAL_FILES}"
if [[ ${#FAILED_FILES[@]} -gt 0 ]]; then
  echo "Failed files:"
  for f in "${FAILED_FILES[@]}"; do
    echo "  - ${f}"
  done
  echo ""
  echo "TESTS FAILED"
  exit 1
else
  echo "ALL TESTS PASSED"
  exit 0
fi
