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


print_error() {
    local msg="$1"
    echo -e "[✗ ERROR] $msg"
}

print_warning() {
    local msg="$1"
    echo -e "[! WARNING] $msg"
}

print_info() {
    local msg="$1"
    echo -e "[i INFO] $msg"
}

print_hint() {
    local msg="$1"
    echo -e "    Tip: $msg"
}

print_prompt() {
    local msg="$1"
    echo -ne "$msg "
}

print_divider() {
    echo -e "----------------------------------------------------------------------"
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


render_ascii_table() {
    local header="$1" source="$2" title="${3:-}"

    [[ -n $title ]] && print_subheader "$title"

    { echo "$header"; cat "$source"; } | tr -d '\r' | awk -F: '
    function border(   s, i) {
        s = "+"
        for (i = 1; i <= cols; i++) s = s sprintf("%*s+", w[i] + 2, "")
        gsub(/ /, "-", s)
        return s
    }
    function row(line,   f, s, i) {
        split(line, f, ":")
        s = "|"
        for (i = 1; i <= cols; i++) s = s sprintf(" %-*s |", w[i], f[i])
        return s
    }
    NF {
        lines[++n] = $0
        if (n == 1) cols = NF                      # first line is the header
        for (i = 1; i <= cols; i++)
            if (length($i) > w[i]) w[i] = length($i)
    }
    END {
        b = border()
        print b; print row(lines[1]); print b      # header

        if (n == 1) {
            printf "| %-*s |\n", length(b) - 4, "No records found (Empty set)"
            print b
            print "0 rows returned\n"
        } else {
            for (r = 2; r <= n; r++) print row(lines[r])
            print b
            print (n - 1) " row(s) in set\n"
        }
    }'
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



