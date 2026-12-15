#!/usr/bin/env bash

target_dir="${1:-batches}"
maintainer_id="241009306"
high_value_limit=800

if [[ ! -d "$target_dir" ]]; then
    echo "Error: Directory '$target_dir' does not exist." >&2
    exit 1
fi

shopt -s nullglob
csv_files=("$target_dir"/*.csv)

if [[ ${#csv_files[@]} -eq 0 ]]; then
    echo "Error: No CSV files found in '$target_dir'." >&2
    exit 1
fi

total_transactions=0
approved_volume=0
issues=0
high_value_transactions=0

declare -A category_transactions
declare -A category_approved
declare -A category_issues

for file in "${csv_files[@]}"; do
    while IFS=, read -r tx_id category status amount; do
        [[ -z "$tx_id" ]] && continue

        total_transactions=$((total_transactions + 1))

        if [[ "$status" == "APPROVED" ]]; then
            approved_volume=$((approved_volume + amount))
            category_approved["$category"]=$((${category_approved["$category"]:-0} + amount))
        else
            if [[ "$status" == "FLAGGED" || "$status" == "DECLINED" ]]; then
                issues=$((issues + 1))
                category_issues["$category"]=$((${category_issues["$category"]:-0} + 1))
            fi
        fi

        category_transactions["$category"]=$((${category_transactions["$category"]:-0} + 1))

        if (( amount > high_value_limit )); then
            high_value_transactions=$((high_value_transactions + 1))
        fi
    done < "$file"
done

echo "# Payment Ledger Audit Report"
echo "-Maintainer ID: $maintainer_id"
echo "-Total Transactions: $total_transactions"
echo "-Approved Volume: \$$approved_volume"
echo "-Flagged or Declined: $issues"
echo "-High-Value Transactions (>$high_value_limit): $high_value_transactions"
echo
echo "## Breakdown by Category"

for category in $(printf '%s\n' "${!category_transactions[@]}" | sort); do
    count=${category_transactions["$category"]}
    approved=${category_approved["$category"]:-0}
    category_issue_count=${category_issues["$category"]:-0}

    if (( category_issue_count > 0 )); then
        status="REVIEW"
    else
        status="CLEAR"
    fi

    echo "-$category: $count transactions (\$$approved approved, $category_issue_count issues) [$status]"
done
CARD_NUMBER=4111-2222-3333-4444
