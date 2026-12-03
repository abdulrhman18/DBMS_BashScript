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



# 2. Select Records
select_records() {
    local db_name="$1"
    local db_path="$DB_ROOT/$db_name"

    print_subheader "Select / Query Records"

    if ! choose_table "$db_name"; then
        pause_for_user
        return 0
    fi
    local tbl="$SELECTED_TABLE"
    local schema_file="$db_path/$tbl.schema"
    local data_file="$db_path/$tbl.data"

    local col_line
    col_line=$(sed -n '1p' "$schema_file" | tr -d '\r')
    local -a cols
    IFS=':' read -ra cols <<< "$col_line"

    echo ""
    echo -e "Select Query Mode:"
    echo -e "  1) Select All Records"
    echo -e "  2) Filter Records (WHERE Column = Value)"
    echo -e "  3) Select Specific Columns"
    echo -e "  4) Back"
    echo ""

    local query_choice=""
    while true; do
        print_prompt "Choose query mode [1 - 4]:"
        read -r query_choice
        query_choice="$(echo "$query_choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        case "$query_choice" in
            1)
                # Select All
                render_ascii_table "$col_line" "$data_file" "All Records in '$tbl'"
                break
                ;;
            2)
                # Filter by Column
                echo -e "\nSelect column to filter on:"
                for ((i=0; i<${#cols[@]}; i++)); do
                    echo -e "  $((i + 1))) ${cols[$i]}"
                done
                echo ""

                local filter_col_idx=""
                while true; do
                    print_prompt "Enter column number [1 - ${#cols[@]}]:"
                    read -r filter_col_idx
                    filter_col_idx="$(echo "$filter_col_idx" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
                    if validate_int_range "$filter_col_idx" 1 "${#cols[@]}"; then
                        break
                    fi
                done

                local filter_col_name="${cols[$((filter_col_idx - 1))]}"
                print_prompt "Enter value to match for '$filter_col_name':"
                read -r search_val
                search_val="$(echo "$search_val" | tr -d '\r')"

                local temp_filtered
                temp_filtered=$(mktemp)
                awk -F: -v col="$filter_col_idx" -v target="$search_val" \
                    '($col == target) { print $0 }' "$data_file" > "$temp_filtered"

                render_ascii_table "$col_line" "$temp_filtered" "Results: WHERE $filter_col_name = '$search_val'"
                rm -f "$temp_filtered"
                break
                ;;
            3)
                # Specific Columns
                echo -e "\nAvailable columns:"
                for ((i=0; i<${#cols[@]}; i++)); do
                    echo -e "  $((i + 1))) ${cols[$i]}"
                done
                echo ""

                print_info "Enter comma-separated column numbers (e.g. 1,3 or 2,4):"
                local col_picks=""
                local valid_picks=()
                while true; do
                    print_prompt "Columns to select:"
                    read -r col_picks
                    valid_picks=()
                    local has_error=0

                    IFS=',' read -ra raw_picks <<< "$col_picks"
                    for p in "${raw_picks[@]}"; do
                        p="$(echo "$p" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
                        if ! validate_int_range "$p" 1 "${#cols[@]}"; then
                            has_error=1
                            break
                        fi
                        valid_picks+=("$p")
                    done

                    if [[ "$has_error" -eq 0 && ${#valid_picks[@]} -gt 0 ]]; then
                        break
                    fi
                    print_error "Invalid column selection. Please enter numbers between 1 and ${#cols[@]} separated by commas."
                done

                # Construct projected header
                local proj_hdr=""
                local cut_indices=""
                for ((k=0; k<${#valid_picks[@]}; k++)); do
                    local p="${valid_picks[$k]}"
                    local name="${cols[$((p - 1))]}"
                    if [[ $k -eq 0 ]]; then
                        proj_hdr="$name"
                        cut_indices="$p"
                    else
                        proj_hdr="$proj_hdr:$name"
                        cut_indices="$cut_indices,$p"
                    fi
                done

                local temp_projected
                temp_projected=$(mktemp)
                cut -d: -f"$cut_indices" "$data_file" > "$temp_projected"
                render_ascii_table "$proj_hdr" "$temp_projected" "Projected Columns ($proj_hdr)"
                rm -f "$temp_projected"
                break
                ;;
            4|q|cancel)
                return 0
                ;;
            *)
                print_error "Invalid selection. Please choose an option from 1 to 4."
                ;;
        esac
    done

    pause_for_user
}



# 3. Update Record
update_record() {
    local db_name="$1"
    local db_path="$DB_ROOT/$db_name"

    print_subheader "Update Record in Table"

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

    # Identify Primary Key column index if present
    local pk_index=1
    for ((i=0; i<${#pks[@]}; i++)); do
        if [[ "${pks[$i]}" == "PK" ]]; then
            pk_index=$((i + 1))
            break
        fi
    done
    local pk_col_name="${cols[$((pk_index - 1))]}"

    echo -e "Select search column to locate record to update:"
    for ((i=0; i<${#cols[@]}; i++)); do
        local tag=""
        if [[ "${pks[$i]}" == "PK" ]]; then
            tag=" (PRIMARY KEY - Recommended)"
        fi
        echo -e "  $((i + 1))) ${cols[$i]}$tag"
    done
    echo ""

    local search_col_idx=""
    while true; do
        print_prompt "Enter column number [1 - ${#cols[@]}] (Default $pk_index):"
        read -r search_col_idx
        search_col_idx="$(echo "$search_col_idx" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        if [[ -z "$search_col_idx" ]]; then
            search_col_idx="$pk_index"
            break
        fi

        if [[ "$search_col_idx" == "q" || "$search_col_idx" == "cancel" ]]; then
            return 0
        fi

        if validate_int_range "$search_col_idx" 1 "${#cols[@]}"; then
            break
        fi
    done

    local search_col_name="${cols[$((search_col_idx - 1))]}"
    print_prompt "Enter value for '$search_col_name' to search for:"
    read -r match_val
    match_val="$(echo "$match_val" | tr -d '\r')"

    # Find matching lines (line numbers)
    local match_lines=()
    while IFS= read -r line_num; do
        if [[ -n "$line_num" ]]; then
            match_lines+=("$line_num")
        fi
    done < <(awk -F: -v col="$search_col_idx" -v target="$match_val" '$col == target { print NR }' "$data_file")

    if [[ ${#match_lines[@]} -eq 0 ]]; then
        print_warning "No records found where $search_col_name = '$match_val'."
        pause_for_user
        return 0
    fi

    print_info "Found ${#match_lines[@]} record(s) matching your condition."

    # Process each matched record
    local temp_file
    temp_file=$(mktemp)
    cp "$data_file" "$temp_file"

    local updated_count=0

    for lnum in "${match_lines[@]}"; do
        local old_line
        old_line=$(sed -n "${lnum}p" "$data_file" | tr -d '\r')
        local -a old_vals
        IFS=':' read -ra old_vals <<< "$old_line"

        echo -e "\n Current Record (Row $lnum): "
        for ((k=0; k<${#cols[@]}; k++)); do
            echo -e "  ${cols[$k]}: ${old_vals[$k]}"
        done
        echo ""

        if ! prompt_confirmation "Do you want to update this record?" "y"; then
            print_info "Skipping row $lnum."
            continue
        fi

        local new_vals=()
        local aborted=0
        for ((c=0; c<${#cols[@]}; c++)); do
            local cidx=$((c + 1))
            local cname="${cols[$c]}"
            local ctype="${types[$c]}"
            local is_pk="${pks[$c]}"
            local cur_val="${old_vals[$c]}"

            while true; do
                print_prompt "New value for '$cname' [Current: '$cur_val'] (Press Enter to keep):"
                read -r new_input
                new_input="$(echo "$new_input" | tr -d '\r')"

                # Cancel
                if [[ "$new_input" == "q" || "$new_input" == "cancel" ]]; then
                    print_info "Update cancelled for this row."
                    aborted=1
                    break 2
                fi

                # If user pressed enter, keep current value
                if [[ -z "$new_input" ]]; then
                    new_vals+=("$cur_val")
                    break
                fi

                # Validate new value against constraints (excluding current line for PK uniqueness)
                if validate_column_value "$new_input" "$ctype" "$is_pk" "$cname" "$temp_file" "$cidx" "$lnum"; then
                    new_vals+=("$new_input")
                    break
                fi
                echo ""
            done
        done

        if [[ "$aborted" -eq 0 ]]; then
            # Construct updated line
            local updated_row=""
            for ((v=0; v<${#new_vals[@]}; v++)); do
                if [[ $v -eq 0 ]]; then
                    updated_row="${new_vals[$v]}"
                else
                    updated_row="$updated_row:${new_vals[$v]}"
                fi
            done

            # Replace line in temp_file using awk safely
            awk -v target_line="$lnum" -v new_content="$updated_row" '
                NR == target_line { print new_content; next }
                { print $0 }
            ' "$temp_file" > "${temp_file}.swp" && mv "${temp_file}.swp" "$temp_file"

            ((updated_count++))
        fi
    done

    if [[ "$updated_count" -gt 0 ]]; then
        mv "$temp_file" "$data_file"
        print_success "Successfully updated $updated_count record(s) in '$tbl'!"
    else
        rm -f "$temp_file"
        print_info "No records were modified."
    fi

    pause_for_user
}


# 4. Delete Record
delete_record() {
    local db_name="$1"
    local db_path="$DB_ROOT/$db_name"

    print_subheader "Delete Records from Table"

    if ! choose_table "$db_name"; then
        pause_for_user
        return 0
    fi
    local tbl="$SELECTED_TABLE"
    local schema_file="$db_path/$tbl.schema"
    local data_file="$db_path/$tbl.data"

    local col_line
    col_line=$(sed -n '1p' "$schema_file" | tr -d '\r')
    local -a cols
    IFS=':' read -ra cols <<< "$col_line"

    echo ""
    echo -e "Delete Options:"
    echo -e "  1) Delete by Condition (WHERE Column = Value)"
    echo -e "  2) Delete ALL Records (Truncate Table)"
    echo -e "  3) Cancel"
    echo ""

    local del_choice=""
    while true; do
        print_prompt "Choose deletion mode [1 - 3]:"
        read -r del_choice
        del_choice="$(echo "$del_choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        case "$del_choice" in
            1)
                # Delete by condition
                echo -e "\nSelect column to match for deletion:"
                for ((i=0; i<${#cols[@]}; i++)); do
                    echo -e "  $((i + 1))) ${cols[$i]}"
                done
                echo ""

                local del_col_idx=""
                while true; do
                    print_prompt "Enter column number [1 - ${#cols[@]}]:"
                    read -r del_col_idx
                    del_col_idx="$(echo "$del_col_idx" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
                    if validate_int_range "$del_col_idx" 1 "${#cols[@]}"; then
                        break
                    fi
                done

                local del_col_name="${cols[$((del_col_idx - 1))]}"
                print_prompt "Enter value of '$del_col_name' to delete:"
                read -r del_val
                del_val="$(echo "$del_val" | tr -d '\r')"

                local match_count
                match_count=$(awk -F: -v col="$del_col_idx" -v target="$del_val" '$col == target { count++ } END { print count+0 }' "$data_file")

                if [[ "$match_count" -eq 0 ]]; then
                    print_warning "No records found matching $del_col_name = '$del_val'."
                    break
                fi

                print_warning "Found $match_count record(s) matching $del_col_name = '$del_val'."
                if prompt_confirmation "Are you sure you want to delete these $match_count record(s)?" "n"; then
                    local temp_del
                    temp_del=$(mktemp)
                    awk -F: -v col="$del_col_idx" -v target="$del_val" '$col != target' "$data_file" > "$temp_del"
                    mv "$temp_del" "$data_file"
                    print_success "Successfully deleted $match_count record(s)."
                else
                    print_info "Deletion cancelled."
                fi
                break
                ;;
            2)
                # Truncate
                print_warning "You are about to delete ALL records in table '$tbl'!"
                if prompt_confirmation "Are you absolutely sure you want to empty the table?" "n"; then
                    > "$data_file"
                    print_success "Table '$tbl' has been truncated. All records deleted."
                else
                    print_info "Truncate cancelled."
                fi
                break
                ;;
            3|q|cancel)
                return 0
                ;;
            *)
                print_error "Invalid choice. Please choose 1, 2, or 3."
                ;;
        esac
    done

    pause_for_user
}


# Table Management Submenu
table_menu() {
    local db_name="$1"

    while true; do
        clear_terminal
        local options=(
            "Create Table"
            "List Tables"
            "Show Table Schema"
            "Drop Table"
            "Insert Record"
            "Select Records"
            "Update Record"
            "Delete Record"
            "Disconnect (Return to Main Menu)"
        )
        display_menu "Database: [$db_name] - Table & Data Management" "${options[@]}"

        print_prompt "Enter choice [1 - 9]:"
        read -r t_choice
        t_choice="$(echo "$t_choice" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"

        case "$t_choice" in
            1) create_table "$db_name" ;;
            2) list_tables "$db_name" ;;
            3) show_table_schema "$db_name" ;;
            4) drop_table "$db_name" ;;
            5) insert_record "$db_name" ;;
            6) select_records "$db_name" ;;
            7) update_record "$db_name" ;;
            8) delete_record "$db_name" ;;
            9|q|exit|quit)
                print_info "Disconnecting from database '$db_name'..."
                break
                ;;
            *)
                print_error "Invalid selection '$t_choice'. Please choose a number from 1 to 9."
                pause_for_user
                ;;
        esac
    done
}



