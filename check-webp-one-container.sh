#!/usr/bin/env bash
set -euo pipefail

ACCOUNT="${ACCOUNT:}"
CONTAINER="${CONTAINER:}"
BROKEN_LIST_PATH="${BROKEN_LIST_PATH:-./broken-jpg.txt}"

declare -A BROKEN_SET
declare -A WEBP_SET
declare -a MISSING=()
declare -a IGNORED=()

BROKEN_COUNT=0

if ! command -v az >/dev/null 2>&1; then
  echo "Azure CLI (az) не найден. Установите его и выполните az login." >&2
  exit 1
fi

if [[ -f "$BROKEN_LIST_PATH" ]]; then
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="$(echo "$line" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
    [[ -z "$line" ]] && continue
    [[ "$line" =~ ^# ]] && continue

    key="${line,,}"
    if [[ -z "${BROKEN_SET[$key]:-}" ]]; then
      BROKEN_SET["$key"]=1
      ((BROKEN_COUNT+=1))
    fi
  done < "$BROKEN_LIST_PATH"
fi

echo "Using storage account: $ACCOUNT"
echo "Checking container: $CONTAINER"
echo "Broken list entries: $BROKEN_COUNT"

mapfile -t ALL_NAMES < <(
  az storage blob list \
    --account-name "$ACCOUNT" \
    --container-name "$CONTAINER" \
    --auth-mode login \
    --query "[].name" \
    -o tsv
)

JPG_TOTAL=0
WEBP_TOTAL=0
BROKEN_IGNORED=0
VALID_JPG_TOTAL=0

for name in "${ALL_NAMES[@]}"; do
  lower_name="${name,,}"

  if [[ "$lower_name" =~ \.webp$ ]]; then
    WEBP_SET["$lower_name"]=1
    ((WEBP_TOTAL+=1))
  fi
done

for name in "${ALL_NAMES[@]}"; do
  lower_name="${name,,}"

  if [[ "$lower_name" =~ \.(jpg|jpeg)$ ]]; then
    ((JPG_TOTAL+=1))

    full_key="${CONTAINER,,}/${lower_name}"
    if [[ -n "${BROKEN_SET[$full_key]:-}" ]]; then
      ((BROKEN_IGNORED+=1))
      IGNORED+=("$CONTAINER/$name")
      continue
    fi

    ((VALID_JPG_TOTAL+=1))

    if [[ "$lower_name" =~ \.jpeg$ ]]; then
      expected="${lower_name%.jpeg}.webp"
    else
      expected="${lower_name%.jpg}.webp"
    fi

    if [[ -z "${WEBP_SET[$expected]:-}" ]]; then
      MISSING+=("$CONTAINER/$name")
    fi
  fi
done

echo
echo "JPEG total:       $JPG_TOTAL"
echo "Broken ignored:   $BROKEN_IGNORED"
echo "Valid JPEG total: $VALID_JPG_TOTAL"
echo "WEBP total:       $WEBP_TOTAL"
echo "Missing pairs:    ${#MISSING[@]}"

if (( ${#IGNORED[@]} > 0 )); then
  echo
  echo "Ignored broken examples:"
  printf '  %s\n' "${IGNORED[@]:0:10}"
fi

if (( ${#MISSING[@]} > 0 )); then
  echo
  echo "Missing pair examples:"
  printf '  %s\n' "${MISSING[@]:0:20}"
fi

echo
if (( ${#MISSING[@]} == 0 )); then
  echo "All valid JPG/JPEG blobs have matching WEBP files."
else
  echo "Some valid JPG/JPEG blobs do not have WEBP pairs yet."
fi
