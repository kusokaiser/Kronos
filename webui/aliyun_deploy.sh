#!/bin/bash

# Kronos股票预测系统阿里云快速部署脚本
# 支持Docker和传统两种部署方式

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 日志函数
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# 显示帮助信息
show_help() {
    echo "Kronos股票预测系统阿里云快速部署脚本"
    echo ""
    echo "用法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  -m, --mode MODE     部署模式: docker (默认) 或 traditional"
    echo "  -d, --domain DOMAIN 设置域名 (可选)"
    echo "  -s, --ssl           启用SSL证书 (需要域名)"
    echo "  -h, --help          显示此帮助信息"
    echo ""
    echo "示例:"
    echo "  $0                           # 使用Docker模式部署"
    echo "  $0 -m traditional            # 使用传统模式部署"
    echo "  $0 -d example.com -s         # 使用Docker模式部署，设置域名并启用SSL"
}

# 检查是否以root权限运行
check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "此脚本需要root权限运行"
        exit 1
    fi
}

# 检测操作系统
detect_os() {
    if [[ -f /etc/debian_version ]]; then
        OS="debian"
        log_info "检测到Debian/Ubuntu系统"
    elif [[ -f /etc/redhat-release ]]; then
        OS="redhat"
        log_info "检测到CentOS/RHEL系统"
    else
        log_error "不支持的操作系统"
        exit 1
    fi
}

# 检查网络连接
check_network() {
    log_info "检查网络连接..."
    if ! ping -c 1 google.com &> /dev/null; then
        log_warn "无法连接到互联网，请检查网络设置"
    fi
}

# 获取服务器IP
get_server_ip() {
    SERVER_IP=$(curl -s ifconfig.me)
    log_info "服务器公网IP: $SERVER_IP"
}

# 安装Docker
install_docker() {
    log_step "安装Docker和Docker Compose..."
    
    if command -v docker &> /dev/null; then
        log_info "Docker已安装"
    else
        log_info "正在安装Docker..."
        
        if [[ "$OS" == "debian" ]]; then
            # Debian/Ubuntu
            apt-get update
            apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release
            
            # 添加Docker官方GPG密钥
            curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
            
            # 设置稳定版仓库
            echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
            
            # 安装Docker Engine
            apt-get update
            apt-get install -y docker-ce docker-ce-cli containerd.io
            
            # 安装Docker Compose
            curl -L "https://github.com/docker/compose/releases/download/v2.12.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
            chmod +x /usr/local/bin/docker-compose
        else
            # CentOS/RHEL
            yum install -y yum-utils
            yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
            yum install -y docker-ce docker-ce-cli containerd.io
            
            # 安装Docker Compose
            curl -L "https://github.com/docker/compose/releases/download/v2.12.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
            chmod +x /usr/local/bin/docker-compose
        fi
        
        # 启动Docker服务
        systemctl start docker
        systemctl enable docker
        
        # 将当前用户添加到docker组
        usermod -aG docker $SUDO_USER
        
        log_info "Docker安装完成"
    fi
}

# 安装系统依赖
install_system_dependencies() {
    log_step "安装系统依赖..."
    
    if [[ "$OS" == "debian" ]]; then
        # Debian/Ubuntu
        apt-get update
        apt-get install -y python3 python3-pip python3-venv nginx supervisor git curl wget unzip
    else
        # CentOS/RHEL
        yum update -y
        yum install -y python3 python3-pip nginx supervisor git curl wget unzip
    fi
    
    log_info "系统依赖安装完成"
}

# 下载项目文件
download_project() {
    log_step "下载项目文件..."
    
    # 创建目录
    mkdir -p /opt/kronos
    
    # 下载项目文件
    cd /tmp
    if [ -d "/tmp/Kronos-stock-prediction" ]; then
        rm -rf /tmp/Kronos-stock-prediction
    fi
    
    # 这里使用git克隆，如果项目不在公共仓库，可以使用其他方式上传
    if command -v git &> /dev/null; then
        git clone https://github.com/your-repo/Kronos-stock-prediction.git
        cp -r /tmp/Kronos-stock-prediction/* /opt/kronos/
    else
        log_error "Git未安装，无法下载项目文件"
        exit 1
    fi
    
    # 设置权限
    chown -R root:root /opt/kronos
    
    log_info "项目文件下载完成"
}

# 创建目录结构
create_directories() {
    log_step "创建目录结构..."
    
    mkdir -p /opt/kronos/data
    mkdir -p /opt/kronos/results
    mkdir -p /opt/kronos/models
    mkdir -p /opt/kronos/logs
    mkdir -p /var/log/kronos
    
    log_info "目录结构创建完成"
}

# 配置环境变量
configure_env() {
    log_step "配置环境变量..."
    
    # 生成随机密钥
    SECRET_KEY=$(openssl rand -hex 32)
    
    # 创建环境配置文件
    cat > /opt/kronos/.env << EOF
# 基本配置
SECRET_KEY=$SECRET_KEY
FLASK_ENV=production
PORT=5000

# 模型配置
DEFAULT_MODEL=kronos-small
DEFAULT_DEVICE=cpu
MODEL_CACHE_DIR=/app/models

# 数据目录
DATA_DIR=/app/data
RESULTS_DIR=/app/results

# 日志配置
LOG_LEVEL=INFO
LOG_FILE=/var/log/kronos/app.log

# CORS配置
CORS_ORIGINS=*
EOF
    
    log_info "环境配置文件创建完成"
}

# Docker部署
deploy_docker() {
    log_step "使用Docker部署应用..."
    
    # 创建docker-compose.yml
    cat > /opt/kronos/docker-compose.yml << 'EOF'
version: '3.8'

services:
  kronos-web:
    build: .
    container_name: kronos-web
    ports:
      - "5000:5000"
    environment:
      - FLASK_ENV=production
      - SECRET_KEY=${SECRET_KEY}
      - PORT=5000
      - DEFAULT_MODEL=kronos-small
      - DEFAULT_DEVICE=cpu
      - MODEL_CACHE_DIR=/app/models
      - DATA_DIR=/app/data
      - RESULTS_DIR=/app/results
      - LOG_LEVEL=INFO
      - LOG_FILE=/var/log/kronos/app.log
      - CORS_ORIGINS=*
    volumes:
      - ./data:/app/data
      - ./results:/app/results
      - ./logs:/var/log/kronos
      - model_cache:/app/models
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:5000/api/model-status"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s

  nginx:
    image: nginx:alpine
    container_name: kronos-nginx
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx/nginx.conf:/etc/nginx/nginx.conf
      - ./nginx/ssl:/etc/nginx/ssl
      - ./logs/nginx:/var/log/nginx
    depends_on:
      - kronos-web
    restart: unless-stopped

volumes:
  model_cache:
EOF
    
    # 构建并启动容器
    cd /opt/kronos
    docker-compose up -d --build
    
    # 等待服务启动
    log_info "等待服务启动..."
    sleep 30
    
    # 检查服务状态
    docker-compose ps
    
    log_info "Docker部署完成"
}

# 传统部署
deploy_traditional() {
    log_step "使用传统方式部署应用..."
    
    # 创建应用用户
    if ! id "kronos" &>/dev/null; then
        useradd -r -s /bin/false -d /opt/kronos kronos
        log_info "用户kronos创建成功"
    else
        log_warn "用户kronos已存在"
    fi
    
    # 设置权限
    chown -R kronos:kronos /opt/kronos
    chown -R kronos:kronos /var/log/kronos
    
    # 创建Python虚拟环境
    cd /opt/kronos
    sudo -u kronos python3 -m venv venv
    
    # 激活虚拟环境并安装依赖
    sudo -u kronos /opt/kronos/venv/bin/pip install --upgrade pip
    sudo -u kronos /opt/kronos/venv/bin/pip install -r requirements.txt
    sudo -u kronos /opt/kronos/venv/bin/pip install -r webui/requirements.txt
    sudo -u kronos /opt/kronos/venv/bin/pip install gunicorn
    
    # 配置systemd服务
    cat > /etc/systemd/system/kronos-web.service << EOF
[Unit]
Description=Kronos Stock Prediction Web Service
After=network.target

[Service]
Type=exec
User=kronos
Group=kronos
WorkingDirectory=/opt/kronos
Environment=FLASK_ENV=production
Environment=PORT=5000
Environment=PYTHONPATH=/opt/kronos
ExecStart=/opt/kronos/venv/bin/python webui/production_run.py --host 0.0.0.0 --port 5000 --config production
ExecReload=/bin/kill -s HUP \$MAINPID
Restart=always
RestartSec=10
StandardOutput=journal
StandardError=journal
SyslogIdentifier=kronos-web

# 安全设置
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=/opt/kronos/data /opt/kronos/results /opt/kronos/models /var/log/kronos

[Install]
WantedBy=multi-user.target
EOF
    
    # 配置Nginx
    cat > /etc/nginx/sites-available/kronos << 'EOF'
events {
    worker_connections 1024;
}

http {
    include       /etc/nginx/mime.types;
    default_type  application/octet-stream;

    # 日志格式
    log_format main '$remote_addr - $remote_user [$time_local] "$request" '
                    '$status $body_bytes_sent "$http_referer" '
                    '"$http_user_agent" "$http_x_forwarded_for"';

    # 访问日志
    access_log /var/log/nginx/access.log main;
    error_log /var/log/nginx/error.log;

    # 基本设置
    sendfile on;
    tcp_nopush on;
    tcp_nodelay on;
    keepalive_timeout 65;
    types_hash_max_size 2048;
    client_max_body_size 100M;

    # Gzip压缩
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_proxied any;
    gzip_comp_level 6;
    gzip_types
        text/plain
        text/css
        text/xml
        text/javascript
        application/json
        application/javascript
        application/xml+rss
        application/atom+xml
        image/svg+xml;

    # 上游服务器配置
    upstream kronos_backend {
        server 127.0.0.1:5000;
        keepalive 32;
    }

    # HTTP服务器配置
    server {
        listen 80;
        server_name _;

        # 静态文件缓存
        location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot)$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
        }

        # API请求代理
        location /api/ {
            proxy_pass http://kronos_backend;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            
            # 超时设置
            proxy_connect_timeout 60s;
            proxy_send_timeout 60s;
            proxy_read_timeout 60s;
            
            # 缓冲设置
            proxy_buffering on;
            proxy_buffer_size 4k;
            proxy_buffers 8 4k;
            proxy_busy_buffers_size 8k;
        }

        # 主页和其他请求
        location / {
            proxy_pass http://kronos_backend;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            
            # 超时设置
            proxy_connect_timeout 60s;
            proxy_send_timeout 60s;
            proxy_read_timeout 60s;
        }

        # 健康检查
        location /nginx-health {
            access_log off;
            return 200 "healthy\n";
            add_header Content-Type text/plain;
        }
    }
}
EOF
    
    # 启用站点
    if [[ -d /etc/nginx/sites-enabled ]]; then
        ln -sf /etc/nginx/sites-available/kronos /etc/nginx/sites-enabled/
        rm -f /etc/nginx/sites-enabled/default
    else
        # CentOS/RHEL
        cp /etc/nginx/sites-available/kronos /etc/nginx/conf.d/kronos.conf
        rm -f /etc/nginx/conf.d/default.conf
    fi
    
    # 测试Nginx配置
    nginx -t
    
    # 重新加载systemd并启动服务
    systemctl daemon-reload
    systemctl enable kronos-web
    systemctl start kronos-web
    
    # 重启Nginx
    systemctl restart nginx
    systemctl enable nginx
    
    log_info "传统部署完成"
}

# 设置防火墙
setup_firewall() {
    log_step "设置防火墙规则..."
    
    # 检查防火墙状态
    if command -v ufw &> /dev/null; then
        # Ubuntu/Debian
        ufw allow 22/tcp
        ufw allow 80/tcp
        if [[ "$ENABLE_SSL" == "true" ]]; then
            ufw allow 443/tcp
        fi
        ufw --force enable
        log_info "UFW防火墙规则已设置"
    elif command -v firewall-cmd &> /dev/null; then
        # CentOS/RHEL
        firewall-cmd --permanent --add-port=22/tcp
        firewall-cmd --permanent --add-port=80/tcp
        if [[ "$ENABLE_SSL" == "true" ]]; then
            firewall-cmd --permanent --add-port=443/tcp
        fi
        firewall-cmd --reload
        log_info "Firewalld防火墙规则已设置"
    else
        log_warn "未检测到防火墙管理工具，请手动开放22和80端口"
    fi
}

# 设置SSL证书
setup_ssl() {
    if [[ -z "$DOMAIN" ]]; then
        log_warn "未设置域名，跳过SSL证书配置"
        return
    fi
    
    log_step "设置SSL证书..."
    
    # 安装certbot
    if [[ "$OS" == "debian" ]]; then
        apt-get install -y certbot python3-certbot-nginx
    else
        yum install -y certbot python3-certbot-nginx
    fi
    
    # 获取证书
    if [[ "$DEPLOY_MODE" == "docker" ]]; then
        # Docker模式需要临时停止Nginx容器
        cd /opt/kronos
        docker-compose stop nginx
        
        # 获取证书
        certbot certonly --standalone -d $DOMAIN
        
        # 复制证书到Nginx目录
        mkdir -p /opt/kronos/nginx/ssl
        cp /etc/letsencrypt/live/$DOMAIN/fullchain.pem /opt/kronos/nginx/ssl/cert.pem
        cp /etc/letsencrypt/live/$DOMAIN/privkey.pem /opt/kronos/nginx/ssl/key.pem
        
        # 更新Nginx配置启用HTTPS
        cat > /opt/kronos/nginx/nginx.conf << 'EOF'
events {
    worker_connections 1024;
}

http {
    include       /etc/nginx/mime.types;
    default_type  application/octet-stream;

    # 日志格式
    log_format main '$remote_addr - $remote_user [$time_local] "$request" '
                    '$status $body_bytes_sent "$http_referer" '
                    '"$http_user_agent" "$http_x_forwarded_for"';

    # 访问日志
    access_log /var/log/nginx/access.log main;
    error_log /var/log/nginx/error.log;

    # 基本设置
    sendfile on;
    tcp_nopush on;
    tcp_nodelay on;
    keepalive_timeout 65;
    types_hash_max_size 2048;
    client_max_body_size 100M;

    # Gzip压缩
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_proxied any;
    gzip_comp_level 6;
    gzip_types
        text/plain
        text/css
        text/xml
        text/javascript
        application/json
        application/javascript
        application/xml+rss
        application/atom+xml
        image/svg+xml;

    # 上游服务器配置
    upstream kronos_backend {
        server kronos-web:5000;
        keepalive 32;
    }

    # HTTP服务器配置 - 重定向到HTTPS
    server {
        listen 80;
        server_name _;
        return 301 https://$server_name$request_uri;
    }

    # HTTPS服务器配置
    server {
        listen 443 ssl http2;
        server_name _;

        # SSL证书配置
        ssl_certificate /etc/nginx/ssl/cert.pem;
        ssl_certificate_key /etc/nginx/ssl/key.pem;

        # SSL设置
        ssl_protocols TLSv1.2 TLSv1.3;
        ssl_ciphers ECDHE-RSA-AES128-GCM-SHA256:ECDHE-RSA-AES256-GCM-SHA384;
        ssl_prefer_server_ciphers off;
        ssl_session_cache shared:SSL:10m;
        ssl_session_timeout 10m;

        # 安全头
        add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
        add_header X-Frame-Options DENY always;
        add_header X-Content-Type-Options nosniff always;
        add_header X-XSS-Protection "1; mode=block" always;

        # 静态文件缓存
        location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot)$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
        }

        # API请求代理
        location /api/ {
            proxy_pass http://kronos_backend;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            
            # 超时设置
            proxy_connect_timeout 60s;
            proxy_send_timeout 60s;
            proxy_read_timeout 60s;
            
            # 缓冲设置
            proxy_buffering on;
            proxy_buffer_size 4k;
            proxy_buffers 8 4k;
            proxy_busy_buffers_size 8k;
        }

        # 主页和其他请求
        location / {
            proxy_pass http://kronos_backend;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            
            # 超时设置
            proxy_connect_timeout 60s;
            proxy_send_timeout 60s;
            proxy_read_timeout 60s;
        }

        # 健康检查
        location /nginx-health {
            access_log off;
            return 200 "healthy\n";
            add_header Content-Type text/plain;
        }
    }
}
EOF
        
        # 重启Nginx容器
        docker-compose start nginx
    else
        # 传统模式
        # 获取证书
        certbot --nginx -d $DOMAIN
        
        # 设置自动续期
        crontab -l > /tmp/crontab.txt 2>/dev/null || true
        echo "0 12 * * * /usr/bin/certbot renew --quiet" >> /tmp/crontab.txt
        crontab /tmp/crontab.txt
        rm -f /tmp/crontab.txt
    fi
    
    log_info "SSL证书配置完成"
}

# 显示部署信息
show_deployment_info() {
    log_info "部署信息："
    echo "=================================="
    echo "部署模式: $DEPLOY_MODE"
    echo "Web应用地址: http://$SERVER_IP"
    if [[ -n "$DOMAIN" ]]; then
        echo "域名地址: http://$DOMAIN"
        if [[ "$ENABLE_SSL" == "true" ]]; then
            echo "HTTPS地址: https://$DOMAIN"
        fi
    fi
    echo "API地址: http://$SERVER_IP/api"
    echo "=================================="
    echo ""
    echo "常用命令："
    if [[ "$DEPLOY_MODE" == "docker" ]]; then
        echo "查看日志: cd /opt/kronos && docker-compose logs -f"
        echo "重启服务: cd /opt/kronos && docker-compose restart"
        echo "停止服务: cd /opt/kronos && docker-compose down"
        echo "更新服务: cd /opt/kronos && git pull && docker-compose up -d --build"
    else
        echo "查看日志: sudo journalctl -u kronos-web -f"
        echo "重启服务: sudo systemctl restart kronos-web"
        echo "查看状态: sudo systemctl status kronos-web"
        echo "更新服务: cd /opt/kronos && sudo -u kronos git pull && sudo systemctl restart kronos-web"
    fi
    echo ""
}

# 主函数
main() {
    # 默认值
    DEPLOY_MODE="docker"
    DOMAIN=""
    ENABLE_SSL="false"
    
    # 解析命令行参数
    while [[ $# -gt 0 ]]; do
        case $1 in
            -m|--mode)
                DEPLOY_MODE="$2"
                shift 2
                ;;
            -d|--domain)
                DOMAIN="$2"
                shift 2
                ;;
            -s|--ssl)
                ENABLE_SSL="true"
                shift
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            *)
                log_error "未知参数: $1"
                show_help
                exit 1
                ;;
        esac
    done
    
    # 验证部署模式
    if [[ "$DEPLOY_MODE" != "docker" && "$DEPLOY_MODE" != "traditional" ]]; then
        log_error "无效的部署模式: $DEPLOY_MODE"
        show_help
        exit 1
    fi
    
    # 验证SSL设置
    if [[ "$ENABLE_SSL" == "true" && -z "$DOMAIN" ]]; then
        log_error "启用SSL需要设置域名"
        show_help
        exit 1
    fi
    
    # 开始部署
    log_info "开始部署Kronos股票预测系统到阿里云服务器..."
    echo "部署模式: $DEPLOY_MODE"
    if [[ -n "$DOMAIN" ]]; then
        echo "域名: $DOMAIN"
    fi
    if [[ "$ENABLE_SSL" == "true" ]]; then
        echo "SSL: 已启用"
    fi
    echo ""
    
    # 执行部署步骤
    check_root
    detect_os
    check_network
    get_server_ip
    download_project
    create_directories
    configure_env
    
    if [[ "$DEPLOY_MODE" == "docker" ]]; then
        install_docker
        deploy_docker
    else
        install_system_dependencies
        deploy_traditional
    fi
    
    setup_firewall
    
    if [[ "$ENABLE_SSL" == "true" ]]; then
        setup_ssl
    fi
    
    show_deployment_info
    
    log_info "部署完成！"
}

# 执行主函数
main "$@"