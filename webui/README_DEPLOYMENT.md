# Kronos股票预测系统阿里云部署指南

本指南提供了将Kronos股票预测系统部署到阿里云服务器的完整流程，包括Docker和传统两种部署方式。

## 目录

- [快速开始](#快速开始)
- [部署前准备](#部署前准备)
- [部署方式](#部署方式)
- [部署后验证](#部署后验证)
- [监控与维护](#监控与维护)
- [常见问题](#常见问题)

## 快速开始

### 1. 使用快速部署脚本（推荐）

我们提供了一个自动化部署脚本，可以一键完成整个部署过程：

```bash
# 下载项目文件
git clone https://github.com/your-repo/Kronos-stock-prediction.git
cd Kronos-stock-prediction

# 使用Docker模式部署（默认）
sudo ./webui/aliyun_deploy.sh

# 或者使用传统模式部署
sudo ./webui/aliyun_deploy.sh -m traditional

# 使用域名并启用SSL
sudo ./webui/aliyun_deploy.sh -d yourdomain.com -s
```

### 2. 手动部署

如果您想手动部署，请参考[ALIYUN_DEPLOYMENT_GUIDE.md](./ALIYUN_DEPLOYMENT_GUIDE.md)文档中的详细步骤。

## 部署前准备

### 1. 服务器要求

- 操作系统：Ubuntu 20.04+ / CentOS 8+ / Debian 11+
- 内存：至少2GB，推荐4GB+
- 硬盘：至少20GB可用空间
- 网络：稳定的互联网连接

### 2. 域名（可选）

如果您想使用域名访问系统，需要：

- 购买域名
- 将域名解析到服务器IP
- 配置DNS记录

### 3. SSL证书（可选）

如果您想启用HTTPS，需要：

- 已配置的域名
- 开放80和443端口

## 部署方式

### Docker部署（推荐）

Docker部署方式简单、隔离性好，适合大多数场景。

**优点：**
- 环境一致性
- 易于扩展和更新
- 资源隔离性好

**缺点：**
- 需要额外学习Docker
- 占用资源略多

### 传统部署

传统部署方式直接在服务器上安装服务，适合有经验的系统管理员。

**优点：**
- 资源占用少
- 性能略高
- 更灵活的配置

**缺点：**
- 环境配置复杂
- 更新和扩展困难
- 依赖冲突风险

## 部署后验证

### 1. 检查服务状态

```bash
# Docker模式
cd /opt/kronos
docker-compose ps

# 传统模式
sudo systemctl status kronos-web
sudo systemctl status nginx
```

### 2. 访问Web界面

打开浏览器，访问：
- http://your-server-ip
- http://your-domain.com（如果配置了域名）
- https://your-domain.com（如果启用了SSL）

### 3. 测试API

```bash
# 测试模型状态API
curl http://your-server-ip/api/model-status

# 测试预测API
curl -X POST http://your-server-ip/api/predict \
  -H "Content-Type: application/json" \
  -d '{"stock_code": "000001", "lookback": 50, "pred_len": 30}'
```

## 监控与维护

### 1. 使用监控脚本

我们提供了专门的监控脚本，可以定期检查系统状态：

```bash
# 运行监控脚本
./webui/monitor.sh

# 指定服务器IP和部署模式
./webui/monitor.sh -i your-server-ip -m docker

# 设置告警邮箱
./webui/monitor.sh -e admin@example.com
```

### 2. 使用健康检查脚本

健康检查脚本可以集成到监控系统或定时任务中：

```bash
# 运行健康检查
./webui/health_check.sh

# 设置自定义日志文件
./webui/health_check.sh -l /var/log/kronos/health.log
```

### 3. 设置定时任务

可以将健康检查脚本添加到cron定时任务中：

```bash
# 编辑crontab
crontab -e

# 添加以下行，每5分钟检查一次
*/5 * * * * /opt/kronos/webui/health_check.sh

# 添加以下行，每小时生成监控报告
0 * * * * /opt/kronos/webui/monitor.sh -e admin@example.com
```

### 4. 查看日志

```bash
# Docker模式
cd /opt/kronos
docker-compose logs -f

# 传统模式
sudo journalctl -u kronos-web -f
sudo tail -f /var/log/nginx/access.log
sudo tail -f /var/log/nginx/error.log
```

## 常见问题

### 1. 服务无法启动

**问题：** 服务启动失败

**解决方案：**
1. 检查端口是否被占用
2. 检查防火墙设置
3. 查看详细错误日志

```bash
# Docker模式
cd /opt/kronos
docker-compose logs

# 传统模式
sudo journalctl -u kronos-web -n 50
```

### 2. API无响应

**问题：** API端点返回错误或无响应

**解决方案：**
1. 检查模型是否正确加载
2. 检查API配置
3. 查看应用日志

```bash
# 测试API
curl -v http://your-server-ip/api/model-status

# 查看应用日志
# Docker模式
cd /opt/kronos
docker-compose logs kronos-web

# 传统模式
sudo journalctl -u kronos-web -n 100
```

### 3. 性能问题

**问题：** 系统响应缓慢或资源占用过高

**解决方案：**
1. 检查系统资源使用情况
2. 优化模型配置
3. 增加服务器资源

```bash
# 检查系统资源
top
free -m
df -h

# 检查网络连接
netstat -an | grep :80 | wc -l
```

### 4. SSL证书问题

**问题：** SSL证书配置失败或过期

**解决方案：**
1. 检查域名解析
2. 手动更新证书
3. 配置自动续期

```bash
# 手动更新证书
sudo certbot renew

# 测试证书续期
sudo certbot renew --dry-run
```

## 联系支持

如果您在部署过程中遇到问题，请：

1. 查看[ALIYUN_DEPLOYMENT_GUIDE.md](./ALIYUN_DEPLOYMENT_GUIDE.md)文档
2. 检查日志文件获取错误信息
3. 提交Issue到项目仓库

## 更新与升级

### Docker模式更新

```bash
cd /opt/kronos
git pull
docker-compose down
docker-compose up -d --build
```

### 传统模式更新

```bash
cd /opt/kronos
sudo -u kronos git pull
sudo systemctl restart kronos-web
```

---

**注意：** 在生产环境中，建议在更新前备份数据和配置文件。