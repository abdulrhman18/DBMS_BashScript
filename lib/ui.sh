#! usr/bin/bash

print_header() {
    local title="$1"
    echo -e "\n======================================================================"
    echo -e "  $title"
    echo -e "======================================================================"
}

print_subheader() {
    local subtitle="$1"
    echo -e "\n--- $subtitle ---"
}

print_success() {
    local msg="$1"
    echo -e "[✓ SUCCESS] $msg"
}

# Prompt user to press enter to return to menu
pause_for_user() {
    echo ""
    print_prompt "Press [Enter] to continue..."
    read -r _
}



# Clear terminal screen cleanly
clear_terminal() {
    clear 2>/dev/null || tput clear 2>/dev/null || echo ""
}


display_menu() {
    local title="$1"
    shift
    local options=("$@")

    print_header "$title"
    echo -e "${CLR_DIM}Select an option by entering its number:${CLR_RESET}"
    echo ""

    local idx=1
    for opt in "${options[@]}"; do
        echo -e "  ${CLR_BOLD}${CLR_CYAN}${idx})${CLR_RESET} $opt"
        ((idx++))
    done
    echo ""
}
