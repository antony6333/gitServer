#!/bin/bash

echo "================================"
echo "Git Server User Management"
echo "================================"
echo ""
echo "1. Create new user"
echo "2. Delete user"
echo "3. Change user password"
echo "4. List all users"
echo "5. Add SSH public key for user"
echo "6. Exit"
echo ""
read -p "Select option [1-6]: " option

case $option in
    1)
        read -p "Enter username: " username
        if id "$username" &>/dev/null; then
            echo "User $username already exists!"
        else
            adduser -D -s /usr/bin/git-shell -G git "$username"
            read -s -p "Enter password for $username: " password
            echo ""
            echo "$username:$password" | chpasswd
            mkdir -p /home/$username/.ssh
            chmod 700 /home/$username/.ssh
            touch /home/$username/.ssh/authorized_keys
            chmod 600 /home/$username/.ssh/authorized_keys
            chown -R $username:$username /home/$username
            killall -HUP sshd 2>/dev/null || true
            echo "User $username created successfully and added to git group!"
        fi
        ;;
    2)
        read -p "Enter username to delete: " username
        if [ "$username" = "git" ]; then
            echo "Cannot delete default git user!"
        elif id "$username" &>/dev/null; then
            deluser "$username"
            rm -rf /home/$username
            killall -HUP sshd 2>/dev/null || true
            echo "User $username deleted successfully!"
        else
            echo "User $username does not exist!"
        fi
        ;;
    3)
        read -p "Enter username: " username
        if id "$username" &>/dev/null; then
            read -s -p "Enter new password for $username: " password
            echo ""
            echo "$username:$password" | chpasswd
            echo "Password changed successfully for $username!"
        else
            echo "User $username does not exist!"
        fi
        ;;
    4)
        echo ""
        echo "Current users:"
        echo "--------------------------------"
        awk -F: '$3 >= 1000 || $1 == "git" {print $1}' /etc/passwd
        echo "--------------------------------"
        ;;
    5)
        read -p "Enter username: " username
        if id "$username" &>/dev/null; then
            echo "Paste the SSH public key (press Enter twice when done):"
            echo "" > /tmp/pubkey.tmp
            while IFS= read -r line; do
                if [ -z "$line" ]; then
                    break
                fi
                echo "$line" >> /tmp/pubkey.tmp
            done
            cat /tmp/pubkey.tmp >> /home/$username/.ssh/authorized_keys
            chown $username:$username /home/$username/.ssh/authorized_keys
            rm /tmp/pubkey.tmp
            echo "SSH public key added for $username!"
        else
            echo "User $username does not exist!"
        fi
        ;;
    6)
        echo "Exiting..."
        exit 0
        ;;
    *)
        echo "Invalid option!"
        ;;
esac
