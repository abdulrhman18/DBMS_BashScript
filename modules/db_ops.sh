#!/usr/bin/env bash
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

# 3. Connect to Database
connect_database() {
    print_subheader "Connect to Database"

    get_all_databases
    if [[ ${#ALL_DATABASES[@]} -eq 0 ]]; then
        print_warning "No databases exist yet. Please create a database first."
        pause_for_user
        return 0
    fi

    echo -e "Existing Databases:"
    local idx=1
    for db in "${ALL_DATABASES[@]}"; do
        echo -e "  ${idx}) $db"
        ((idx++))
    done
    echo ""

    while true; do
        print_prompt "Enter database name or number to connect (or 'q' to cancel):"
        read -r choice
        choice="$(echo "$choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        if [[ "$choice" == "q" || "$choice" == "Q" || "$choice" == "cancel" ]]; then
            print_info "Connection aborted."
            return 0
        fi

        local selected_db=""

        if [[ "$choice" =~ ^-?0[0-9]+$ ]]; then
            print_error "Please type the number without a leading zero (for example 8, not 08)."
            continue                      # ask the question again
        fi

        # Check if choice is a valid number from the list
        # a number must be 1-9 followed by digits (no leading zero) and inside the list
        if [[ "$choice" =~ ^[1-9][0-9]{0,5}$ ]] && (( choice <= ${#ALL_DATABASES[@]} )); then
            selected_db="${ALL_DATABASES[$((choice - 1))]}"
        else
            # a typed name is accepted ONLY if it is exactly one of the existing databases
            local name
            for name in "${ALL_DATABASES[@]}"; do
                [[ "$name" == "$choice" ]] && selected_db="$name"
            done
        fi

        if [[ -d "$DB_ROOT/$selected_db" && -n "$selected_db" ]]; then
            print_success "Connected to database: '$selected_db'"
            # Enter table management submenu
            table_menu "$selected_db"
            return 0
        else
            print_error "Database '$choice' does not exist."
            print_hint "Please select a number from 1 to ${#ALL_DATABASES[@]} or type the exact database name."
            echo ""
        fi
    done
}

# 4. Drop Database
drop_database() {
    print_subheader "Drop (Delete) Database"

    get_all_databases
    if [[ ${#ALL_DATABASES[@]} -eq 0 ]]; then
        print_warning "No databases to drop."
        pause_for_user
        return 0
    fi

    echo -e "Existing Databases:"
    local idx=1
    for db in "${ALL_DATABASES[@]}"; do
        echo -e "  ${idx}) $db"
        ((idx++))
    done
    echo ""

    while true; do
        print_prompt "Enter database name or number to DROP (or 'q' to cancel):"
        read -r choice
        choice="$(echo "$choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        if [[ "$choice" == "q" || "$choice" == "Q" || "$choice" == "cancel" ]]; then
            print_info "Drop operation cancelled."
            return 0
        fi

        local selected_db=""

        if [[ "$choice" =~ ^-?0[0-9]+$ ]]; then
            print_error "Please type the number without a leading zero (for example 8, not 08)."
            continue                      # ask the question again
        fi

        # CHANGED (1/3): a number must be 1-9 followed by digits (no leading zero), and within the list.
        if [[ "$choice" =~ ^[1-9][0-9]{0,5}$ ]] && (( choice <= ${#ALL_DATABASES[@]} )); then
            selected_db="${ALL_DATABASES[$((choice - 1))]}"
        else
            # CHANGED (2/3): a typed name is accepted ONLY if it is exactly one of the existing databases.
            # "../victim", "..", "./shop", "shop/" are not in the list, so they stay empty.
            local name
            for name in "${ALL_DATABASES[@]}"; do
                [[ "$name" == "$choice" ]] && selected_db="$name"
            done
        fi

        if [[ -n "$selected_db" && -d "$DB_ROOT/$selected_db" ]]; then
            print_warning "You are about to permanently delete database '$selected_db' and ALL its tables/data!"
            print_prompt "To confirm, please type the exact database name '$selected_db' (or anything else to cancel):"
            read -r confirm_name
            confirm_name="$(echo "$confirm_name" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

            if [[ "$confirm_name" == "$selected_db" ]]; then
                # CHANGED (3/3): last safety check right before deleting
                if [[ "$selected_db" == "." || "$selected_db" == ".." || "$selected_db" == */* ]]; then
                    print_error "Unsafe database name. Nothing was deleted."
                elif rm -rf "${DB_ROOT:?}/$selected_db"; then
                    print_success "Database '$selected_db' was dropped successfully."
                else
                    print_error "Failed to drop database '$selected_db'."
                fi
            else
                print_info "Confirmation failed. Drop operation aborted."
            fi
            pause_for_user
            return 0
        else
            print_error "Database '$choice' does not exist."
            print_hint "Please select a number from 1 to ${#ALL_DATABASES[@]} or enter the exact name."
            echo ""
        fi
    done
}
