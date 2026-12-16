#!/usr/bin/env bash
set -euo pipefail

usage="Usage: $0 [--dry-run]"
dry_run=false
for option in "$@"; do
    case "$option" in
        --dry-run) dry_run=true ;;
        -h|--help) printf '%s\n' "$usage"; exit 0 ;;
        *) printf '%s\n' "$usage" >&2; exit 2 ;;
    esac
done
repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source_dir=$repo_dir/home
target_dir=${HOME:?Set HOME to the installation directory}
backup_parent=$target_dir
backup_dir=
temporary_file=
trap 'if [[ -n $temporary_file ]]; then rm -f -- "$temporary_file"; fi' EXIT

while IFS= read -r -d '' source; do
    relative=${source#"$source_dir/"}
    target=$target_dir/$relative

    if [[ -L $source && -L $target ]]; then
        if [[ $(readlink -- "$source") == "$(readlink -- "$target")" ]]; then
            continue
        fi
    elif [[ ! -L $source && ! -L $target && -f $target && $source -ef $target ]]; then
        continue
    elif [[ ! -L $source && ! -L $target && -f $target ]] &&
         cmp -s -- "$source" "$target" &&
         [[ $(stat -c '%a' -- "$source") == "$(stat -c '%a' -- "$target")" ]]; then
        continue
    fi

    if [[ -d $target && ! -L $target ]]; then
        printf 'Cannot install over a directory: %s\n' "$target" >&2
        exit 1
    fi

    if [[ -e $target || -L $target ]]; then
        if $dry_run; then
            printf 'Would back up %s\n' "$target"
        else
            if [[ -z $backup_dir ]]; then
                mkdir -p -- "$backup_parent"
                backup_dir=$(mktemp -d -- "$backup_parent/.dotfiles-backup.XXXXXXXX")
                printf 'Backups: %s\n' "$backup_dir"
            fi
            mkdir -p -- "$(dirname -- "$backup_dir/$relative")"
            cp -aT -- "$target" "$backup_dir/$relative"
        fi
    fi

    if $dry_run; then
        printf 'Would install %s\n' "$target"
        continue
    fi

    parent=${target%/*}
    mkdir -p -- "$parent"
    temporary_file=$(mktemp -- "$parent/.dotfiles-install.XXXXXXXX")
    cp -aT --no-preserve=ownership -- "$source" "$temporary_file"
    mv -fT -- "$temporary_file" "$target"
    temporary_file=
    printf 'Installed %s\n' "$target"
done < <(find "$source_dir" \( -type f -o -type l \) -print0 | sort -z)
