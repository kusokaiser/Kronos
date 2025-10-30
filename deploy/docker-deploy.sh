#!/bin/bash

# Kronos股票预测系统Docker部署脚本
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

# 检查Docker和Docker Compose是否已安装
check_dependencies() {
    log_info "检查依赖..."
    
    if ! command -v docker &> /dev/null; then
        log_error "Docker未安装，请先安装Docker"
        exit 1
    fi
    
    if ! command -v docker-compose &> /dev/null; then
        log_error "Docker Compose未安装，请先安装Docker Compose"
        exit 1
    fi
    
    log_info "依赖检查完成"
}

# 创建必要的目录
create_directories() {
    log_info "创建必要的目录..."
    
    mkdir -p /opt/kronos/data
    mkdir -p /opt/kronos/results
    mkdir -p /opt/kronos/models
    mkdir -p /opt/kronos/logs
    mkdir -p /opt/kronos/nginx/logs
    
    log_info "目录创建完成"
}

# 部署应用
deploy_app() {
    log_info "开始部署Kronos股票预测系统..."
    
    # 停止可能正在运行的容器
    log_info "停止可能正在运行的容器..."
    docker-compose down || true
    
    # 构建并启动容器
    log_info "构建并启动容器..."
    docker-compose up -d --build
    
    # 等待服务启动
    log_info "等待服务启动..."
    sleep 30
    
    # 检查服务状态
    log_info "检查服务状态..."
    docker-compose ps
    
    log_info "部署完成！"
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

# 显示部署信息
show_deployment_info() {
    log_info "部署信息："
    echo "=================================="
    echo "Web应用地址: http://$(curl -s ifconfig.me)"
    echo "API地址: http://$(curl -s ifconfig.me)/api"
    echo "=================================="
    echo ""
    echo "常用命令："
    echo "查看日志: docker-compose logs -f"
    echo "重启服务: docker-compose restart"
    echo "停止服务: docker-compose down"
    echo "更新服务: docker-compose pull && docker-compose up -d"
    echo ""
}

# 主函数
main() {
    log_info "开始部署Kronos股票预测系统到阿里云服务器..."
    
    check_root
    check_dependencies
    create_directories
    deploy_app
    setup_firewall
    show_deployment_info
    
    log_info "部署完成！"
}

# 执行主函数
main "$@"