#!/usr/bin/env bash
# ==============================================================================
# modules/table_ops.sh - Table Schema and Lifecycle Operations
# ==============================================================================

# Helper to load all table names in a database
get_all_tables() {
    local db_name="$1"
    ALL_TABLES=()
    local db_path="$DB_ROOT/$db_name"

    if [[ -d "$db_path" ]]; then
        for schema_file in "$db_path"/*.schema; do
            if [[ -f "$schema_file" ]]; then
                local base
                base=$(basename "$schema_file" .schema)
                ALL_TABLES+=("$base")
            fi
        done
    fi
}
