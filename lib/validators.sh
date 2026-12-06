#!/usr/bin/env bash
# ==============================================================================
# lib/validators.sh - Input Validation and Guided Prompt Helpers
# ==============================================================================

# Reserved keywords that cannot be used as database, table, or column names
RESERVED_NAMES=("schema" "data" "meta" "temp" "databases" "tables" "cancel" "quit" "exit" "null" "select" "insert" "update" "delete" "drop" "create")

# Validate a generic identifier (database name, table name, column name)
# Arguments:
#   $1 - Identifier string
# Returns:
#   0 if valid, 1 if invalid (and prints specific error message)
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
    local lower_name reserved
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
#   Returns 0 on success, 2 on user cancel (typing 'q' or 'cancel') or when input ends (Ctrl+D)
# Note: the name 'q' cannot be used, because 'q' means cancel.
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

        # If the input ends (Ctrl+D), stop instead of looping forever
        read -r input_val || { echo ""; PROMPTED_NAME=""; return 2; }
        # Trim leading/trailing whitespace
        input_val="$(echo "$input_val" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        # Check cancel condition (any capitalization: q, Q, cancel, Cancel, CANCEL)
        if [[ "$allow_cancel" -eq 1 ]]; then
            if [[ "${input_val,,}" == "q" || "${input_val,,}" == "cancel" ]]; then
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

# Validate whether a value is a strict whole number WITHOUT leading zeros
# Accepts: 0, 5, 11, -12      Rejects: 0011, 007, -0, +5, 3.5, abc, empty
# Arguments:
#   $1 - Value to test
# Returns:
#   0 if integer, 1 otherwise
validate_integer() {
    local val="$1"
    if [[ "$val" =~ ^(0|-?[1-9][0-9]*)$ ]]; then
        return 0
    else
        return 1
    fi
}

# Validate a number: whole OR decimal, WITHOUT leading zeros.
# Arguments:
#   $1 - Value to check
#   $2 - Optional "strict" (used for primary keys): a decimal cannot end in 0,
#        so every number has exactly ONE spelling (1.0 and 0.50 are refused).
# Normal: accepts 0, 5, -12, 0.5, 10.25, 1.0, 0.50      Rejects 007, 00.5, .5, 5., 1e3, abc, empty
# Strict: accepts 0, 5, -12, 0.5, 10.25                  Rejects 1.0, 0.50, -0, 0.0 (plus all of the above)
# Returns: 0 if valid, 1 otherwise
validate_number() {
    local val="$1"
    local mode="${2:-}"
    local re_normal='^-?(0|[1-9][0-9]*)(\.[0-9]+)?$'
    local re_strict='^(0|-?[1-9][0-9]*(\.[0-9]*[1-9])?|-?0\.[0-9]*[1-9])$'

    if [[ "$mode" == "strict" ]]; then
        [[ "$val" =~ $re_strict ]] && return 0
    else
        [[ "$val" =~ $re_normal ]] && return 0
    fi
    return 1
}

# Validate a whole number within an optional range
# Arguments:
#   $1 - Value
#   $2 - Min (optional, default 1)
#   $3 - Max (optional, default 999999)
# Returns:
#   0 if valid, 1 otherwise (and prints the reason)
validate_int_range() {
    local val="$1"
    local min="${2:-1}"
    local max="${3:-999999}"

    # 1) numbers written with a leading zero (08, 007) get a clear message
    if [[ "$val" =~ ^-?0[0-9]+$ ]]; then
        print_error "Please type the number without a leading zero (for example 8, not 08). You entered: '$val'"
        return 1
    fi

    # 2) must be a whole number; this also protects the arithmetic below
    #    from text like 3.5, 1e3 or a[$(command)]
    if ! validate_integer "$val"; then
        print_error "Value must be a valid integer number. You entered: '$val'"
        return 1
    fi

    # 3) very long numbers overflow Bash arithmetic and could wrap around into the range
    if (( ${#val} > 9 )); then
        print_error "Value must be between $min and $max. You entered: $val"
        return 1
    fi

    # 4) range check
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
#   Returns 0 on success, 2 on cancel or when input ends (Ctrl+D)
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

        # If the input ends (Ctrl+D), stop instead of looping forever
        read -r input_val || { echo ""; PROMPTED_INT=""; return 2; }
        input_val="$(echo "$input_val" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        if [[ "$allow_cancel" -eq 1 ]]; then
            if [[ "${input_val,,}" == "q" || "${input_val,,}" == "cancel" ]]; then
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

# Check if value contains the data separator (colon ':')
# Arguments:
#   $1 - Value
#   $2 - Separator character (default ':')
contains_delimiter() {
    local val="$1"
    local delim="${2:-:}"
    if [[ "$val" == *"$delim"* ]]; then
        return 0
    else
        return 1
    fi
}

# Prompt for confirmation (yes/no)
# Arguments:
#   $1 - Question
#   $2 - Default answer (y or n, default n)
# Returns:
#   0 if user confirmed yes, 1 if user chose no (or the input ended with Ctrl+D)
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

        # If the input ends (Ctrl+D), answer "no" instead of looping or guessing yes
        read -r answer || { echo ""; return 1; }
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

# Validate single column value according to type and constraints
# Arguments:
#   $1 - Value to validate
#   $2 - Data type ("int" or "string"); "int" accepts whole and decimal numbers
#   $3 - Is Primary Key ("PK" or "none")
#   $4 - Column name
#   $5 - Table data file path
#   $6 - Column 1-based index
#   $7 - Exclude record line number (optional, for updates)
# Returns:
#   0 if the value is allowed, 1 otherwise (and prints the reason)
validate_column_value() {
    local val="$1"
    local dtype="$2"
    local is_pk="$3"
    local col_name="$4"
    local data_file="$5"
    local col_index="$6"
    local exclude_line="${7:-0}"

    # Constraint Check 1: Primary Key cannot be null/empty
    if [[ "$is_pk" == "PK" && -z "$val" ]]; then
        print_error "Primary Key constraint violated: Column '$col_name' is PRIMARY KEY and cannot be empty."
        print_hint "Every record must have a non-empty, unique primary key value."
        return 1
    fi

    # Check 2: Delimiter check
    if contains_delimiter "$val" ":"; then
        print_error "Value contains forbidden character ':'. The colon ':' is reserved as data delimiter."
        print_hint "Please remove the colon ':' or replace it with a dash '-' or underscore '_'."
        return 1
    fi

    # Check 3: Data type check (an empty value is allowed for non-key columns)
    if [[ "$dtype" == "int" && -n "$val" ]]; then
        local mode=""
        [[ "$is_pk" == "PK" ]] && mode="strict"      # primary keys: one spelling per number

        if ! validate_number "$val" "$mode"; then
            print_error "Type mismatch: Column '$col_name' expects a number (e.g., 10, 0.5, -3.25)."
            if [[ "$val" =~ ^-?0[0-9] ]]; then
                print_hint "A number must not start with 0 (write 7, not 007; write 0.5, not 00.5)."
            elif [[ "$mode" == "strict" && "$val" =~ ^-?[0-9]+\.[0-9]*0$ ]]; then
                print_hint "In a primary key a decimal cannot end with 0 (write 1.5, not 1.50; write 1, not 1.0)."
            else
                print_hint "You entered '$val', which is not a valid number."
            fi
            return 1
        fi
    fi

    # Constraint Check 4: Primary Key Uniqueness
    if [[ "$is_pk" == "PK" && -f "$data_file" ]]; then
        local match_count=0
        # Count rows whose key equals the new value, SKIPPING the row being updated.
        # (insert passes exclude_line=0, and no line number is 0, so nothing is skipped there)
        # ($col "") == ENVIRON["KEY"] forces a TEXT comparison ('01' is not '1'), and the key
        # travels through the environment so awk never interprets backslashes in it.
        match_count=$(KEY="$val" awk -F: -v col="$col_index" -v ex="$exclude_line" \
            'NF > 0 && NR != ex && ($col "") == ENVIRON["KEY"] { count++ } END { print count+0 }' "$data_file")

        if [[ "$match_count" -gt 0 ]]; then
            print_error "Unique constraint violated: Primary Key '$val' already exists in column '$col_name'."
            print_hint "Primary Key must be unique across all rows in table. Please enter a different value."
            return 1
        fi
    fi

    return 0
}

# name_in_list NAME item... -> 0 if NAME is exactly one of the items
# Used to accept a typed database/table name only if it really exists in the list.
name_in_list() {
    local needle="$1" item
    shift
    for item in "$@"; do
        [[ "$item" == "$needle" ]] && return 0
    done
    return 1
}