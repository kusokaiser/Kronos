#!/bin/bash

# Kronos股票预测系统传统部署脚本
# 适用于阿里云服务器

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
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

# 检查是否以root权限运行
check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "此脚本需要root权限运行"
        exit 1
    fi
}

# 安装系统依赖
install_system_dependencies() {
    log_info "安装系统依赖..."
    
    # 检测操作系统类型
    if [[ -f /etc/debian_version ]]; then
        # Debian/Ubuntu
        apt-get update
        apt-get install -y python3 python3-pip python3-venv nginx supervisor
    elif [[ -f /etc/redhat-release ]]; then
        # CentOS/RHEL
        yum update -y
        yum install -y python3 python3-pip nginx supervisor
    else
        log_error "不支持的操作系统"
        exit 1
    fi
    
    log_info "系统依赖安装完成"
}

# 创建应用用户
create_app_user() {
    log_info "创建应用用户..."
    
    if ! id "kronos" &>/dev/null; then
        useradd -r -s /bin/false -d /opt/kronos kronos
        log_info "用户kronos创建成功"
    else
        log_warn "用户kronos已存在"
    fi
}

# 创建目录结构
create_directories() {
    log_info "创建目录结构..."
    
    mkdir -p /opt/kronos
    mkdir -p /opt/kronos/data
    mkdir -p /opt/kronos/results
    mkdir -p /opt/kronos/models
    mkdir -p /opt/kronos/logs
    mkdir -p /var/log/kronos
    
    # 设置权限
    chown -R kronos:kronos /opt/kronos
    chown -R kronos:kronos /var/log/kronos
    
    log_info "目录结构创建完成"
}

# 部署应用代码
deploy_app_code() {
    log_info "部署应用代码..."
    
    # 获取当前脚本所在目录
    SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"
    PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
    
    # 复制应用代码
    cp -r "$PROJECT_DIR"/* /opt/kronos/
    
    # 设置权限
    chown -R kronos:kronos /opt/kronos
    
    log_info "应用代码部署完成"
}

# 创建Python虚拟环境
create_virtual_env() {
    log_info "创建Python虚拟环境..."
    
    cd /opt/kronos
    
    # 创建虚拟环境
    sudo -u kronos python3 -m venv venv
    
    # 激活虚拟环境并安装依赖
    sudo -u kronos /opt/kronos/venv/bin/pip install --upgrade pip
    sudo -u kronos /opt/kronos/venv/bin/pip install -r requirements.txt
    sudo -u kronos /opt/kronos/venv/bin/pip install gunicorn
    
    log_info "Python虚拟环境创建完成"
}

# 创建环境配置文件
create_env_file() {
    log_info "创建环境配置文件..."
    
    if [[ ! -f /opt/kronos/.env ]]; then
        cp /opt/kronos/webui/.env.example /opt/kronos/.env
        log_info "环境配置文件创建完成，请根据需要修改 /opt/kronos/.env"
    else
        log_warn "环境配置文件已存在"
    fi
}

# 配置Nginx
configure_nginx() {
    log_info "配置Nginx..."
    
    # 复制Nginx配置文件
    cp /opt/kronos/nginx/nginx.conf /etc/nginx/sites-available/kronos
    
    # 启用站点
    if [[ -d /etc/nginx/sites-enabled ]]; then
        ln -sf /etc/nginx/sites-available/kronos /etc/nginx/sites-enabled/
        # 删除默认站点（如果存在）
        rm -f /etc/nginx/sites-enabled/default
    else
        # CentOS/RHEL
        cp /opt/kronos/nginx/nginx.conf /etc/nginx/conf.d/kronos.conf
        rm -f /etc/nginx/conf.d/default.conf
    fi
    
    # 测试Nginx配置
    nginx -t
    
    # 重启Nginx
    systemctl restart nginx
    systemctl enable nginx
    
    log_info "Nginx配置完成"
}

# 配置systemd服务
configure_systemd_service() {
    log_info "配置systemd服务..."
    
    # 复制服务文件
    cp /opt/kronos/deploy/kronos-web.service /etc/systemd/system/
    
    # 重新加载systemd
    systemctl daemon-reload
    
    # 启用并启动服务
    systemctl enable kronos-web
    systemctl start kronos-web
    
    log_info "systemd服务配置完成"
}

# 配置日志轮转
configure_logrotate() {
    log_info "配置日志轮转..."
    
    cp /opt/kronos/deploy/logrotate-kronos /etc/logrotate.d/kronos
    
    log_info "日志轮转配置完成"
}

# 设置防火墙规则
setup_firewall() {
    log_info "设置防火墙规则..."
    
    # 检查防火墙状态
    if command -v ufw &> /dev/null; then
        # Ubuntu/Debian
        ufw allow 80/tcp
        ufw allow 443/tcp
        ufw --force enable
        log_info "UFW防火墙规则已设置"
    elif command -v firewall-cmd &> /dev/null; then
        # CentOS/RHEL
        firewall-cmd --permanent --add-port=80/tcp
        firewall-cmd --permanent --add-port=443/tcp
        firewall-cmd --reload
        log_info "Firewalld防火墙规则已设置"
    else
        log_warn "未检测到防火墙管理工具，请手动开放80和443端口"
    fi
}

# 检查服务状态
check_services() {
    log_info "检查服务状态..."
    
    # 检查Nginx状态
    if systemctl is-active --quiet nginx; then
        log_info "Nginx服务运行正常"
    else
        log_error "Nginx服务未运行"
    fi
    
    # 检查Kronos Web服务状态
    if systemctl is-active --quiet kronos-web; then
        log_info "Kronos Web服务运行正常"
    else
        log_error "Kronos Web服务未运行"
    fi
}

# 显示部署信息
show_deployment_info() {
    log_info "部署信息："
    echo "=================================="
    echo "Web应用地址: http://$(curl -s ifconfig.me)"
    echo "API地址: http://$(curl -s ifconfig.me)/api"
    echo "=================================="
    echo ""
    echo "常用命令："
    echo "查看应用日志: journalctl -u kronos-web -f"
    echo "查看Nginx日志: tail -f /var/log/nginx/access.log"
    echo "重启应用: systemctl restart kronos-web"
    echo "重启Nginx: systemctl restart nginx"
    echo ""
}

# 主函数
main() {
    log_info "开始部署Kronos股票预测系统到阿里云服务器..."
    
    check_root
    install_system_dependencies
    create_app_user
    create_directories
    deploy_app_code
    create_virtual_env
    create_env_file
    configure_nginx
    configure_systemd_service
    configure_logrotate
    setup_firewall
    check_services
    show_deployment_info
    
    log_info "部署完成！"
}

# 执行主函数
main "$@"