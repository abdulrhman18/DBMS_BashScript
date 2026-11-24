# Guided prompt for an identifier name with retry loop
# Arguments:
#   $1 - Prompt message
#   $2 - Allow cancel (1 for yes, 0 for no; default 1)
# Returns:
#   Sets global variable `PROMPTED_NAME`
#   Returns 0 on success, 2 on user cancel (typing 'q' or 'cancel')
prompt_guided_name() {
    local prompt_msg="$1"
    local allow_cancel="${2:-1}"
    local input_val=""

    while true; do
        if [[ "$allow_cancel" -eq 1 ]]; then
            print_prompt "$prompt_msg (or type 'q' / 'cancel' to abort):"
        else
            print_prompt "$prompt_msg:"
        fi

        read -r input_val
        # Trim leading/trailing whitespace
        input_val="$(echo "$input_val" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        # Check cancel condition
        if [[ "$allow_cancel" -eq 1 ]]; then
            if [[ "$input_val" == "q" || "$input_val" == "Q" || "$input_val" == "cancel" || "$input_val" == "CANCEL" ]]; then
                print_info "Operation cancelled by user."
                PROMPTED_NAME=""
                return 2
            fi
        fi

        # Validate name
        if validate_identifier_name "$input_val"; then
            PROMPTED_NAME="$input_val"
            return 0
        fi
        echo ""
    done
}

