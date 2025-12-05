<<<<<<< HEAD
# Git Server with SSH Access

基於 alpine/git 的 Docker Git Server，支援 SSH 存取，使用台灣時區和 UTF-8 編碼。

## 功能特點

- ✅ 基於 alpine/git 映像檔
- ✅ SSH 存取支援
- ✅ 台灣時區 (Asia/Taipei)
- ✅ UTF-8 字符編碼
- ✅ 持久化儲存 (Git repositories 和使用者資料)
- ✅ 用戶管理工具 (新增/刪除用戶、設定密碼)
- ✅ **自動恢復用戶帳號** - container 重建後自動重新建立用戶
- ✅ Container 重啟/重建後資料完全保留

## 快速開始

### 1. 建立並啟動 Git Server

```bash
docker-compose up -d --build
```

### 2. 查看容器狀態

```bash
docker-compose ps
```

### 3. 管理用戶

進入用戶管理介面：

```bash
docker exec -it git-server manage-users.sh
```

管理選項：
1. 建立新用戶
2. 刪除用戶
3. 修改用戶密碼
4. 列出所有用戶
5. 為用戶新增 SSH 公鑰
6. 離開

### 4. 建立 Git Repository

建立共享的 bare repository，讓所有用戶都可以存取：

#### 方法一：使用內建腳本（推薦）

```bash
# 使用內建腳本建立共享 repository
docker exec git-server /usr/local/bin/init-shared-repo.sh myproject

# 腳本會自動：
# - 建立 bare repository
# - 設定正確的權限 (git:git, 775)
# - 啟用群組共享模式
# - 所有 git 群組的用戶都可以存取
```

#### 方法二：手動建立（需要額外步驟）

**步驟 1: 建立 repository**

```bash
# 進入容器
docker exec -it git-server bash

# 建立新的 bare repository（所有 git 群組用戶都可存取）
cd /git
mkdir myproject.git
cd myproject.git
git init --bare --shared=group
chown -R git:git /git/myproject.git
chmod -R 775 /git/myproject.git
chmod -R g+rwxs /git/myproject.git
exit
```

或使用一行指令：

```bash
docker exec git-server bash -c "cd /git && mkdir myproject.git && cd myproject.git && git init --bare --shared=group && chown -R git:git /git/myproject.git && chmod -R 775 /git/myproject.git && chmod -R g+rwxs /git/myproject.git"
```

**步驟 2: 為每個用戶配置 safe.directory（重要！）**

手動建立的 repository 需要為每個用戶配置 Git safe.directory，否則 push 會失敗。

```bash
# 為 antony 用戶配置（以 antony 為例，替換成你的用戶名）
docker exec git-server su -s /bin/bash antony -c "git config --global --add safe.directory '/git/myproject.git'"

# 或使用萬用字元，一次性允許所有 /git 下的 repositories（推薦）
docker exec git-server su -s /bin/bash antony -c "git config --global --add safe.directory '/git/*'"
```

**說明：**
- `--shared=group`：允許同組用戶讀寫存取
- `chown -R git:git`：設定所有者和群組為 git
- `chmod -R 775`：設定權限讓同組用戶可以讀寫執行
- `chmod -R g+rwxs`：設定 setgid，讓新建立的檔案繼承群組
- `safe.directory`：信任此 repository，避免 Git 安全檢查錯誤
- **所有在 git 群組的用戶都可以 push/pull 此 repository**

**⚠️ 注意：** 手動建立容易遺漏步驟導致 push 失敗，強烈建議使用方法一的內建腳本。

## 使用方式

### 透過 SSH 存取 Git Repository

預設用戶是 `git`，密碼也是 `git`（建議修改）。

#### 使用密碼認證：

```bash
# Clone repository (使用您建立的用戶名稱，例如 antony)
git clone ssh://antony@localhost:2222/git/myproject.git
```

#### 使用 SSH Key 認證：

1. 生成 SSH key（如果還沒有）：
```bash
ssh-keygen -t rsa -b 4096 -C "your_email@example.com"
```

2. 將公鑰新增到用戶：
```bash
docker exec -it git-server manage-users.sh
# 選擇選項 5，輸入用戶名 (例如 antony)，然後貼上你的公鑰內容
```

3. 測試 SSH 連線：
```bash
ssh -p 2222 antony@localhost
```

4. Clone repository：
```bash
git clone ssh://antony@localhost:2222/git/myproject.git
```

### 修改用戶密碼

```bash
docker exec -it git-server manage-users.sh
# 選擇選項 3，輸入用戶名，然後輸入新密碼
```

**注意：** git 用戶已被封鎖無法透過 SSH 登入，請建立新用戶使用。

### 建立多個用戶

每個開發者可以有自己的帳號：

```bash
docker exec -it git-server manage-users.sh
# 選擇選項 1 建立新用戶
```

**重要：** 所有透過 `manage-users.sh` 建立的用戶都會自動加入 `git` 群組，因此可以存取所有共享的 repositories。

### 多用戶協作範例

假設有兩個開發者 Alice 和 Bob：

```bash
# 建立 Alice 帳號
docker exec -it git-server manage-users.sh
# 選擇 1，輸入 alice，設定密碼

# 建立 Bob 帳號
docker exec -it git-server manage-users.sh
# 選擇 1，輸入 bob，設定密碼

# 建立共享 repository
docker exec git-server /usr/local/bin/init-shared-repo.sh project-team

# Alice 和 Bob 都可以 clone 和 push
git clone ssh://alice@localhost:2222/git/project-team.git
git clone ssh://bob@localhost:2222/git/project-team.git
```

## 進階設定

### 修改 SSH 端口

編輯 `docker-compose.yml`，修改 ports 設定：

```yaml
ports:
  - "你的端口:22"
```

### 備份資料

所有資料都儲存在 Docker volumes 中：

```bash
# 備份 Git repositories
docker run --rm -v gitserver_git-repos:/data -v D:/backup:/backup alpine tar czf /backup/git-repos-backup.tar.gz -C /data .

# 備份 SSH 設定
docker run --rm -v gitserver_git-ssh:/data -v D:/backup:/backup alpine tar czf /backup/git-ssh-backup.tar.gz -C /data .
```

### 還原資料

```bash
# 還原 Git repositories
docker run --rm -v gitserver_git-repos:/data -v D:/backup:/backup alpine tar xzf /backup/git-repos-backup.tar.gz -C /data

# 還原 SSH 設定
docker run --rm -v gitserver_git-ssh:/data -v D:/backup:/backup alpine tar xzf /backup/git-ssh-backup.tar.gz -C /data
```

## 疑難排解

### 查看日誌

```bash
docker-compose logs -f
```

### 進入容器

```bash
docker exec -it git-server bash
```

### 檢查 SSH 服務

```bash
docker exec -it git-server ps aux | grep sshd
```

### 測試 SSH 連線

```bash
# 使用任何已建立的用戶 (git 用戶已被封鎖)
ssh -p 2222 antony@localhost

# 或使用 IP
ssh -p 2222 antony@127.0.0.1

# 詳細模式查看連線資訊
ssh -p 2222 -v antony@127.0.0.1
```

## 停止和移除

```bash
# 停止服務
docker-compose down

# 停止服務並移除 volumes（會刪除所有資料！）
docker-compose down -v
```

## 安全建議

1. ✅ 修改預設的 git 用戶密碼
2. ✅ 使用 SSH key 認證而非密碼
3. ✅ 定期備份 Git repositories
4. ✅ 限制網路存取（使用防火牆規則）
5. ✅ 定期更新 Docker 映像檔
6. ✅ 為每個開發者建立獨立帳號

## 授權

MIT License
=======
# gitServer
以alpine/git的image製作一個GIT server，使用台灣的時區設定，字符編碼使用utf-8, user可以使用ssh來存取git repository，git server管理人員可以隨時調整ssh的帳號(新增或刪除)、設置用戶密碼，並且git repository與ssh帳號資料不會因為container重啟而消失
>>>>>>> 4dce046b68e70a6a06e24f2557fb9b46393babd4
