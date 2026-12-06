# Bash DBMS

A lightweight, menu-driven relational database management system written entirely in Bash.
Databases are directories, tables are plain-text files, and every user input is validated
before it touches the data.

![Shell](https://img.shields.io/badge/shell-bash%204.0%2B-blue)
![Platform](https://img.shields.io/badge/platform-Linux-lightgrey)
![Dependencies](https://img.shields.io/badge/dependencies-none-brightgreen)

---

## Table of Contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [Input Rules](#input-rules)
- [Storage Format](#storage-format)
- [Project Structure](#project-structure)
- [Limitations](#limitations)

---

## Features

**Database management**
- Create, list, connect to, and drop databases.
- Dropping requires typing the exact database name to confirm, and path-traversal names
  (`..`, `../x`, `a/b`) are rejected.

**Table and schema management**
- Create tables with 1 to 50 columns, each typed `int` or `string`.
- Exactly one primary key per table.
- List tables (columns, record count, primary key) and inspect a table's schema.
- Drop tables with confirmation.

**Data manipulation (CRUD)**
- **Insert:** per-column type validation and primary key enforcement (NOT NULL and UNIQUE).
- **Select:** all records, filtered by condition (`WHERE column = value`), or projected to chosen columns.
- **Update:** locate a record and change values with full constraint checking. Press
  `Enter` to keep a current value. Files are replaced atomically.
- **Delete:** delete by condition, or truncate the whole table.

**Defensive input handling**
- Strict validation of names, numbers, and menu choices, with a specific error message and a hint for each failure.
- `q` or `cancel` aborts any prompt.
- Clean exit on `Ctrl+C`, and on end of input (`Ctrl+D` or piped input running out) instead of looping.

**Formatted output**
- SQL-style ASCII tables with column widths computed dynamically using AWK.

---

## Requirements

| Requirement | Details |
|---|---|
| OS | Any Linux distribution (RHEL 7/8/9, CentOS, Rocky, Fedora, Ubuntu, Debian) |
| Shell | GNU Bash 4.0 or newer |
| Privileges | None. No root or sudo needed |

---

## Installation

```bash
cd YourPath/DBMS_BashScript
chmod +x main.sh
```

## Usage

Start the application:

```bash
./main.sh
```

### Main menu

```
1) Create Database
2) List Databases
3) Connect to Database
4) Drop Database
5) Help & Input Guidelines
6) Exit
```

### Database menu (after connecting)

```
1) Create Table              6) Select Records
2) List Tables               7) Update Record
3) Show Table Schema         8) Delete Record
4) Drop Table                9) Disconnect (Return to Main Menu)
5) Insert Record
```

### Example session

1. `1` Create Database, then enter `shop`.
2. `3` Connect to Database, then choose `shop`.
3. `1` Create Table: name `items`, 2 columns: `id` (int), `name` (string), primary key `id`.
4. `5` Insert Record: `id = 7`, `name = Widget`.
5. `6` Select Records, then choose *all records*:

```
+-----+--------+
| id  | name   |
+-----+--------+
| 7   | Widget |
+-----+--------+
1 row(s) in set
```

Databases and tables can be chosen by number or by exact name.

---

## Input Rules

### Names (databases, tables, columns)

- Start with a letter (`a-z`, `A-Z`).
- Contain only letters, digits, and underscores.
- Maximum 64 characters.
- No spaces or symbols.
- Must not be a reserved word: `schema`, `data`, `meta`, `temp`, `databases`, `tables`,
  `cancel`, `quit`, `exit`, `null`, `select`, `insert`, `update`, `delete`, `drop`, `create`.
- Column names must be unique within a table.

### Data types

| Type | Accepts |
|---|---|
| `int` | Whole numbers only, positive or negative, e.g. `0`, `42`, `-7`, `100`. Leading zeros (`007`), signs like `+5`, decimals (`3.5`), and exponents (`1e3`) are rejected. |
| `string` | Any text that does not contain `:` |

An empty value is allowed in non-key columns.

### Primary keys

- Exactly one per table.
- Cannot be empty.
- Must be unique. Comparison is textual, so `01` and `1` are different values.

### Menu numbers

Numbers are typed without leading zeros (`8`, not `08`).

### Shortcuts

| Key | Action |
|---|---|
| `q` / `cancel` | Cancel the current prompt |
| `Enter` (during update) | Keep the current value |
| `Ctrl+C` | Exit cleanly at any time |

---

## Storage Format

Everything lives under `databases/`:

```
databases/
└── shop/                 # one directory per database
    ├── items.schema      # table definition
    └── items.data        # table records
```

**Schema file**: three colon-separated lines (names, types, constraints):

```
id:name
int:string
PK:none
```

**Data file**: one record per line, values separated by `:`:

```
7:Widget
8:Gadget
```

This is why the colon is forbidden inside values.

---

## Project Structure

```
bash-dbms/
├── main.sh                  # Entry point and main menu loop
├── README.md                # Project documentation
├── lib/
│   ├── ui.sh                # Message helpers, menus, ASCII table renderer
│   └── validators.sh        # Input validation and guided prompts
├── modules/
│   ├── db_ops.sh            # Database lifecycle operations
│   ├── table_ops.sh         # Table schema and lifecycle operations
│   └── record_ops.sh        # Database menu and CRUD operations
├── databases/               # Database storage (created on first run)
└── tests/
    └── test_dbms.sh         # Automated test suite
```

---

## Limitations

- Only two column types: `int` and `string`.
- No joins, `ALTER TABLE`, or secondary indexes.
- One primary key per table, with no foreign keys.
- Values cannot contain `:`.
- Not designed for concurrent multi-user access.
