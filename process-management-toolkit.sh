#!/bin/bash
# PROCESS MANAGEMENT TOOLKIT

# GLOBAL VARIABLES
logfile=""
verbosity="INFO"
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[0;33m'; BLUE='\033[0;34m'
MAGENTA='\033[0;35m'; CYAN='\033[0;36m'; RESET='\033[0m'
critical_signals=("SIGKILL" "SIGTERM" "SIGINT" "SIGSTOP" "SIGTSTP" "SIGCONT" "SIGQUIT")

# HELP FLAG
if [[ "$1" == "--help" ]]; then
    echo "Usage: ./process_toolkit.sh"
    echo "Interactive CLI for managing and inspecting system processes."
    echo "Options:"
    echo "  --help        Show this help message"
    exit 0
fi

# CLEANUP FUNCTION
cleanup() {
    echo -e "\nCaught SIGINT! Cleaning up..."
    true > "$logfile"
    exit 0
}
trap cleanup SIGINT

# CANCEL CHECK HELPER
check_cancel() {
    [[ "$1" == "q" || "$1" == "cancel" ]]
}

# LOGGING FUNCTION
log() {
    local level="$1"
    local message="$2"
    [[ "$level" == "$verbosity" || "$verbosity" == "DEBUG" ]] && echo "$message"
    echo "$(date) [$level] $message" >> "$logfile"
}

# LOG FILE SETUP
setup_log_file() {
    echo -e "\nDefault log file: signal_log_file.txt in current directory."
    read -rp "Append to default log file? (y/n): " answer
    check_cancel "$answer" && exit 0

    if [[ $answer =~ ^[Yy]$ ]]; then
        logfile="signal_log_file.txt"
        touch "$logfile"
        log INFO "Logging to $logfile"
    else
        while true; do
            read -rp "Enter directory path for new log file (or 'q' to cancel): " dir
            check_cancel "$dir" && exit 0
            [[ ! -d "$dir" ]] && echo "Directory doesn't exist." && continue
            read -rp "Enter filename (example.txt): " file
            check_cancel "$file" && exit 0
            logfile="$dir/$file"
            touch "$logfile" && log INFO "Logging to $logfile" && break
        done
    fi
}

# DISPLAY FUNCTIONS
display_processes() {
    local all_users="$1"
    local ps_cmd
    [[ "$all_users" == true ]] && ps_cmd="ps aux" || ps_cmd="ps -u $USER"

    $ps_cmd | awk -v RED="$RED" -v GREEN="$GREEN" -v YELLOW="$YELLOW" \
               -v BLUE="$BLUE" -v MAGENTA="$MAGENTA" -v CYAN="$CYAN" -v RESET="$RESET" '
    NR==1 {print; next}
    {
        stat = $8
        if (stat ~ /S/) stat = CYAN stat RESET
        else if (stat ~ /R/) stat = GREEN stat RESET
        else if (stat ~ /Z/) stat = YELLOW stat RESET
        else if (stat ~ /T/) stat = MAGENTA stat RESET
        else if (stat ~ /D/) stat = BLUE stat RESET
        else if (stat ~ /I/) stat = RED stat RESET
        $8 = stat
        print
    }' | column -t | less -S
}

display_top_cpu() {
    echo -e "\nTop 10 CPU-consuming processes:"
    ps aux | awk 'NR>1' | sort -nrk 3 | head -n 10 | tee top_cpu.txt | column -t | less -S
    log INFO "Exported top CPU report to top_cpu.txt"
}

display_top_mem() {
    echo -e "\nTop 10 memory-consuming processes:"
    ps aux | awk 'NR>1' | sort -nrk 4 | head -n 10 | tee top_mem.txt | column -t | less -S
    log INFO "Exported top memory report to top_mem.txt"
}

search_process() {
    read -rp "Enter username or binary name to search (or 'q' to cancel): " searchinput
    check_cancel "$searchinput" && return
    local result
    result=$(ps aux | grep "$searchinput" | grep -v grep)
    if [[ -z "$result" ]]; then
        echo "No results found for '$searchinput'."
        return
    fi
    echo "$result" | column -t | less -S
    interactive_signal_prompt "$result"
}

# SIGNAL FUNCTIONS
send_signal() {
    echo "Available critical signals: ${critical_signals[*]}"
    read -rp "Enter signal to send (or 'q' to cancel): " user_signal
    check_cancel "$user_signal" && return
    signal=$(echo "$user_signal" | tr '[:lower:]' '[:upper:]')

    if [[ ! " ${critical_signals[*]} " =~ " $signal " ]]; then
        echo "Invalid signal."
        return
    fi

    read -rp "Enter PID to send $signal to (or 'q' to cancel): " pid
    check_cancel "$pid" && return

    if kill -"$signal" "$pid" 2>/dev/null; then
        log INFO "Signal $signal sent to PID $pid."
    else
        log ERROR "Failed to send signal $signal to PID $pid."
    fi
}

interactive_signal_prompt() {
    local results="$1"
    echo -e "\nWould you like to send a signal to a process from the search results? (y/n or 'q' to cancel)"
    read -r answer
    check_cancel "$answer" && return
    [[ $answer =~ ^[Yy]$ ]] || return
    echo "$results" | awk '{print $2, $1}' 
    read -rp "Enter PID from above to send a signal (or 'q' to cancel): " pid
    check_cancel "$pid" && return
    send_signal_interactive "$pid"
}

send_signal_interactive() {
    local pid="$1"
    echo "Available critical signals: ${critical_signals[*]}"
    read -rp "Enter signal to send (or 'q' to cancel): " user_signal
    check_cancel "$user_signal" && return
    signal=$(echo "$user_signal" | tr '[:lower:]' '[:upper:]')
    if [[ ! " ${critical_signals[*]} " =~ " $signal " ]]; then
        echo "Invalid signal."
        return
    fi
    if kill -"$signal" "$pid" 2>/dev/null; then
        log INFO "Signal $signal sent to PID $pid."
    else
        log ERROR "Failed to send signal $signal to PID $pid."
    fi
}

# LOG FILE MANAGEMENT
view_log() {
    [[ -s "$logfile" ]] && cat "$logfile" || echo "Log file is empty."
}

move_log_file() {
    read -rp "Enter new directory for log file (or 'q' to cancel): " dir
    check_cancel "$dir" && return
    [[ ! -d "$dir" ]] && echo "Directory doesn't exist." && return
    new_path="$dir/$(basename "$logfile")"
    mv "$logfile" "$new_path" && logfile="$new_path" && log INFO "Log moved to $logfile"
}

# MENU FUNCTION
show_menu() {
    echo -e "\nProcess Management Toolkit Menu:"
    echo "1. View all processes (all users)"
    echo "2. Search processes (user/binary) + send signal"
    echo "3. Send signal to PID"
    echo "4. View top CPU-consuming processes"
    echo "5. View top memory-consuming processes"
    echo "6. View log file"
    echo "7. Move log file"
    echo "8. Toggle verbosity (INFO/DEBUG)"
    echo "9. Quit"
}

# MAIN PROGRAM
echo "Welcome to the Process Management Toolkit!"
setup_log_file

while true; do
    show_menu
    read -rp "Choose an option: " choice
    case $choice in
        1) display_processes true ;;
        2) search_process ;;
        3) send_signal ;;
        4) display_top_cpu ;;
        5) display_top_mem ;;
        6) view_log ;;
        7) move_log_file ;;
        8) [[ "$verbosity" == "INFO" ]] && verbosity="DEBUG" || verbosity="INFO"
           echo "Verbosity set to $verbosity" ;;
        9) echo "Exiting..."; true > "$logfile"; break ;;
        *) echo "Invalid option. Type 1–9 or 'q'" ;;
    esac
done