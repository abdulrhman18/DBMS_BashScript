#!/usr/bin/bash
# ==============================================================================
# main.sh - Bash Database Management System (DBMS) Entry Point
# ==============================================================================

# Determine project root directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR" || exit 1

# Export database root storage path
export DB_ROOT="$SCRIPT_DIR/databases"
mkdir -p "$DB_ROOT"

# Load modules and libraries
source "$SCRIPT_DIR/liberaries/colors.sh"
source "$SCRIPT_DIR/liberaries/validators.sh"
source "$SCRIPT_DIR/liberaries/ui.sh"
source "$SCRIPT_DIR/operations/db_options.sh"


# Main Application Loop
main() {
    while true; do
        local options=(
            "Create Database"
            "List Databases"
            "Connect to Database"
            "Drop Database"
            "Help & Input Guidelines"
            "Exit"
        )
        display_menu "BASH DATABASE MANAGEMENT SYSTEM (DBMS)" "${options[@]}"

        print_prompt "Enter choice [1 - 6]:"
        read -r choice
        choice="$(echo "$choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        case "$choice" in
            1) create_database ;;
            2) list_databases ;;
            3) connect_database ;;
            4) drop_database ;;
            5) show_help ;;
            6|q|quit|exit)
                echo ""
                print_success "Thank you for using Bash DBMS. Goodbye!"
                exit 0
                ;;
            *)
                print_error "Invalid selection '$choice'. Please enter a number between 1 and 6."
                pause_for_user
                ;;
        esac
    done
}

main "$@"
