#!/usr/bin/env bash

failures=0

pass() {
    echo "[PASS] $1"
}

fail() {
    echo "[FAIL] $1"
    failures=$((failures + 1))
}

echo "=== Phase 1: Project Structure ==="

for dir in batches scripts tests/sample_batches; do
    if [[ -d "$dir" ]]; then
        pass "Directory exists: $dir"
    else
        fail "Missing directory: $dir"
    fi
done

if [[ -f tests/expected_output.txt ]]; then
    pass "Expected output file exists"
else
    fail "Missing tests/expected_output.txt"
fi

echo
echo "=== Phase 2: Script Validation ==="

for script in scripts/generate_ledger.sh; do
    if [[ -f "$script" ]]; then
        pass "Script exists: $script"
    else
        fail "Missing script: $script"
        continue
    fi

    first_line=$(head -n 1 "$script")
    if [[ "$first_line" == "#!/usr/bin/env bash" || "$first_line" == "#!/bin/bash" ]]; then
        pass "Valid shebang: $script"
    else
        fail "Invalid shebang: $script"
    fi

    if [[ -x "$script" ]]; then
        pass "Executable: $script"
    else
        fail "Not executable: $script"
    fi

    if bash -n "$script"; then
        pass "Bash syntax valid: $script"
    else
        fail "Bash syntax error: $script"
    fi
done

echo
echo "=== Phase 3: Secret Scan ==="

if grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/; then
    fail "Potential secret detected"
else
    pass "No hardcoded secrets detected"
fi

echo
echo "=== Phase 4: CSV Schema Validation ==="

shopt -s nullglob
csv_files=(batches/*.csv)

if [[ ${#csv_files[@]} -eq 0 ]]; then
    fail "No CSV files found in batches/"
else
    for file in "${csv_files[@]}"; do
        if [[ ! -s "$file" ]]; then
            fail "Empty CSV file: $file"
            continue
        fi

        file_valid=true

        while IFS=, read -r tx_id category status amount extra || [[ -n "$tx_id$category$status$amount$extra" ]]; do
            if [[ -z "$tx_id" || -z "$category" || -n "$extra" ]]; then
                file_valid=false
                break
            fi

            if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
                file_valid=false
                break
            fi

            if [[ ! "$amount" =~ ^[0-9]+$ ]]; then
                file_valid=false
                break
            fi
        done < "$file"

        if [[ "$file_valid" == true ]]; then
            pass "CSV schema valid: $file"
        else
            fail "Invalid CSV row in: $file"
        fi
    done
fi

echo
echo "=== Phase 5: Functional Test ==="

if diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
    pass "Generated report matches expected output"
else
    fail "Generated report does not match expected output"
fi

echo
if [[ "$failures" -eq 0 ]]; then
    echo "RESULT: ALL CHECKS PASSED!"
    exit 0
else
    echo "RESULT: $failures CHECK(S) FAILED!" >&2
    exit 1
fi
