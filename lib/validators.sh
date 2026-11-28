
# Reserved keywords that cannot be used as database, table, or column names
RESERVED_NAMES=("schema" "data" "meta" "temp" "databases" "tables" "cancel" "quit" "exit" "null" "select" "insert" "update" "delete" "drop" "create")

validate_identifier_name() {
    local name="$1"

    # Check 1: Empty input
    if [[ -z "$name" ]]; then
        print_error "Name cannot be empty. Please provide a valid identifier."
        print_hint "Example of valid names: 'students', 'order_items', 'user_id', 'created_at'."
        return 1
    fi

    # Check 2: Spaces
    if [[ "$name" =~ [[:space:]] ]]; then
        print_error "Name contains spaces. Spaces are not allowed."
        print_hint "Use underscores '_' instead of spaces (e.g. 'first_name' instead of 'first name')."
        return 1
    fi

    # Check 3: Length limits (1 to 64 characters)
    if [[ ${#name} -gt 64 ]]; then
        print_error "Name is too long (${#name} characters). Maximum allowed length is 64 characters."
        return 1
    fi

    # Check 4: Must start with a letter
    if [[ ! "$name" =~ ^[a-zA-Z] ]]; then
        print_error "Name must start with an alphabetic letter (a-z or A-Z). You entered: '${name:0:1}'"
        print_hint "Names cannot start with numbers, underscores, or symbols."
        return 1
    fi

    # Check 5: Only letters, numbers, and underscores
    if [[ ! "$name" =~ ^[a-zA-Z][a-zA-Z0-9_]*$ ]]; then
        print_error "Name contains forbidden characters. Only letters, numbers, and underscores are allowed."
        print_hint "Avoid characters like hyphens (-), dots (.), colons (:), slashes (/), or punctuation."
        return 1
    fi

    # Check 6: Reserved words
    local lower_name
    lower_name=$(echo "$name" | tr '[:upper:]' '[:lower:]')
    for reserved in "${RESERVED_NAMES[@]}"; do
        if [[ "$lower_name" == "$reserved" ]]; then
            print_error "'$name' is a reserved system keyword and cannot be used."
            print_hint "Choose a more descriptive name, for example '${name}_info' or 'my_${name}'."
            return 1
        fi
    done

    return 0
}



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


# Validate whether a value is a strict integer
# Arguments:
#   $1 - Value to test
# Returns:
#   0 if integer, 1 otherwise
validate_integer() {
    local val="$1"
    if [[ "$val" =~ ^-?[0-9]+$ ]]; then
        return 0
    else
        return 1
    fi
}


# Validate positive integer within optional range
# Arguments:
#   $1 - Value
#   $2 - Min (optional, default 1)
#   $3 - Max (optional, default unlimited)
validate_int_range() {
    local val="$1"
    local min="${2:-1}"
    local max="${3:-999999}"

    if ! validate_integer "$val"; then
        print_error "Value must be a valid integer number. You entered: '$val'"
        return 1
    fi

    if (( val < min || val > max )); then
        print_error "Value must be between $min and $max. You entered: $val"
        return 1
    fi

    return 0
}



# Guided prompt for an integer within a range
# Arguments:
#   $1 - Prompt message
#   $2 - Min value
#   $3 - Max value
#   $4 - Allow cancel (1 for yes, 0 for no; default 1)
# Returns:
#   Sets global variable `PROMPTED_INT`
#   Returns 0 on success, 2 on cancel
prompt_guided_int() {
    local prompt_msg="$1"
    local min_val="$2"
    local max_val="$3"
    local allow_cancel="${4:-1}"
    local input_val=""

    while true; do
        if [[ "$allow_cancel" -eq 1 ]]; then
            print_prompt "$prompt_msg [$min_val - $max_val] (or 'q' to cancel):"
        else
            print_prompt "$prompt_msg [$min_val - $max_val]:"
        fi

        read -r input_val
        input_val="$(echo "$input_val" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        if [[ "$allow_cancel" -eq 1 ]]; then
            if [[ "$input_val" == "q" || "$input_val" == "Q" || "$input_val" == "cancel" ]]; then
                print_info "Operation cancelled."
                PROMPTED_INT=""
                return 2
            fi
        fi

        if validate_int_range "$input_val" "$min_val" "$max_val"; then
            PROMPTED_INT="$input_val"
            return 0
        fi
        echo ""
    done
}




# Prompt for confirmation (yes/no)
# Arguments:
#   $1 - Question
#   $2 - Default answer (y or n, default n)
# Returns:
#   0 if user confirmed yes, 1 if user chose no
prompt_confirmation() {
    local question="$1"
    local default_ans="${2:-n}"
    local answer=""

    while true; do
        if [[ "$default_ans" == "y" ]]; then
            print_prompt "$question [Y/n]:"
        else
            print_prompt "$question [y/N]:"
        fi

        read -r answer
        answer="$(echo "$answer" | tr '[:upper:]' '[:lower:]' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        # Handle empty answer by using default
        if [[ -z "$answer" ]]; then
            answer="$default_ans"
        fi

        case "$answer" in
            y|yes)
                return 0
                ;;
            n|no|q|cancel)
                return 1
                ;;
            *)
                print_error "Invalid response '$answer'. Please enter 'yes' (y) or 'no' (n)."
                ;;
        esac
    done
}