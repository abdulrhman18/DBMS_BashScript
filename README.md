# Bash Database Management System (DBMS)

A lightweight, robust, menu-driven Relational Database Management System developed entirely in Bash for Linux (Red Hat Enterprise Linux, CentOS, Rocky Linux, Fedora, Ubuntu, Debian).

---

## 📋 Features

- **Database Management:** Create Database, List Databases, Connect to Database, Drop Database.
- **Table & Schema Management:** Create Table, List Tables, Show Table Schema, Drop Table.
- **Data Manipulation (CRUD):**
  - **Insert:** Real-time type validation (`int` vs `string`) and Primary Key constraint enforcement (NOT NULL & UNIQUE).
  - **Select:** Query All Records, Filter by Condition (`WHERE col = val`), or Project Specific Columns.
  - **Update:** Locate records and update values with full constraint checking and atomic file swapping.
  - **Delete:** Conditional record deletion or table truncation.
- **Defensive Input Validation:** Every user input is strictly validated (naming rules, type rules, delimiter protection, range checks) with informative error messages and guidance hints.
- **Formatted Tabular Display:** SQL-like ASCII table rendering using dynamic AWK column width calculation.

---

## 💻 System Requirements

- **Operating System:** Red Hat Enterprise Linux (RHEL 7, 8, 9), CentOS, Rocky Linux, Fedora, or any POSIX-compliant Linux distribution.
- **Shell:** GNU Bash (version 4.0 or newer).
- **Core Utilities:** Standard Linux utilities (`gawk`, `sed`, `grep`, `cut`, `mktemp`). No third-party packages or root/sudo privileges required.

---

## 🚀 Quick Start (Running on Red Hat)

1. **Extract the archive (if not already extracted):**
   ```bash
   tar -xzf bash-dbms-redhat.tar.gz
   cd bash-dbms
   ```

2. **Grant execution permissions:**
   ```bash
   chmod +x main.sh tests/*.sh
   ```

3. **Launch the application:**
   ```bash
   ./main.sh
   ```

---

## 📁 Project Architecture

```
bash-dbms/
├── main.sh                  # Entry point & menu loop
├── README.md                # Project documentation
├── lib/
│   ├── ui.sh                # Message printing, ASCII table drawer & UI helpers
│   └── validators.sh        # Defensive input validation engine
├── modules/
│   ├── db_ops.sh            # Database lifecycle operations
│   ├── table_ops.sh         # Table schema & metadata operations
│   └── record_ops.sh        # CRUD operations (Insert, Select, Update, Delete)
├── databases/               # Database storage directory
└── tests/
    └── test_dbms.sh         # Automated test suite (26 assertions)
```
