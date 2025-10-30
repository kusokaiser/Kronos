# Kronos股票预测系统阿里云部署指南

## 目录

1. [概述](#概述)
2. [准备工作](#准备工作)
3. [部署方式选择](#部署方式选择)
4. [方式一：Docker部署](#方式一docker部署)
5. [方式二：传统部署](#方式二传统部署)
6. [部署后验证](#部署后验证)
7. [常见问题与解决方案](#常见问题与解决方案)
8. [维护与监控](#维护与监控)

## 概述

本文档详细介绍了如何将Kronos股票预测系统的webui部分部署到阿里云服务器上，并保持其持续运行状态。系统提供了两种部署方式：Docker容器化部署和传统服务器部署。

## 准备工作

### 1. 服务器要求

- **操作系统**：Ubuntu 20.04/22.04 或 CentOS 7/8
- **CPU**：至少2核，推荐4核以上
- **内存**：至少4GB，推荐8GB以上
- **存储**：至少20GB可用空间
- **网络**：公网IP，开放80和443端口

### 2. 域名与SSL证书（可选）

如果需要使用域名和HTTPS，请准备：
- 已注册的域名
- SSL证书（可使用Let's Encrypt免费证书）

### 3. 本地准备

确保您已拥有Kronos股票预测系统的完整代码：

```bash
git clone https://github.com/your-repo/Kronos-stock-prediction.git
cd Kronos-stock-prediction
```

## 部署方式选择

### Docker部署（推荐）

**优点**：
- 环境一致性好
- 部署简单快速
- 易于扩展和更新
- 资源隔离

**缺点**：
- 需要Docker知识
- 资源占用略高

### 传统部署

**优点**：
- 资源占用低
- 直接控制环境
- 无需Docker知识

**缺点**：
- 环境配置复杂
- 依赖管理困难
- 更新和扩展较复杂

## 方式一：Docker部署

### 1. 安装Docker和Docker Compose

#### Ubuntu/Debian系统：

```bash
# 更新包索引
sudo apt-get update

# 安装必要的包
sudo apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release

# 添加Docker官方GPG密钥
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

# 设置稳定版仓库
echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# 安装Docker Engine
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io

# 安装Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/download/v2.12.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# 将当前用户添加到docker组
sudo usermod -aG docker $USER
newgrp docker
```

#### CentOS/RHEL系统：

```bash
# 安装必要的包
sudo yum install -y yum-utils

# 添加Docker仓库
sudo yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo

# 安装Docker Engine
sudo yum install -y docker-ce docker-ce-cli containerd.io

# 启动Docker服务
sudo systemctl start docker
sudo systemctl enable docker

# 安装Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/download/v2.12.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# 将当前用户添加到docker组
sudo usermod -aG docker $USER
newgrp docker
```

### 2. 上传项目文件

将项目文件上传到服务器：

```bash
# 使用scp上传
scp -r /path/to/Kronos-stock-prediction user@your-server:/opt/

# 或者使用git克隆
git clone https://github.com/your-repo/Kronos-stock-prediction.git /opt/kronos
```

### 3. 配置环境变量

创建环境变量文件：

```bash
cd /opt/kronos
cp webui/.env.example .env
```

编辑`.env`文件，根据需要修改配置：

```bash
# 基本配置
SECRET_KEY=your-very-secret-key-change-this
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
```

### 4. 构建并启动容器

```bash
cd /opt/kronos

# 构建并启动容器
docker-compose up -d --build

# 查看容器状态
docker-compose ps

# 查看日志
docker-compose logs -f
```

### 5. 配置Nginx（可选）

如果需要使用Nginx作为反向代理，可以修改`docker-compose.yml`文件中的Nginx配置，或者直接使用提供的Nginx容器。

### 6. 设置防火墙

```bash
# Ubuntu/Debian系统
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw --force enable

# CentOS/RHEL系统
sudo firewall-cmd --permanent --add-port=80/tcp
sudo firewall-cmd --permanent --add-port=443/tcp
sudo firewall-cmd --reload
```

### 7. 设置SSL证书（可选）

如果需要HTTPS，可以使用Let's Encrypt免费证书：

```bash
# 安装certbot
sudo apt-get install -y certbot python3-certbot-nginx

# 获取证书
sudo certbot --nginx -d your-domain.com

# 设置自动续期
sudo crontab -e
# 添加以下行
0 12 * * * /usr/bin/certbot renew --quiet
```

## 方式二：传统部署

### 1. 安装系统依赖

#### Ubuntu/Debian系统：

```bash
sudo apt-get update
sudo apt-get install -y python3 python3-pip python3-venv nginx supervisor git
```

#### CentOS/RHEL系统：

```bash
sudo yum update -y
sudo yum install -y python3 python3-pip nginx supervisor git
```

### 2. 创建应用用户

```bash
sudo useradd -r -s /bin/false -d /opt/kronos kronos
```

### 3. 上传项目文件

```bash
# 创建目录
sudo mkdir -p /opt/kronos

# 上传项目文件
sudo scp -r /path/to/Kronos-stock-prediction/* user@your-server:/opt/kronos/

# 设置权限
sudo chown -R kronos:kronos /opt/kronos
```

### 4. 创建目录结构

```bash
sudo mkdir -p /opt/kronos/data
sudo mkdir -p /opt/kronos/results
sudo mkdir -p /opt/kronos/models
sudo mkdir -p /var/log/kronos

# 设置权限
sudo chown -R kronos:kronos /opt/kronos
sudo chown -R kronos:kronos /var/log/kronos
```

### 5. 创建Python虚拟环境

```bash
cd /opt/kronos

# 创建虚拟环境
sudo -u kronos python3 -m venv venv

# 激活虚拟环境并安装依赖
sudo -u kronos /opt/kronos/venv/bin/pip install --upgrade pip
sudo -u kronos /opt/kronos/venv/bin/pip install -r requirements.txt
sudo -u kronos /opt/kronos/venv/bin/pip install -r webui/requirements.txt
sudo -u kronos /opt/kronos/venv/bin/pip install gunicorn
```

### 6. 配置环境变量

```bash
# 创建环境配置文件
sudo -u kronos cp /opt/kronos/webui/.env.example /opt/kronos/.env

# 编辑配置文件
sudo nano /opt/kronos/.env
```

添加以下内容：

```bash
# 基本配置
SECRET_KEY=your-very-secret-key-change-this
FLASK_ENV=production
PORT=5000

# 模型配置
DEFAULT_MODEL=kronos-small
DEFAULT_DEVICE=cpu
MODEL_CACHE_DIR=/opt/kronos/models

# 数据目录
DATA_DIR=/opt/kronos/data
RESULTS_DIR=/opt/kronos/results

# 日志配置
LOG_LEVEL=INFO
LOG_FILE=/var/log/kronos/app.log

# CORS配置
CORS_ORIGINS=*
```

### 7. 配置Nginx

```bash
# 复制Nginx配置文件
sudo cp /opt/kronos/nginx/nginx.conf /etc/nginx/sites-available/kronos

# 启用站点
sudo ln -sf /etc/nginx/sites-available/kronos /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default

# 测试Nginx配置
sudo nginx -t

# 重启Nginx
sudo systemctl restart nginx
sudo systemctl enable nginx
```

### 8. 配置systemd服务

```bash
# 复制服务文件
sudo cp /opt/kronos/deploy/kronos-web.service /etc/systemd/system/

# 重新加载systemd
sudo systemctl daemon-reload

# 启用并启动服务
sudo systemctl enable kronos-web
sudo systemctl start kronos-web

# 检查服务状态
sudo systemctl status kronos-web
```

### 9. 配置日志轮转

```bash
# 复制日志轮转配置
sudo cp /opt/kronos/deploy/logrotate-kronos /etc/logrotate.d/kronos
```

### 10. 设置防火墙

```bash
# Ubuntu/Debian系统
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw --force enable

# CentOS/RHEL系统
sudo firewall-cmd --permanent --add-port=80/tcp
sudo firewall-cmd --permanent --add-port=443/tcp
sudo firewall-cmd --reload
```

### 11. 设置SSL证书（可选）

如果需要HTTPS，可以使用Let's Encrypt免费证书：

```bash
# 安装certbot
sudo apt-get install -y certbot python3-certbot-nginx

# 获取证书
sudo certbot --nginx -d your-domain.com

# 设置自动续期
sudo crontab -e
# 添加以下行
0 12 * * * /usr/bin/certbot renew --quiet
```

## 部署后验证

### 1. 检查服务状态

#### Docker部署：

```bash
# 查看容器状态
docker-compose ps

# 查看日志
docker-compose logs -f kronos-web
```

#### 传统部署：

```bash
# 检查服务状态
sudo systemctl status kronos-web

# 查看日志
sudo journalctl -u kronos-web -f
```

### 2. 访问应用

在浏览器中访问：`http://your-server-ip` 或 `http://your-domain.com`

### 3. 测试API

```bash
# 测试模型状态API
curl http://your-server-ip/api/model-status

# 测试预测API
curl -X POST http://your-server-ip/api/predict \
  -H "Content-Type: application/json" \
  -d '{"stock_code":"601012","lookback":100,"pred_len":30,"start_date":"2025-06-19T08:48","temperature":1,"top_p":0.9,"sample_count":3}'
```

## 常见问题与解决方案

### 1. 容器启动失败

**问题**：Docker容器启动失败

**解决方案**：
```bash
# 查看容器日志
docker-compose logs kronos-web

# 检查容器状态
docker-compose ps

# 重新构建容器
docker-compose down
docker-compose up -d --build
```

### 2. 服务无法访问

**问题**：浏览器无法访问应用

**解决方案**：
```bash
# 检查防火墙设置
sudo ufw status

# 检查端口是否被占用
sudo netstat -tlnp | grep :80

# 检查Nginx状态
sudo systemctl status nginx

# 查看Nginx日志
sudo tail -f /var/log/nginx/error.log
```

### 3. 模型加载失败

**问题**：Kronos模型无法加载

**解决方案**：
```bash
# 检查模型缓存目录权限
ls -la /opt/kronos/models/

# 查看应用日志
docker-compose logs kronos-web
# 或
sudo journalctl -u kronos-web -f
```

### 4. 内存不足

**问题**：服务器内存不足导致应用崩溃

**解决方案**：
- 增加服务器内存
- 优化模型配置，使用较小的模型
- 调整Gunicorn工作进程数量

## 维护与监控

### 1. 更新应用

#### Docker部署：

```bash
cd /opt/kronos

# 拉取最新代码
git pull

# 重新构建并启动容器
docker-compose down
docker-compose up -d --build
```

#### 传统部署：

```bash
cd /opt/kronos

# 拉取最新代码
sudo -u kronos git pull

# 重启服务
sudo systemctl restart kronos-web
```

### 2. 备份数据

```bash
# 创建备份脚本
cat > /opt/kronos/backup.sh << 'EOF'
#!/bin/bash
BACKUP_DIR="/opt/kronos/backups"
DATE=$(date +%Y%m%d_%H%M%S)

# 创建备份目录
mkdir -p $BACKUP_DIR

# 备份数据和结果
tar -czf $BACKUP_DIR/data_$DATE.tar.gz /opt/kronos/data /opt/kronos/results

# 删除7天前的备份
find $BACKUP_DIR -name "*.tar.gz" -mtime +7 -delete
EOF

chmod +x /opt/kronos/backup.sh

# 添加到crontab，每天凌晨2点备份
crontab -e
# 添加以下行
0 2 * * * /opt/kronos/backup.sh
```

### 3. 监控服务

#### 使用systemd监控（传统部署）：

```bash
# 查看服务状态
sudo systemctl status kronos-web

# 设置自动重启（已在服务文件中配置）
sudo systemctl daemon-reload
```

#### 使用Docker健康检查（Docker部署）：

健康检查已在Dockerfile中配置，Docker会自动监控容器状态。

### 4. 日志管理

#### Docker部署：

```bash
# 查看日志
docker-compose logs -f

# 日志轮转已在docker-compose.yml中配置
```

#### 传统部署：

```bash
# 查看日志
sudo journalctl -u kronos-web -f

# 日志轮转已在logrotate中配置
```

### 5. 性能优化

1. **调整Gunicorn工作进程数量**：
   - 根据服务器CPU核心数调整worker数量
   - 一般设置为(2 * CPU核心数) + 1

2. **使用Nginx缓存**：
   - 配置静态文件缓存
   - 启用Gzip压缩

3. **数据库优化**（如果使用）：
   - 配置连接池
   - 添加索引

4. **使用CDN**：
   - 静态资源使用CDN加速

## 总结

通过以上步骤，您已成功将Kronos股票预测系统部署到阿里云服务器上。系统现在可以通过公网IP或域名访问，并保持持续运行状态。

如果您在部署过程中遇到问题，请参考常见问题与解决方案部分，或查看相关日志文件获取更多信息。