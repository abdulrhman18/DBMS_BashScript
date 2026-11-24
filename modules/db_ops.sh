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

