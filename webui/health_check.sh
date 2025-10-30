#!/bin/bash

# Kronos股票预测系统健康检查脚本
# 用于定期检查服务状态，可集成到监控系统或定时任务中

set -e

# 配置变量
DEPLOY_MODE="docker"  # 默认为docker模式
SERVER_IP=$(curl -s ifconfig.me 2>/dev/null || echo "localhost")
API_URL="http://$SERVER_IP/api"
WEB_URL="http://$SERVER_IP"
LOG_FILE="/var/log/kronos/health_check.log"
ALERT_THRESHOLD=3  # 连续失败次数阈值
COUNTER_FILE="/tmp/kronos_health_counter"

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
        -l|--log)
            LOG_FILE="$2"
            shift 2
            ;;
        -h|--help)
            echo "Kronos股票预测系统健康检查脚本"
            echo ""
            echo "用法: $0 [选项]"
            echo ""
            echo "选项:"
            echo "  -m, --mode MODE     部署模式: docker (默认) 或 traditional"
            echo "  -i, --ip IP         服务器IP地址"
            echo "  -l, --log LOG       日志文件路径"
            echo "  -h, --help          显示此帮助信息"
            exit 0
            ;;
        *)
            echo "未知参数: $1"
            exit 1
            ;;
    esac
done

# 确保日志目录存在
mkdir -p "$(dirname "$LOG_FILE")"

# 日志函数
log_message() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [$level] $message" >> "$LOG_FILE"
}

# 检查服务状态
check_service_status() {
    if [[ "$DEPLOY_MODE" == "docker" ]]; then
        # Docker模式
        cd /opt/kronos
        if docker-compose ps | grep -q "Up"; then
            log_message "INFO" "Docker服务运行正常"
            return 0
        else
            log_message "ERROR" "Docker服务异常"
            return 1
        fi
    else
        # 传统模式
        if systemctl is-active --quiet kronos-web; then
            log_message "INFO" "kronos-web服务运行正常"
        else
            log_message "ERROR" "kronos-web服务异常"
            return 1
        fi
        
        if systemctl is-active --quiet nginx; then
            log_message "INFO" "Nginx服务运行正常"
        else
            log_message "ERROR" "Nginx服务异常"
            return 1
        fi
        
        return 0
    fi
}

# 检查API可用性
check_api_availability() {
    # 检查API端点
    if curl -s -f "$API_URL/model-status" > /dev/null; then
        log_message "INFO" "API端点响应正常"
    else
        log_message "ERROR" "API端点无响应"
        return 1
    fi
    
    # 检查模型状态
    MODEL_STATUS=$(curl -s "$API_URL/model-status" | jq -r '.status' 2>/dev/null || echo "unknown")
    if [[ "$MODEL_STATUS" == "ready" ]]; then
        log_message "INFO" "模型状态: 就绪"
        return 0
    elif [[ "$MODEL_STATUS" == "loading" ]]; then
        log_message "WARN" "模型状态: 加载中"
        return 0
    else
        log_message "ERROR" "模型状态: 异常 ($MODEL_STATUS)"
        return 1
    fi
}

# 检查Web界面可用性
check_web_availability() {
    HTTP_STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$WEB_URL")
    if [[ "$HTTP_STATUS" == "200" ]]; then
        log_message "INFO" "Web界面响应正常 (HTTP $HTTP_STATUS)"
        return 0
    else
        log_message "ERROR" "Web界面响应异常 (HTTP $HTTP_STATUS)"
        return 1
    fi
}

# 更新失败计数器
update_counter() {
    local status="$1"
    
    if [[ -f "$COUNTER_FILE" ]]; then
        local count=$(cat "$COUNTER_FILE")
    else
        local count=0
    fi
    
    if [[ "$status" == "success" ]]; then
        # 重置计数器
        echo "0" > "$COUNTER_FILE"
    else
        # 增加计数器
        count=$((count + 1))
        echo "$count" > "$COUNTER_FILE"
        
        # 检查是否超过阈值
        if [[ "$count" -ge "$ALERT_THRESHOLD" ]]; then
            log_message "ALERT" "连续失败 $count 次，超过阈值 $ALERT_THRESHOLD"
            # 这里可以添加告警逻辑，如发送邮件、短信等
            # send_alert "Kronos系统告警" "连续失败 $count 次，超过阈值 $ALERT_THRESHOLD"
        fi
    fi
}

# 主函数
main() {
    log_message "INFO" "开始健康检查..."
    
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
    
    # 更新计数器
    if [[ "$SERVICE_OK" == true && "$API_OK" == true && "$WEB_OK" == true ]]; then
        update_counter "success"
        log_message "INFO" "健康检查通过"
        exit 0
    else
        update_counter "failure"
        log_message "ERROR" "健康检查失败"
        exit 1
    fi
}

# 执行主函数
main "$@"