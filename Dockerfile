FROM alpine/git:latest

# 安裝 openssh-server 和其他必要工具
RUN apk update && \
    apk add --no-cache openssh-server openssh-keygen tzdata bash && \
    rm -rf /var/cache/apk/*

# 設定台灣時區
ENV TZ=Asia/Taipei
RUN ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && echo $TZ > /etc/timezone

# 設定 UTF-8 編碼
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

# 創建必要的目錄
RUN mkdir -p /var/run/sshd && \
    mkdir -p /git && \
    mkdir -p /root/.ssh

# SSH 配置
RUN sed -i 's/#PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config && \
    sed -i 's/#PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config && \
    sed -i 's/#PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config && \
    sed -i 's/#PermitEmptyPasswords.*/PermitEmptyPasswords no/' /etc/ssh/sshd_config && \
    echo "DenyUsers git" >> /etc/ssh/sshd_config

# 創建 git 用戶
RUN adduser -D -s /usr/bin/git-shell git && \
    echo "git:git" | chpasswd && \
    mkdir -p /home/git/.ssh && \
    chmod 700 /home/git/.ssh && \
    touch /home/git/.ssh/authorized_keys && \
    chmod 600 /home/git/.ssh/authorized_keys && \
    chown -R git:git /home/git

# 設置 git 目錄權限
RUN chown -R git:git /git

# 生成 SSH host keys
RUN ssh-keygen -A

# 複製管理腳本
COPY manage-users.sh /usr/local/bin/manage-users.sh
COPY init-shared-repo.sh /usr/local/bin/init-shared-repo.sh
RUN dos2unix /usr/local/bin/manage-users.sh 2>/dev/null || sed -i 's/\r$//' /usr/local/bin/manage-users.sh
RUN dos2unix /usr/local/bin/init-shared-repo.sh 2>/dev/null || sed -i 's/\r$//' /usr/local/bin/init-shared-repo.sh
RUN chmod +x /usr/local/bin/manage-users.sh
RUN chmod +x /usr/local/bin/init-shared-repo.sh

# 複製啟動腳本
COPY entrypoint.sh /entrypoint.sh
RUN dos2unix /entrypoint.sh 2>/dev/null || sed -i 's/\r$//' /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 22

VOLUME ["/git", "/home/git/.ssh"]

ENTRYPOINT ["/entrypoint.sh"]
