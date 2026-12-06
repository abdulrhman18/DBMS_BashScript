#!/usr/bin/env bash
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
source "$SCRIPT_DIR/lib/validators.sh"
source "$SCRIPT_DIR/lib/ui.sh"
source "$SCRIPT_DIR/modules/db_ops.sh"
source "$SCRIPT_DIR/modules/table_ops.sh"
source "$SCRIPT_DIR/modules/record_ops.sh"

# Trap interrupt signals (Ctrl+C) for graceful exit
trap 'echo -e "\n\nProgram interrupted. Exiting cleanly... Goodbye!"; exit 0' SIGINT

# Show system help & input guidelines
show_help() {
    clear_terminal
    print_header "Bash DBMS - Guided Input Rules & Help"
    echo -e "1. Naming Rules (Databases, Tables, Columns):"
    echo -e "   • Must start with an alphabetic letter (a-z or A-Z)."
    echo -e "   • Can only contain letters, numbers, and underscores (_)."
    echo -e "   • No spaces or special symbols (- . , / \\ : * ?)."
    echo -e "   • Cannot match reserved system words (e.g. schema, temp, cancel)."
    echo -e "   • Maximum length: 64 characters."
    echo ""
    echo -e "2. Supported Data Types:"
    echo -e "   • int: Whole integer numbers (e.g. 1, 42, -100)."
    echo -e "   • string: Text/strings. Note: Colon ':' is not allowed in values."
    echo ""
    echo -e "3. Primary Key Rules:"
    echo -e "   • Exactly one primary key column per table."
    echo -e "   • Primary key values CANNOT be empty (Not Null)."
    echo -e "   • Primary key values MUST be unique across all rows."
    echo ""
    echo -e "4. Universal Shortcuts:"
    echo -e "   • Type 'q' or 'cancel' at any prompt to cancel the action."
    echo -e "   • Press [Enter] during record updates to keep current values unchanged."
    echo -e "   • Press Ctrl+C to exit anytime without leaving hanging processes."
    echo ""
    pause_for_user
}

# Main Application Loop
main() {
    while true; do
        clear_terminal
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
        read -r choice || { echo ""; exit 0; }      # FIX: stop when input ends (Ctrl+D / no more input)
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
