#!/usr/bin/env bash
# ==============================================================================
# modules/table_ops.sh - Table Schema and Lifecycle Operations
# ==============================================================================

# Helper to load all table names in a database
get_all_tables() {
    local db_name="$1"
    ALL_TABLES=()
    local db_path="$DB_ROOT/$db_name"

    if [[ -d "$db_path" ]]; then
        for schema_file in "$db_path"/*.schema; do
            if [[ -f "$schema_file" ]]; then
                local base
                base=$(basename "$schema_file" .schema)
                ALL_TABLES+=("$base")
            fi
        done
    fi
}

# 1. Create Table
create_table() {
    local db_name="$1"
    local db_path="$DB_ROOT/$db_name"

    print_subheader "Create New Table in [$db_name]"

    # Step 1: Prompt for Table Name
    local table_name=""
    while true; do
        if ! prompt_guided_name "Enter table name" 1; then
            return 0
        fi
        table_name="$PROMPTED_NAME"

        if [[ -f "$db_path/$table_name.schema" ]]; then
            print_error "Table '$table_name' already exists in database '$db_name'!"
            print_hint "Please choose a different table name."
            echo ""
            continue
        fi
        break
    done

    # Step 2: Prompt for Number of Columns
    print_info "Define the table schema."
    if ! prompt_guided_int "Enter number of columns" 1 50 1; then
        return 0
    fi
    local num_cols="$PROMPTED_INT"

    local col_names=()
    local col_types=()
    local col_constraints=()

    echo ""
    print_info "Now configuring $num_cols column(s)..."

    # Step 3: Configure Each Column
    local i=1
    while (( i <= num_cols )); do
        echo -e "\n[Column $i of $num_cols]"

        # Column Name
        local cname=""
        while true; do
            if ! prompt_guided_name "Enter name for column #$i" 1; then
                print_info "Table creation cancelled."
                return 0
            fi
            cname="$PROMPTED_NAME"

            # Check uniqueness of column name within this table
            local duplicate=0
            for existing in "${col_names[@]}"; do
                if [[ "$existing" == "$cname" ]]; then
                    duplicate=1
                    break
                fi
            done

            if [[ "$duplicate" -eq 1 ]]; then
                print_error "Column '$cname' is already defined in this table."
                print_hint "Column names must be unique within a table. Please enter a different name."
                continue
            fi
            break
        done

        # Column Data Type
        echo -e "  Select data type for column '$cname':"
        echo -e "    1) Integer  [int]    (Whole numbers, e.g. 1, 100, -25)"
        echo -e "    2) String   [string] (Text, names, emails, dates)"

        local ctype=""
        while true; do
            print_prompt "  Choose data type [1 or 2] (or 'q' to cancel):"
            read -r type_choice
            type_choice="$(echo "$type_choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

            if [[ "$type_choice" == "q" || "$type_choice" == "Q" || "$type_choice" == "cancel" ]]; then
                print_info "Table creation cancelled."
                return 0
            fi

            case "$type_choice" in
                1|int|INT|integer)
                    ctype="int"
                    break
                    ;;
                2|str|string|STRING|text)
                    ctype="string"
                    break
                    ;;
                *)
                    print_error "Invalid choice '$type_choice'. Please enter 1 for int or 2 for string."
                    ;;
            esac
        done

        col_names+=("$cname")
        col_types+=("$ctype")
        col_constraints+=("none")
        ((i++))
    done

    # Step 4: Designate Primary Key
    echo -e "\n[Primary Key Configuration]"
    print_info "A Primary Key uniquely identifies each record and cannot be null or duplicated."
    echo -e "Available columns:"
    local idx=1
    for name in "${col_names[@]}"; do
        echo -e "  ${idx}) $name (${col_types[$((idx - 1))]})"
        ((idx++))
    done
    echo ""

    local pk_index=1
    while true; do
        print_prompt "Select column number to be PRIMARY KEY [1 - $num_cols] (or 'q' to cancel):"
        read -r pk_choice
        pk_choice="$(echo "$pk_choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        if [[ "$pk_choice" == "q" || "$pk_choice" == "Q" || "$pk_choice" == "cancel" ]]; then
            print_info "Table creation cancelled."
            return 0
        fi

        if validate_int_range "$pk_choice" 1 "$num_cols"; then
            pk_index="$pk_choice"
            break
        fi
    done

    col_constraints[$((pk_index - 1))]="PK"
    local pk_col_name="${col_names[$((pk_index - 1))]}"

    # Step 5: Save Schema and Initialize Data File
    # Format:
    # Line 1: col1:col2:col3...
    # Line 2: type1:type2:type3...
    # Line 3: PK:none:none...
    local line_names=""
    local line_types=""
    local line_constraints=""

    for ((j=0; j<num_cols; j++)); do
        if [[ $j -eq 0 ]]; then
            line_names="${col_names[$j]}"
            line_types="${col_types[$j]}"
            line_constraints="${col_constraints[$j]}"
        else
            line_names="$line_names:${col_names[$j]}"
            line_types="$line_types:${col_types[$j]}"
            line_constraints="$line_constraints:${col_constraints[$j]}"
        fi
    done

    {
        echo "$line_names"
        echo "$line_types"
        echo "$line_constraints"
    } > "$db_path/$table_name.schema"

    # Initialize empty data file
    touch "$db_path/$table_name.data"

    print_success "Table '$table_name' created successfully!"
    print_info "Primary Key is '$pk_col_name'."
    pause_for_user
}

# 2. List Tables
list_tables() {
    local db_name="$1"
    local db_path="$DB_ROOT/$db_name"

    print_subheader "Tables in Database [$db_name]"

    get_all_tables "$db_name"
    if [[ ${#ALL_TABLES[@]} -eq 0 ]]; then
        print_warning "No tables found in database '$db_name'."
        print_hint "Select '1) Create Table' to create your first table."
        pause_for_user
        return 0
    fi

    local temp_summary
    temp_summary=$(mktemp)

    for tbl in "${ALL_TABLES[@]}"; do
        local schema_file="$db_path/$tbl.schema"
        local data_file="$db_path/$tbl.data"

        local col_line=""
        local pk_line=""
        if [[ -f "$schema_file" ]]; then
            col_line=$(sed -n '1p' "$schema_file" | tr -d '\r')
            pk_line=$(sed -n '3p' "$schema_file" | tr -d '\r')
        fi

        # Count columns
        local col_count=0
        if [[ -n "$col_line" ]]; then
            col_count=$(awk -F: '{print NF}' <<< "$col_line")
        fi

        # Find PK column name
        local pk_col="None"
        local -a cols pks
        IFS=':' read -ra cols <<< "$col_line"
        IFS=':' read -ra pks <<< "$pk_line"
        for ((idx=0; idx<${#pks[@]}; idx++)); do
            if [[ "${pks[$idx]}" == "PK" ]]; then
                pk_col="${cols[$idx]}"
                break
            fi
        done

        # Count rows in data file
        local row_count=0
        if [[ -f "$data_file" ]]; then
            row_count=$(awk 'NF > 0 { count++ } END { print count+0 }' "$data_file")
        fi

        echo "$tbl:$col_count:$row_count:$pk_col" >> "$temp_summary"
    done

    render_ascii_table "Table Name:Columns:Records:Primary Key" "$temp_summary" "Tables Catalog"
    rm -f "$temp_summary"

    pause_for_user
}

# 3. Show Table Schema Details
show_table_schema() {
    local db_name="$1"
    local db_path="$DB_ROOT/$db_name"

    print_subheader "Inspect Table Schema in [$db_name]"

    get_all_tables "$db_name"
    if [[ ${#ALL_TABLES[@]} -eq 0 ]]; then
        print_warning "No tables found in database '$db_name'."
        pause_for_user
        return 0
    fi

    echo -e "Select Table:"
    local idx=1
    for tbl in "${ALL_TABLES[@]}"; do
        echo -e "  ${idx}) $tbl"
        ((idx++))
    done
    echo ""

    local selected_tbl=""
    while true; do
        print_prompt "Enter table number or name (or 'q' to cancel):"
        read -r choice
        choice="$(echo "$choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        if [[ "$choice" == "q" || "$choice" == "Q" || "$choice" == "cancel" ]]; then
            return 0
        fi

        if [[ "$choice" =~ ^-?0[0-9]+$ ]]; then
            print_error "Please type the number without a leading zero (for example 8, not 08)."
            continue                      # ask the question again
        fi

        if [[ "$choice" =~ ^[1-9][0-9]{0,5}$ ]] && (( choice <= ${#ALL_TABLES[@]} )); then
            selected_tbl="${ALL_TABLES[$((choice - 1))]}"
            break
        elif name_in_list "$choice" "${ALL_TABLES[@]}"; then
            selected_tbl="$choice"
            break
        else
            print_error "Table '$choice' not found. Please choose a valid table."
        fi
    done

    local schema_file="$db_path/$selected_tbl.schema"
    local col_line
    local type_line
    local pk_line
    col_line=$(sed -n '1p' "$schema_file" | tr -d '\r')
    type_line=$(sed -n '2p' "$schema_file" | tr -d '\r')
    pk_line=$(sed -n '3p' "$schema_file" | tr -d '\r')

    local -a cols types pks
    IFS=':' read -ra cols <<< "$col_line"
    IFS=':' read -ra types <<< "$type_line"
    IFS=':' read -ra pks <<< "$pk_line"

    local temp_schema
    temp_schema=$(mktemp)

    for ((i=0; i<${#cols[@]}; i++)); do
        local cidx=$((i + 1))
        local cname="${cols[$i]}"
        local ctype="${types[$i]}"
        local constraint="Standard"
        if [[ "${pks[$i]}" == "PK" ]]; then
            constraint="PRIMARY KEY (Unique, Not Null)"
        fi
        echo "$cidx:$cname:$ctype:$constraint" >> "$temp_schema"
    done

    render_ascii_table "Col #:Column Name:Data Type:Constraint" "$temp_schema" "Schema for '$selected_tbl'"
    rm -f "$temp_schema"

    pause_for_user
}

# 4. Drop Table
drop_table() {
    local db_name="$1"
    local db_path="$DB_ROOT/$db_name"

    print_subheader "Drop Table in [$db_name]"

    get_all_tables "$db_name"
    if [[ ${#ALL_TABLES[@]} -eq 0 ]]; then
        print_warning "No tables to drop."
        pause_for_user
        return 0
    fi

    echo -e "Available Tables:"
    local idx=1
    for tbl in "${ALL_TABLES[@]}"; do
        echo -e "  ${idx}) $tbl"
        ((idx++))
    done
    echo ""

    while true; do
        print_prompt "Enter table name or number to DROP (or 'q' to cancel):"
        read -r choice
        choice="$(echo "$choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        if [[ "$choice" == "q" || "$choice" == "Q" || "$choice" == "cancel" ]]; then
            print_info "Drop table cancelled."
            return 0
        fi

        local selected_tbl=""

        if [[ "$choice" =~ ^-?0[0-9]+$ ]]; then
            print_error "Please type the number without a leading zero (for example 8, not 08)."
            continue                      # ask the question again
        fi

        local selected_tbl=""
        if [[ "$choice" =~ ^[1-9][0-9]{0,5}$ ]] && (( choice <= ${#ALL_TABLES[@]} )); then
            selected_tbl="${ALL_TABLES[$((choice - 1))]}"
        elif name_in_list "$choice" "${ALL_TABLES[@]}"; then
            selected_tbl="$choice"
        fi

        if [[ -f "$db_path/$selected_tbl.schema" ]]; then
            print_warning "You are about to permanently drop table '$selected_tbl' and all its data!"
            if prompt_confirmation "Are you sure you want to drop '$selected_tbl'?" "n"; then
                rm -f "$db_path/$selected_tbl.schema" "$db_path/$selected_tbl.data"
                print_success "Table '$selected_tbl' was dropped successfully."
            else
                print_info "Drop operation cancelled."
            fi
            pause_for_user
            return 0
        else
            print_error "Table '$choice' does not exist."
            print_hint "Please select a number from 1 to ${#ALL_TABLES[@]} or enter the exact table name."
        fi
    done
}
