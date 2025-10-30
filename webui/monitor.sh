#!/bin/bash

# Kronos股票预测系统监控脚本
# 用于监控服务器状态、服务可用性和资源使用情况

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

# 配置变量
DEPLOY_MODE="docker"  # 默认为docker模式
SERVER_IP=$(curl -s ifconfig.me 2>/dev/null || echo "localhost")
API_URL="http://$SERVER_IP/api"
WEB_URL="http://$SERVER_IP"
ALERT_EMAIL=""  # 可设置告警邮箱

# 解析命令行参数
while [[ $# -gt 0 ]]; do
    case $1 in
        -m|--mode)
            DEPLOY_MODE="$2"
            shift 2
            ;;
        -i|--ip)
            SERVER_IP="$2"
            API_URL="http://$SERVER_IP/api"
            WEB_URL="http://$SERVER_IP"
            shift 2
            ;;
        -e|--email)
            ALERT_EMAIL="$2"
            shift 2
            ;;
        -h|--help)
            echo "Kronos股票预测系统监控脚本"
            echo ""
            echo "用法: $0 [选项]"
            echo ""
            echo "选项:"
            echo "  -m, --mode MODE     部署模式: docker (默认) 或 traditional"
            echo "  -i, --ip IP         服务器IP地址"
            echo "  -e, --email EMAIL   告警邮箱地址"
            echo "  -h, --help          显示此帮助信息"
            exit 0
            ;;
        *)
            log_error "未知参数: $1"
            exit 1
            ;;
    esac
done

# 检查服务状态
check_service_status() {
    log_step "检查服务状态..."
    
    if [[ "$DEPLOY_MODE" == "docker" ]]; then
        # Docker模式
        cd /opt/kronos
        if docker-compose ps | grep -q "Up"; then
            log_info "Docker服务运行正常"
            docker-compose ps
        else
            log_error "Docker服务异常"
            docker-compose ps
            return 1
        fi
    else
        # 传统模式
        if systemctl is-active --quiet kronos-web; then
            log_info "kronos-web服务运行正常"
            systemctl status kronos-web --no-pager -l
        else
            log_error "kronos-web服务异常"
            systemctl status kronos-web --no-pager -l
            return 1
        fi
        
        if systemctl is-active --quiet nginx; then
            log_info "Nginx服务运行正常"
        else
            log_error "Nginx服务异常"
            return 1
        fi
    fi
    
    return 0
}

# 检查API可用性
check_api_availability() {
    log_step "检查API可用性..."
    
    # 检查API端点
    if curl -s -f "$API_URL/model-status" > /dev/null; then
        log_info "API端点响应正常"
    else
        log_error "API端点无响应"
        return 1
    fi
    
    # 检查模型状态
    MODEL_STATUS=$(curl -s "$API_URL/model-status" | jq -r '.status' 2>/dev/null || echo "unknown")
    if [[ "$MODEL_STATUS" == "ready" ]]; then
        log_info "模型状态: 就绪"
    elif [[ "$MODEL_STATUS" == "loading" ]]; then
        log_warn "模型状态: 加载中"
    else
        log_error "模型状态: 异常 ($MODEL_STATUS)"
        return 1
    fi
    
    return 0
}

# 检查Web界面可用性
check_web_availability() {
    log_step "检查Web界面可用性..."
    
    HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$WEB_URL")
    if [[ "$HTTP_STATUS" == "200" ]]; then
        log_info "Web界面响应正常 (HTTP $HTTP_STATUS)"
    else
        log_error "Web界面响应异常 (HTTP $HTTP_STATUS)"
        return 1
    fi
    
    return 0
}

# 检查系统资源
check_system_resources() {
    log_step "检查系统资源..."
    
    # CPU使用率
    CPU_USAGE=$(top -bn1 | grep "Cpu(s)" | sed "s/.*, *\([0-9.]*\)%* id.*/\1/" | awk '{print 100 - $1}')
    if (( $(echo "$CPU_USAGE > 80" | bc -l) )); then
        log_warn "CPU使用率较高: ${CPU_USAGE}%"
    else
        log_info "CPU使用率: ${CPU_USAGE}%"
    fi
    
    # 内存使用率
    MEMORY_INFO=$(free -m | awk 'NR==2{printf "%.2f%%", $3*100/$2}')
    log_info "内存使用率: $MEMORY_INFO"
    
    # 磁盘使用率
    DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}')
    if [[ "${DISK_USAGE%?}" -gt 80 ]]; then
        log_warn "磁盘使用率较高: $DISK_USAGE"
    else
        log_info "磁盘使用率: $DISK_USAGE"
    fi
    
    # 网络连接
    CONNECTIONS=$(netstat -an | grep :80 | wc -l)
    log_info "HTTP连接数: $CONNECTIONS"
}

# 检查日志错误
check_log_errors() {
    log_step "检查日志错误..."
    
    ERROR_COUNT=0
    
    if [[ "$DEPLOY_MODE" == "docker" ]]; then
        # Docker模式
        cd /opt/kronos
        ERROR_COUNT=$(docker-compose logs --tail=100 2>&1 | grep -i error | wc -l)
    else
        # 传统模式
        ERROR_COUNT=$(journalctl -u kronos-web --since "1 hour ago" | grep -i error | wc -l)
    fi
    
    if [[ "$ERROR_COUNT" -gt 0 ]]; then
        log_warn "发现 $ERROR_COUNT 条错误日志"
    else
        log_info "未发现错误日志"
    fi
}

# 发送告警
send_alert() {
    local subject="$1"
    local message="$2"
    
    if [[ -n "$ALERT_EMAIL" ]]; then
        echo "$message" | mail -s "$subject" "$ALERT_EMAIL"
        log_info "告警邮件已发送到 $ALERT_EMAIL"
    else
        log_warn "未设置告警邮箱，无法发送告警"
    fi
}

# 生成监控报告
generate_report() {
    local report_file="/tmp/kronos_monitor_$(date +%Y%m%d_%H%M%S).txt"
    
    {
        echo "Kronos股票预测系统监控报告"
        echo "生成时间: $(date)"
        echo "=================================="
        echo ""
        
        echo "服务器信息:"
        echo "IP地址: $SERVER_IP"
        echo "部署模式: $DEPLOY_MODE"
        echo ""
        
        echo "服务状态:"
        if [[ "$DEPLOY_MODE" == "docker" ]]; then
            cd /opt/kronos
            docker-compose ps
        else
            systemctl status kronos-web --no-pager -l
            systemctl status nginx --no-pager -l
        fi
        echo ""
        
        echo "系统资源:"
        echo "CPU使用率: $(top -bn1 | grep "Cpu(s)" | sed "s/.*, *\([0-9.]*\)%* id.*/\1/" | awk '{print 100 - $1}')%"
        echo "内存使用率: $(free -m | awk 'NR==2{printf "%.2f%%", $3*100/$2}')"
        echo "磁盘使用率: $(df -h / | awk 'NR==2 {print $5}')"
        echo ""
        
        echo "API状态:"
        curl -s "$API_URL/model-status" | jq . 2>/dev/null || echo "API无响应"
        echo ""
        
        echo "最近错误日志:"
        if [[ "$DEPLOY_MODE" == "docker" ]]; then
            cd /opt/kronos
            docker-compose logs --tail=10 2>&1 | grep -i error || echo "无错误日志"
        else
            journalctl -u kronos-web --since "1 hour ago" | grep -i error || echo "无错误日志"
        fi
        
    } > "$report_file"
    
    log_info "监控报告已生成: $report_file"
    
    # 如果设置了邮箱，发送报告
    if [[ -n "$ALERT_EMAIL" ]]; then
        mail -s "Kronos系统监控报告" "$ALERT_EMAIL" < "$report_file"
        log_info "监控报告已发送到 $ALERT_EMAIL"
    fi
}

# 主函数
main() {
    log_info "开始监控Kronos股票预测系统..."
    echo "部署模式: $DEPLOY_MODE"
    echo "服务器IP: $SERVER_IP"
    echo ""
    
    # 执行检查
    SERVICE_OK=true
    API_OK=true
    WEB_OK=true
    
    # 检查服务状态
    if ! check_service_status; then
        SERVICE_OK=false
    fi
    
    # 检查API可用性
    if ! check_api_availability; then
        API_OK=false
    fi
    
    # 检查Web界面可用性
    if ! check_web_availability; then
        WEB_OK=false
    fi
    
    # 检查系统资源
    check_system_resources
    
    # 检查日志错误
    check_log_errors
    
    # 生成报告
    generate_report
    
    # 发送告警
    if [[ "$SERVICE_OK" == false || "$API_OK" == false || "$WEB_OK" == false ]]; then
        send_alert "Kronos系统告警" "检测到Kronos股票预测系统异常，请及时处理。"
    fi
    
    log_info "监控完成"
}

# 执行主函数
main "$@"