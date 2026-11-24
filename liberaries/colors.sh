#!/usr/bin/bash
# ==============================================================================
# lib/colors.sh - Terminal UI Colors and Output Styling
# ==============================================================================

# ANSI Color Codes
CLR_RESET="\033[0m"
CLR_BOLD="\033[1m"
CLR_DIM="\033[2m"
CLR_UNDERLINE="\033[4m"

# Standard Colors
CLR_BLACK="\033[30m"
CLR_RED="\033[31m"
CLR_GREEN="\033[32m"
CLR_YELLOW="\033[33m"
CLR_BLUE="\033[34m"
CLR_MAGENTA="\033[35m"
CLR_CYAN="\033[36m"
CLR_WHITE="\033[37m"

# Bright Colors
CLR_BRED="\033[91m"
CLR_BGREEN="\033[92m"
CLR_BYELLOW="\033[93m"
CLR_BBLUE="\033[94m"
CLR_BMAGENTA="\033[95m"
CLR_BCYAN="\033[96m"
CLR_BWHITE="\033[97m"

# Backgrounds
CLR_BG_BLUE="\033[44m"
CLR_BG_RED="\033[41m"
CLR_BG_GREEN="\033[42m"

# Print formatted messages
print_header() {
    local title="$1"
    echo -e "\n${CLR_BBLUE}${CLR_BOLD}======================================================================${CLR_RESET}"
    echo -e "${CLR_BCYAN}${CLR_BOLD}  $title${CLR_RESET}"
    echo -e "${CLR_BBLUE}${CLR_BOLD}======================================================================${CLR_RESET}"
}

print_subheader() {
    local subtitle="$1"
    echo -e "\n${CLR_CYAN}${CLR_BOLD}--- $subtitle ---${CLR_RESET}"
}

print_success() {
    local msg="$1"
    echo -e "${CLR_BGREEN}${CLR_BOLD}[✓ SUCCESS]${CLR_RESET} ${CLR_GREEN}$msg${CLR_RESET}"
}

print_error() {
    local msg="$1"
    echo -e "${CLR_BRED}${CLR_BOLD}[✗ ERROR]${CLR_RESET} ${CLR_RED}$msg${CLR_RESET}"
}

print_warning() {
    local msg="$1"
    echo -e "${CLR_BYELLOW}${CLR_BOLD}[! WARNING]${CLR_RESET} ${CLR_YELLOW}$msg${CLR_RESET}"
}

print_info() {
    local msg="$1"
    echo -e "${CLR_BCYAN}[i INFO]${CLR_RESET} $msg"
}

print_hint() {
    local msg="$1"
    echo -e "${CLR_DIM}${CLR_WHITE}    Tip: $msg${CLR_RESET}"
}

print_prompt() {
    local msg="$1"
    echo -ne "${CLR_BOLD}${CLR_BCYAN}$msg${CLR_RESET} "
}

print_divider() {
    echo -e "${CLR_DIM}----------------------------------------------------------------------${CLR_RESET}"
}
