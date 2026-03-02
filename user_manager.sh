#!/bin/bash

# ============================================
#   Linux User Management System
#   Author: VineethGongati
#   Description: Automates creating, deleting
#   and managing Linux users with logging
# ============================================

# --- Colors ---
GREEN="\e[32m"
YELLOW="\e[33m"
RED="\e[31m"
BLUE="\e[34m"
BOLD="\e[1m"
RESET="\e[0m"

# --- Log File ---
LOG_FILE="user_management.log"

# ============================================
# FUNCTIONS
# ============================================

# --- Divider ---
divider() {
    echo -e "${BLUE}============================================${RESET}"
}

# --- Log every action ---
log_action() {
    local MESSAGE=$1
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $MESSAGE" >> "$LOG_FILE"
}

# --- Check if script is run as root ---
check_root() {
    if [ "$EUID" -ne 0 ]; then
        echo -e "${RED}❌ Error: Please run this script as root!${RESET}"
        echo -e "${YELLOW}Run: sudo bash user_manager.sh${RESET}"
        exit 1
    fi
}

# --- Validate username ---
validate_username() {
    local USERNAME=$1
    if [[ ! "$USERNAME" =~ ^[a-z][a-z0-9_-]{2,15}$ ]]; then
        echo -e "${RED}❌ Invalid username!${RESET}"
        echo -e "${YELLOW}Rules:
  - Must start with a letter
  - Only lowercase letters, numbers, _ or -
  - Between 3 and 16 characters${RESET}"
        return 1
    fi
    return 0
}

# --- Check if user exists ---
user_exists() {
    id "$1" &>/dev/null
    return $?
}

# ============================================
# MENU OPTIONS
# ============================================

# --- 1. Create New User ---
create_user() {
    echo ""
    echo -e "${BOLD}--- CREATE NEW USER ---${RESET}"
    echo ""

    # Get username
    read -p "  Enter username: " USERNAME

    # Validate username
    if ! validate_username "$USERNAME"; then
        return
    fi

    # Check if user already exists
    if user_exists "$USERNAME"; then
        echo -e "${RED}❌ User '$USERNAME' already exists!${RESET}"
        log_action "FAILED: Tried to create existing user '$USERNAME'"
        return
    fi

    # Create the user
    useradd -m -s /bin/bash "$USERNAME"

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ User '$USERNAME' created successfully!${RESET}"
        echo ""

        # Set password
        echo -e "${YELLOW}  Now set a password for '$USERNAME':${RESET}"
        passwd "$USERNAME"

        log_action "SUCCESS: Created user '$USERNAME'"
        echo ""
        echo -e "${GREEN}✅ User '$USERNAME' is ready to use!${RESET}"
        echo -e "  Home folder created at: ${BLUE}/home/$USERNAME${RESET}"
    else
        echo -e "${RED}❌ Failed to create user '$USERNAME'${RESET}"
        log_action "FAILED: Could not create user '$USERNAME'"
    fi
}

# --- 2. Delete User ---
delete_user() {
    echo ""
    echo -e "${BOLD}--- DELETE USER ---${RESET}"
    echo ""

    read -p "  Enter username to delete: " USERNAME

    # Check if user exists
    if ! user_exists "$USERNAME"; then
        echo -e "${RED}❌ User '$USERNAME' does not exist!${RESET}"
        log_action "FAILED: Tried to delete non-existent user '$USERNAME'"
        return
    fi

    # Safety check - dont delete root
    if [ "$USERNAME" = "root" ]; then
        echo -e "${RED}❌ Cannot delete root user!${RESET}"
        log_action "FAILED: Tried to delete root user"
        return
    fi

    # Confirm deletion
    echo -e "${YELLOW}⚠️  Are you sure you want to delete '$USERNAME'?${RESET}"
    echo -e "${YELLOW}   This will also delete their home folder!${RESET}"
    read -p "  Type YES to confirm: " CONFIRM

    if [ "$CONFIRM" = "YES" ]; then
        userdel -r "$USERNAME" 2>/dev/null
        echo -e "${GREEN}✅ User '$USERNAME' deleted successfully!${RESET}"
        log_action "SUCCESS: Deleted user '$USERNAME'"
    else
        echo -e "${YELLOW}❌ Deletion cancelled.${RESET}"
        log_action "CANCELLED: Deletion of user '$USERNAME' cancelled"
    fi
}

# --- 3. List All Users ---
list_users() {
    echo ""
    echo -e "${BOLD}--- ALL USERS ON THIS SYSTEM ---${RESET}"
    echo ""

    echo -e "${BLUE}  System Users (ID below 1000):${RESET}"
    awk -F: '$3 < 1000 {printf "   %-20s ID: %s\n", $1, $3}' /etc/passwd

    echo ""
    echo -e "${GREEN}  Regular Users (ID 1000 and above):${RESET}"
    awk -F: '$3 >= 1000 && $1 != "nobody" {printf "   %-20s ID: %s\n", $1, $3}' /etc/passwd

    log_action "INFO: Listed all users"
}

# --- 4. Change Password ---
change_password() {
    echo ""
    echo -e "${BOLD}--- CHANGE USER PASSWORD ---${RESET}"
    echo ""

    read -p "  Enter username: " USERNAME

    if ! user_exists "$USERNAME"; then
        echo -e "${RED}❌ User '$USERNAME' does not exist!${RESET}"
        log_action "FAILED: Tried to change password for non-existent user '$USERNAME'"
        return
    fi

    echo -e "${YELLOW}  Setting new password for '$USERNAME':${RESET}"
    passwd "$USERNAME"

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Password changed successfully!${RESET}"
        log_action "SUCCESS: Changed password for '$USERNAME'"
    else
        echo -e "${RED}❌ Failed to change password!${RESET}"
        log_action "FAILED: Could not change password for '$USERNAME'"
    fi
}

# --- 5. View User Details ---
view_user() {
    echo ""
    echo -e "${BOLD}--- USER DETAILS ---${RESET}"
    echo ""

    read -p "  Enter username: " USERNAME

    if ! user_exists "$USERNAME"; then
        echo -e "${RED}❌ User '$USERNAME' does not exist!${RESET}"
        return
    fi

    echo ""
    divider
    echo -e "  ${BOLD}Details for: ${BLUE}$USERNAME${RESET}"
    divider

    # Get user info
    USER_INFO=$(grep "^$USERNAME:" /etc/passwd)
    USER_ID=$(echo "$USER_INFO" | cut -d: -f3)
    GROUP_ID=$(echo "$USER_INFO" | cut -d: -f4)
    HOME_DIR=$(echo "$USER_INFO" | cut -d: -f6)
    SHELL=$(echo "$USER_INFO" | cut -d: -f7)

    echo -e "  Username  : ${GREEN}$USERNAME${RESET}"
    echo -e "  User ID   : $USER_ID"
    echo -e "  Group ID  : $GROUP_ID"
    echo -e "  Home Dir  : $HOME_DIR"
    echo -e "  Shell     : $SHELL"
    echo ""
    echo -e "  Groups    : $(groups $USERNAME)"
    divider

    log_action "INFO: Viewed details for '$USERNAME'"
}

# --- 6. View Logs ---
view_logs() {
    echo ""
    echo -e "${BOLD}--- ACTION LOGS ---${RESET}"
    echo ""

    if [ ! -f "$LOG_FILE" ]; then
        echo -e "${YELLOW}  No logs found yet.${RESET}"
        return
    fi

    echo -e "${BLUE}  Last 20 actions:${RESET}"
    echo ""
    tail -20 "$LOG_FILE" | while read line; do
        if [[ "$line" == *"SUCCESS"* ]]; then
            echo -e "  ${GREEN}$line${RESET}"
        elif [[ "$line" == *"FAILED"* ]]; then
            echo -e "  ${RED}$line${RESET}"
        else
            echo -e "  ${YELLOW}$line${RESET}"
        fi
    done
}

# ============================================
# MAIN MENU
# ============================================

main_menu() {
    while true; do
        echo ""
        divider
        echo -e "${BOLD}       LINUX USER MANAGEMENT SYSTEM${RESET}"
        divider
        echo -e "  ${GREEN}1.${RESET} Create New User"
        echo -e "  ${GREEN}2.${RESET} Delete User"
        echo -e "  ${GREEN}3.${RESET} List All Users"
        echo -e "  ${GREEN}4.${RESET} Change User Password"
        echo -e "  ${GREEN}5.${RESET} View User Details"
        echo -e "  ${GREEN}6.${RESET} View Action Logs"
        echo -e "  ${RED}7.${RESET} Exit"
        divider
        read -p "  Enter your choice (1-7): " CHOICE

        case $CHOICE in
            1) create_user ;;
            2) delete_user ;;
            3) list_users ;;
            4) change_password ;;
            5) view_user ;;
            6) view_logs ;;
            7)
                echo ""
                echo -e "${GREEN}✅ Goodbye Vineeth!${RESET}"
                echo ""
                exit 0
                ;;
            *)
                echo -e "${RED}❌ Invalid choice! Please enter 1-7${RESET}"
                ;;
        esac
    done
}

# ============================================
# START
# ============================================
check_root
log_action "INFO: User Management System started"
main_menu
