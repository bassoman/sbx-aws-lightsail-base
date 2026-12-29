#!/usr/bin/env bash
# s3_recent.sh — list, delete, or copy the N most recent objects in an S3 bucket.
#
# Usage:
#   s3_recent.sh list   <bucket> <n> [--prefix <prefix>]
#   s3_recent.sh delete <bucket> <n> [--prefix <prefix>] [--dry-run]
#   s3_recent.sh copy   <bucket> <n> <dest-bucket-or-path> [--prefix <prefix>]
#
# Arguments:
#   list    Print the N most recently modified keys and their last-modified timestamps.
#   delete  Delete the N most recently modified objects. Use --dry-run to preview.
#   copy    Copy the N most recently modified objects to <dest-bucket-or-path>.
#           Destination can be an s3:// URI or a local directory path.
#
#   <bucket>               Source bucket name (without s3:// prefix).
#   <n>                    Number of most-recent objects to operate on.
#   <dest-bucket-or-path>  (copy only) s3://dest-bucket[/prefix] or ./local/dir.
#
# Options:
#   --prefix <prefix>   Limit the object search to keys beginning with <prefix>.
#   --dry-run           (delete only) Print what would be deleted without deleting.
#
# Environment:
#   Standard AWS credential env vars (AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY,
#   AWS_DEFAULT_REGION, AWS_PROFILE, etc.) are passed through to the AWS CLI.
#
# Examples:
#   s3_recent.sh list   my-bucket 10
#   s3_recent.sh list   my-bucket 5  --prefix logs/2024/
#   s3_recent.sh delete my-bucket 3  --dry-run
#   s3_recent.sh copy   my-bucket 10 s3://backup-bucket/archive/
#   s3_recent.sh copy   my-bucket 10 ./local-backup/

set -euo pipefail

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

usage() {
    sed -n '3,/^set -/{ /^set -/d; s/^# \{0,1\}//; p }' "$0"
    exit 1
}

die() { echo "ERROR: $*" >&2; exit 1; }

require_cmd() {
    command -v "$1" >/dev/null 2>&1 || die "'$1' is not installed or not in PATH."
}

# Fetch the N most recent keys, one per line, sorted newest-first.
# Outputs: <LastModified>\t<Key>
get_recent_objects() {
    local bucket="$1" n="$2" prefix="$3"

    local list_args=(s3api list-objects-v2 --bucket "$bucket")
    [[ -n "$prefix" ]] && list_args+=(--prefix "$prefix")

    # Page through all objects, sort by LastModified descending, take top N.
    aws "${list_args[@]}" \
        --query 'Contents[*].{Key:Key,LastModified:LastModified}' \
        --output json \
    | jq -r \
        --argjson n "$n" \
        'sort_by(.LastModified) | reverse | .[:$n] | .[] | "\(.LastModified)\t\(.Key)"'
}

# ---------------------------------------------------------------------------
# Argument parsing
# ---------------------------------------------------------------------------

[[ $# -lt 1 ]] && usage

COMMAND="$1"; shift

case "$COMMAND" in
    list|delete|copy) ;;
    -h|--help) usage ;;
    *) die "Unknown command '$COMMAND'. Expected list, delete, or copy." ;;
esac

[[ $# -lt 2 ]] && die "Expected at least: <bucket> <n>"

BUCKET="$1"; shift
N="$1";      shift

# Validate N is a positive integer.
[[ "$N" =~ ^[1-9][0-9]*$ ]] || die "<n> must be a positive integer, got: $N"

DEST=""
if [[ "$COMMAND" == "copy" ]]; then
    [[ $# -lt 1 ]] && die "'copy' requires a destination argument."
    DEST="$1"; shift
fi

PREFIX=""
DRY_RUN=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --prefix)
            [[ $# -lt 2 ]] && die "--prefix requires a value."
            PREFIX="$2"; shift 2 ;;
        --dry-run)
            DRY_RUN=true; shift ;;
        *)
            die "Unknown option: $1" ;;
    esac
done

# ---------------------------------------------------------------------------
# Pre-flight checks
# ---------------------------------------------------------------------------

require_cmd aws
require_cmd jq

# ---------------------------------------------------------------------------
# Execute
# ---------------------------------------------------------------------------

echo "Fetching the $N most recent objects in s3://$BUCKET${PREFIX:+/$PREFIX} ..."
mapfile -t OBJECTS < <(get_recent_objects "$BUCKET" "$N" "$PREFIX")

if [[ ${#OBJECTS[@]} -eq 0 ]]; then
    echo "No objects found."
    exit 0
fi

case "$COMMAND" in

    # -----------------------------------------------------------------------
    list)
        printf "%-30s  %s\n" "LastModified" "Key"
        printf "%-30s  %s\n" "------------------------------" "---"
        for entry in "${OBJECTS[@]}"; do
            ts="${entry%%$'\t'*}"
            key="${entry#*$'\t'}"
            printf "%-30s  %s\n" "$ts" "$key"
        done
        echo ""
        echo "Total: ${#OBJECTS[@]} object(s)."
        ;;

    # -----------------------------------------------------------------------
    delete)
        if $DRY_RUN; then
            echo "[DRY RUN] Would delete ${#OBJECTS[@]} object(s):"
        else
            echo "Deleting ${#OBJECTS[@]} object(s) from s3://$BUCKET ..."
        fi

        for entry in "${OBJECTS[@]}"; do
            key="${entry#*$'\t'}"
            if $DRY_RUN; then
                echo "  [dry-run] s3://$BUCKET/$key"
            else
                echo "  Deleting s3://$BUCKET/$key"
                aws s3 rm "s3://$BUCKET/$key"
            fi
        done

        $DRY_RUN && echo "[DRY RUN] No objects were deleted."
        ;;

    # -----------------------------------------------------------------------
    copy)
        # Determine whether destination is S3 or local.
        if [[ "$DEST" == s3://* ]]; then
            DEST_IS_S3=true
            # Normalise: strip trailing slash, we'll append the key ourselves.
            DEST="${DEST%/}"
        else
            DEST_IS_S3=false
            mkdir -p "$DEST"
        fi

        echo "Copying ${#OBJECTS[@]} object(s) to $DEST ..."

        for entry in "${OBJECTS[@]}"; do
            key="${entry#*$'\t'}"
            if $DEST_IS_S3; then
                dest_uri="$DEST/$key"
                echo "  s3://$BUCKET/$key  →  $dest_uri"
                aws s3 cp "s3://$BUCKET/$key" "$dest_uri"
            else
                # Reproduce the key's directory structure under DEST.
                dest_path="$DEST/$key"
                mkdir -p "$(dirname "$dest_path")"
                echo "  s3://$BUCKET/$key  →  $dest_path"
                aws s3 cp "s3://$BUCKET/$key" "$dest_path"
            fi
        done

        echo "Done."
        ;;
esac
