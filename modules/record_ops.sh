#!/usr/bin/env bash
# ==============================================================================
# modules/record_ops.sh - Data Manipulation Operations (CRUD)
# ==============================================================================

# Helper to prompt user to choose a table from the current database
# Arguments:
#   $1 - Database name
# Returns:
#   Sets global variable `SELECTED_TABLE`
#   Returns 0 on success, 1 on cancel or no tables
choose_table() {
    local db_name="$1"
    local db_path="$DB_ROOT/$db_name"

    get_all_tables "$db_name"
    if [[ ${#ALL_TABLES[@]} -eq 0 ]]; then
        print_warning "No tables exist in database '$db_name'. Please create a table first."
        SELECTED_TABLE=""
        return 1
    fi

    echo -e "Available Tables:"
    local idx=1
    for tbl in "${ALL_TABLES[@]}"; do
        echo -e "  ${idx}) $tbl"
        ((idx++))
    done
    echo ""

    while true; do
        print_prompt "Select table by number or name (or 'q' to cancel):"
        read -r choice
        choice="$(echo "$choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        if [[ "$choice" == "q" || "$choice" == "Q" || "$choice" == "cancel" ]]; then
            SELECTED_TABLE=""
            return 1
        fi

        if validate_integer "$choice" && (( choice >= 1 && choice <= ${#ALL_TABLES[@]} )); then
            SELECTED_TABLE="${ALL_TABLES[$((choice - 1))]}"
            return 0
        elif [[ -f "$db_path/$choice.schema" ]]; then
            SELECTED_TABLE="$choice"
            return 0
        else
            print_error "Table '$choice' does not exist."
            print_hint "Please select a number between 1 and ${#ALL_TABLES[@]}."
        fi
    done
}



# 1. Insert Record
insert_record() {
    local db_name="$1"
    local db_path="$DB_ROOT/$db_name"

    print_subheader "Insert Record into Table"

    if ! choose_table "$db_name"; then
        pause_for_user
        return 0
    fi
    local tbl="$SELECTED_TABLE"
    local schema_file="$db_path/$tbl.schema"
    local data_file="$db_path/$tbl.data"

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

    echo ""
    print_info "Inserting new row into table '$tbl'."
    print_info "Enter values for each column. Type 'q' or 'cancel' at any prompt to abort."
    echo ""

    local record_vals=()
    for ((i=0; i<${#cols[@]}; i++)); do
        local cidx=$((i + 1))
        local cname="${cols[$i]}"
        local ctype="${types[$i]}"
        local is_pk="${pks[$i]}"

        local prompt_label="[Col $cidx: $cname] (Type: $ctype"
        if [[ "$is_pk" == "PK" ]]; then
            prompt_label="$prompt_label, PRIMARY KEY"
        fi
        prompt_label="$prompt_label)"

        while true; do
            print_prompt "$prompt_label:"
            read -r val
            # Strip carriage returns
            val="$(echo "$val" | tr -d '\r')"

            if [[ "$val" == "q" || "$val" == "cancel" ]]; then
                print_info "Insert operation aborted. No data was saved."
                pause_for_user
                return 0
            fi

            if validate_column_value "$val" "$ctype" "$is_pk" "$cname" "$data_file" "$cidx"; then
                record_vals+=("$val")
                break
            fi
            echo ""
        done
    done

    # Form colon-delimited row
    local new_row=""
    for ((j=0; j<${#record_vals[@]}; j++)); do
        if [[ $j -eq 0 ]]; then
            new_row="${record_vals[$j]}"
        else
            new_row="$new_row:${record_vals[$j]}"
        fi
    done

    # Append to data file
    echo "$new_row" >> "$data_file"
    print_success "Record inserted successfully into '$tbl'!"
    pause_for_user
}

