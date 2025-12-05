# 疑難排解指南

## Push 失敗常見問題

### 問題 1: "fatal: detected dubious ownership in repository"

**錯誤訊息：**
```
fatal: detected dubious ownership in repository at '/git/myproject.git'
To add an exception for this directory, call:
    git config --global --add safe.directory /git/myproject.git
```

**原因：** Git 安全機制檢測到 repository 的擁有者與當前用戶不同。

**解決方法：**

為所有用戶配置 safe.directory（重啟後會自動執行）：
```bash
docker exec git-server su -s /bin/bash antony -c "git config --global --add safe.directory '/git/*'"
```

或者為特定 repository 配置：
```bash
docker exec git-server su -s /bin/bash antony -c "git config --global --add safe.directory '/git/myproject.git'"
```

### 問題 2: "Permission denied" 或 SSH 認證失敗

**原因：** SSH key 未正確設定或權限錯誤。

**解決方法：**

1. 檢查 SSH key 是否存在：
```bash
docker exec git-server ls -la /home/antony/.ssh/
```

2. 重新添加 SSH public key：
```bash
# 在 Windows PowerShell 中執行
Get-Content $env:USERPROFILE\.ssh\id_rsa.pub | docker exec -i git-server bash -c "cat > /home/antony/.ssh/authorized_keys && chown antony:git /home/antony/.ssh/authorized_keys && chmod 600 /home/antony/.ssh/authorized_keys"
```

3. 檢查權限：
```bash
docker exec git-server bash -c "chown -R antony:git /home/antony/.ssh && chmod 700 /home/antony/.ssh && chmod 600 /home/antony/.ssh/authorized_keys"
```

### 問題 3: Repository 權限錯誤

**錯誤訊息：**
```
error: insufficient permission for adding an object to repository database
fatal: failed to write object
```

**原因：** Repository 目錄權限設定不正確。

**解決方法：**

修正 repository 權限：
```bash
docker exec git-server bash -c "chown -R git:git /git/myproject.git && chmod -R 775 /git/myproject.git && chmod -R g+rwxs /git/myproject.git"
```

## 手動建立 Repository 的完整步驟

**強烈建議使用內建腳本：**
```bash
docker exec git-server /usr/local/bin/init-shared-repo.sh myproject
```

**如果必須手動建立，請依序執行以下步驟：**

### 步驟 1: 建立 bare repository
```bash
docker exec git-server bash -c "cd /git && mkdir myproject.git && cd myproject.git && git init --bare --shared=group"
```

### 步驟 2: 設定權限
```bash
docker exec git-server bash -c "chown -R git:git /git/myproject.git && chmod -R 775 /git/myproject.git && chmod -R g+rwxs /git/myproject.git"
```

### 步驟 3: 配置 Git
```bash
docker exec git-server bash -c "cd /git/myproject.git && git config core.sharedRepository group"
```

### 步驟 4: 為每個用戶配置 safe.directory
```bash
# 為 antony 用戶
docker exec git-server su -s /bin/bash antony -c "git config --global --add safe.directory '/git/myproject.git'"

# 為 bob 用戶
docker exec git-server su -s /bin/bash bob -c "git config --global --add safe.directory '/git/myproject.git'"
```

或者使用萬用字元（推薦）：
```bash
docker exec git-server su -s /bin/bash antony -c "git config --global --add safe.directory '/git/*'"
```

## 檢查清單

在 push 之前，請確認：

- [ ] Repository 已正確建立（`ls -la /git/myproject.git`）
- [ ] 權限設定正確（owner: git:git, 775）
- [ ] 用戶在 git 群組中（`id username` 應該顯示 git 群組）
- [ ] SSH key 已正確設定
- [ ] safe.directory 已配置

## 快速診斷指令

```bash
# 檢查用戶資訊
docker exec git-server id antony

# 檢查 SSH 設定
docker exec git-server ls -la /home/antony/.ssh/

# 檢查 repository 權限
docker exec git-server ls -la /git/

# 檢查 Git 配置
docker exec git-server su -s /bin/bash antony -c "git config --global --list"

# 測試 SSH 連線
ssh -p 2222 antony@localhost

# 查看容器日誌
docker logs git-server --tail 50
```

## 最佳實踐

1. ✅ **永遠使用 `/usr/local/bin/init-shared-repo.sh` 建立 repository**
2. ✅ 透過 `manage-users.sh` 建立新用戶
3. ✅ 為用戶配置 SSH key 認證而非密碼
4. ✅ 定期備份 Docker volumes
5. ✅ 使用 `git config --global --add safe.directory '/git/*'` 避免重複配置
