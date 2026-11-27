#!/usr/bin/bash
# ==============================================================================
# modules/db_ops.sh - Database Management Operations
# ==============================================================================

# Ensure DB_ROOT is set
DB_ROOT="${DB_ROOT:-databases}"

# 1. Create Database
create_database() {
    print_subheader "Create New Database"
    print_info "A database name must start with a letter and contain only letters, numbers, and underscores."

    while true; do
        if ! prompt_guided_name "Enter database name" 1; then
            return 0
        fi

        local db_name="$PROMPTED_NAME"
        local db_path="$DB_ROOT/$db_name"

        if [[ -d "$db_path" ]]; then
            print_error "Database '$db_name' already exists!"
            print_hint "Please choose a different name, or connect to the existing database."
            echo ""
            continue
        fi

        if mkdir -p "$db_path"; then
            print_success "Database '$db_name' created successfully at '$db_path'."
            break
        else
            print_error "Failed to create directory for database '$db_name'. Check permissions."
            break
        fi
    done

    pause_for_user
}

# 2. List Databases
list_databases() {
    print_subheader "Available Databases"

    mkdir -p "$DB_ROOT"
    local db_dirs=()

    # Find directories under DB_ROOT
    for dir in "$DB_ROOT"/*; do
        if [[ -d "$dir" ]]; then
            db_dirs+=("$(basename "$dir")")
        fi
    done

    if [[ ${#db_dirs[@]} -eq 0 ]]; then
        print_warning "No databases found in '$DB_ROOT/'."
        print_hint "Select '1) Create Database' from the main menu to get started."
        pause_for_user
        return 0
    fi

    # Prepare temporary file for ASCII table rendering
    local temp_summary
    temp_summary=$(mktemp)

    for db in "${db_dirs[@]}"; do
        local table_count=0
        for tbl in "$DB_ROOT/$db"/*.schema; do
            if [[ -f "$tbl" ]]; then
                ((table_count++))
            fi
        done
        echo "$db:$table_count tables:Active" >> "$temp_summary"
    done

    render_ascii_table "Database Name:Tables Count:Status" "$temp_summary" "Databases Catalog"
    rm -f "$temp_summary"

    pause_for_user
}


# Helper to get all database names into an array
get_all_databases() {
    ALL_DATABASES=()
    for dir in "$DB_ROOT"/*; do
        if [[ -d "$dir" ]]; then
            ALL_DATABASES+=("$(basename "$dir")")
        fi
    done
}







