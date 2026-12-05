#!/usr/bin/env bash
# ==============================================================================
# lib/ui.sh - Message Printing, User Interface Helpers and Table Rendering
# ==============================================================================

# ------------------------------------------------------------------------------
# Message printing helpers
# ------------------------------------------------------------------------------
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

# Clear terminal screen cleanly
clear_terminal() {
    clear 2>/dev/null || tput clear 2>/dev/null || echo ""
}

# Prompt user to press enter to return to menu
pause_for_user() {
    echo ""
    print_prompt "Press [Enter] to continue..."
    read -r _
}

# Render a beautiful ASCII table from colon-separated data
# Arguments:
#   $1 - Colon-separated header line (e.g., "id:name:age:email")
#   $2 - Path to data file or colon-separated data string
#   $3 - Optional title
render_ascii_table() {
    local header_line="$1"
    local data_source="$2"
    local title="${3:-}"

    if [[ -n "$title" ]]; then
        print_subheader "$title"
    fi

    # Use AWK for dynamic width calculation and ASCII box formatting
    awk -F: -v hdr="$header_line" '
    BEGIN {
        num_cols = split(hdr, headers, ":");
        for (i = 1; i <= num_cols; i++) {
            # Strip carriage returns if any
            gsub(/\r/, "", headers[i]);
            widths[i] = length(headers[i]);
        }
        row_count = 0;
    }
    {
        gsub(/\r/, "", $0);
        if (NF > 0) {
            row_count++;
            for (i = 1; i <= num_cols; i++) {
                data_rows[row_count, i] = (i <= NF ? $i : "");
                if (length(data_rows[row_count, i]) > widths[i]) {
                    widths[i] = length(data_rows[row_count, i]);
                }
            }
        }
    }
    END {
        # Minimum column width padding: at least 3 characters wide
        total_width = 1;
        for (i = 1; i <= num_cols; i++) {
            if (widths[i] < 3) widths[i] = 3;
            total_width += widths[i] + 3;
        }

        # Separator line generator
        sep = "+";
        for (i = 1; i <= num_cols; i++) {
            pad = "";
            for (j = 1; j <= widths[i] + 2; j++) pad = pad "-";
            sep = sep pad "+";
        }

        # Print top border
        print sep;

        # Print Header row
        hdr_str = "|";
        for (i = 1; i <= num_cols; i++) {
            hdr_str = hdr_str sprintf(" %-*s |", widths[i], headers[i]);
        }
        print hdr_str;

        # Print header separator
        print sep;

        # Print data rows
        if (row_count == 0) {
            empty_msg = "No records found (Empty set)";
            pad_left = int((total_width - length(empty_msg) - 2) / 2);
            if (pad_left < 1) pad_left = 1;
            pad_right = total_width - length(empty_msg) - 2 - pad_left;
            if (pad_right < 1) pad_right = 1;

            printf "|%*s%s%*s|\n", pad_left, "", empty_msg, pad_right, "";
            print sep;
            print "0 rows returned\n";
        } else {
            for (r = 1; r <= row_count; r++) {
                row_str = "|";
                for (i = 1; i <= num_cols; i++) {
                    val = data_rows[r, i];
                    row_str = row_str sprintf(" %-*s |", widths[i], val);
                }
                print row_str;
            }
            # Print bottom border
            print sep;
            print row_count " row(s) in set\n";
        }
    }' "$data_source"
}

# Display a stylized menu
# Arguments:
#   $1 - Menu Title
#   Remaining arguments - Menu options
display_menu() {
    local title="$1"
    shift
    local options=("$@")

    print_header "$title"
    echo -e "Select an option by entering its number:"
    echo ""

    local idx=1
    for opt in "${options[@]}"; do
        echo -e "  ${idx}) $opt"
        ((idx++))
    done
    echo ""
}
