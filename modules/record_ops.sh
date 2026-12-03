#!/usr/bin/env bash
# ==============================================================================
# modules/record_ops.sh - Data Manipulation Operations (CRUD)
# ==============================================================================

# Helper to prompt user to choose a table from the current database
# Arguments:
#   $1 - Database name
# Returns:
#   Sets global variable `SELECTED_TABLE`
#   Returns 0 on success, 1 on cancel or no tables
choose_table() {
    local db_name="$1"
    local db_path="$DB_ROOT/$db_name"

    get_all_tables "$db_name"
    if [[ ${#ALL_TABLES[@]} -eq 0 ]]; then
        print_warning "No tables exist in database '$db_name'. Please create a table first."
        SELECTED_TABLE=""
        return 1
    fi

    echo -e "Available Tables:"
    local idx=1
    for tbl in "${ALL_TABLES[@]}"; do
        echo -e "  ${idx}) $tbl"
        ((idx++))
    done
    echo ""

    while true; do
        print_prompt "Select table by number or name (or 'q' to cancel):"
        read -r choice
        choice="$(echo "$choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        if [[ "$choice" == "q" || "$choice" == "Q" || "$choice" == "cancel" ]]; then
            SELECTED_TABLE=""
            return 1
        fi

        if validate_integer "$choice" && (( choice >= 1 && choice <= ${#ALL_TABLES[@]} )); then
            SELECTED_TABLE="${ALL_TABLES[$((choice - 1))]}"
            return 0
        elif [[ -f "$db_path/$choice.schema" ]]; then
            SELECTED_TABLE="$choice"
            return 0
        else
            print_error "Table '$choice' does not exist."
            print_hint "Please select a number between 1 and ${#ALL_TABLES[@]}."
        fi
    done
}

