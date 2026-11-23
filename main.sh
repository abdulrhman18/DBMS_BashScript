#!/usr/bin/bash
# ==============================================================================
# main.sh - Bash Database Management System (DBMS) Entry Point
# ==============================================================================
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
