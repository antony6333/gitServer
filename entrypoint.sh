#!/bin/bash

# 確保目錄存在且權限正確
mkdir -p /git
chown -R git:git /git

# 修正所有用戶的 .ssh 目錄權限和 Git 配置
# 遍歷所有 home 目錄下的用戶
for user_home in /home/*; do
    if [ -d "$user_home" ]; then
        username=$(basename "$user_home")
        
        # 檢查用戶是否存在，如果不存在則重新建立
        if ! id "$username" &>/dev/null; then
            echo "User $username not found in system, recreating..."
            # 重新建立用戶（使用與目錄相同的 UID 如果可能）
            adduser -D -s /usr/bin/git-shell -G git "$username" 2>/dev/null || true
            # 設定一個隨機密碼（用戶應該使用 SSH key，所以密碼不重要）
            echo "$username:$(date +%s | sha256sum | base64 | head -c 16)" | chpasswd
            echo "Recreated user: $username"
        fi
        
        ssh_dir="$user_home/.ssh"
        
        # 確保 .ssh 目錄存在
        if [ -d "$ssh_dir" ]; then
            # 修正 .ssh 目錄權限
            chmod 700 "$ssh_dir"
            chown "$username:git" "$ssh_dir"
            
            # 修正 authorized_keys 權限
            if [ -f "$ssh_dir/authorized_keys" ]; then
                chmod 600 "$ssh_dir/authorized_keys"
                chown "$username:git" "$ssh_dir/authorized_keys"
            fi
            
            echo "Fixed SSH permissions for user: $username"
        fi
        
        # 配置 Git safe.directory 為所有 /git 下的 repositories
        su -s /bin/bash "$username" -c "git config --global --add safe.directory '/git/*'" 2>/dev/null || true
        echo "Configured Git safe.directory for user: $username"
    fi
done

# 如果 SSH host keys 不存在，重新生成
if [ ! -f "/etc/ssh/ssh_host_rsa_key" ]; then
    ssh-keygen -A
fi

# 啟動 SSH 服務
echo "Starting SSH server..."
echo "Git Server is ready!"
echo "Timezone: $TZ"
echo "Locale: $LANG"
echo ""
echo "To manage users, run:"
echo "docker exec -it <container_name> manage-users.sh"

exec /usr/sbin/sshd -D -e
