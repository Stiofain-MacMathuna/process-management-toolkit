# Process Management Toolkit

A Bash-based command-line utility for inspecting and managing system processes. This interactive script offers color-coded output, signal handling, logging, and export options — all wrapped in a user-friendly menu interface.

---

## Features

- View all system processes with color-coded status indicators
- Search for processes by username or binary name
- Send critical signals (e.g. SIGKILL, SIGTERM) to selected PIDs
- Display top CPU and memory-consuming processes
- Export reports to `.txt` files for later review
- Log all signal actions with timestamps
- Move or view log files directly from the menu
- Cancel any action mid-flow with `q` or `cancel`
- Toggle verbosity between `INFO` and `DEBUG` modes

---

## Requirements

- Bash 4+
- Unix-like OS (Linux, macOS)
- `ps`, `awk`, `sort`, `less`, `column` utilities installed

---

## Usage

```bash
chmod +x process_toolkit.sh
./process_toolkit.sh
```
You can also run:

```bash
./process_toolkit.sh --help
```

process-management-toolkit/
├── process_toolkit.sh       # Main script
├── LICENSE                  # MIT License
├── README.md                # Project overview
├── top_cpu.txt              # (Generated) CPU report
├── top_mem.txt              # (Generated) Memory report
└── signal_log_file.txt      # (Generated) Signal log

## Why This Project?

This project was built to strengthen my Bash scripting skills and demonstrate my ability to create practical, user-friendly CLI tools.
