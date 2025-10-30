# Kronos股票预测系统部署指南

本文档提供将Kronos股票预测系统部署到阿里云服务器的详细指南。

## 目录

1. [部署前准备](#部署前准备)
2. [Docker部署方式](#docker部署方式)
3. [传统部署方式](#传统部署方式)
4. [配置说明](#配置说明)
5. [维护与监控](#维护与监控)
6. [故障排除](#故障排除)

## 部署前准备

### 1. 服务器要求

- 操作系统：Ubuntu 20.04+ / CentOS 8+ / Debian 10+
- 内存：最低2GB，推荐4GB+
- 磁盘空间：最低20GB，推荐50GB+
- 网络：公网IP，开放80和443端口

### 2. 安装Docker（可选）

如果选择Docker部署方式，需要先安装Docker和Docker Compose：

```bash
# 安装Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# 安装Docker Compose
curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# 启动Docker服务
systemctl enable docker
systemctl start docker
```

### 3. 准备项目代码

将项目代码上传到服务器：

```bash
# 使用Git克隆（如果代码在Git仓库）
git clone https://github.com/your-username/Kronos-stock-prediction.git

# 或者使用SCP上传本地代码
scp -r /path/to/Kronos-stock-prediction root@your-server:/opt/
```

## Docker部署方式

Docker部署方式更为简单，推荐大多数用户使用。

### 1. 执行部署脚本

```bash
cd /opt/Kronos-stock-prediction
chmod +x deploy/docker-deploy.sh
sudo ./deploy/docker-deploy.sh
```

### 2. 验证部署

部署完成后，可以通过以下命令验证：

```bash
# 查看容器状态
docker-compose ps

# 查看日志
docker-compose logs -f

# 访问Web界面
curl http://localhost
```

### 3. 常用Docker命令

```bash
# 重启服务
docker-compose restart

# 停止服务
docker-compose down

# 更新服务
docker-compose pull && docker-compose up -d

# 查看资源使用情况
docker stats
```

## 传统部署方式

传统部署方式提供了更多的控制权，适合有特殊需求的场景。

### 1. 执行部署脚本

```bash
cd /opt/Kronos-stock-prediction
chmod +x deploy/traditional-deploy.sh
sudo ./deploy/traditional-deploy.sh
```

### 2. 验证部署

```bash
# 检查服务状态
systemctl status nginx
systemctl status kronos-web

# 查看应用日志
journalctl -u kronos-web -f

# 访问Web界面
curl http://localhost
```

### 3. 常用系统命令

```bash
# 重启应用
systemctl restart kronos-web

# 重启Nginx
systemctl restart nginx

# 查看应用日志
journalctl -u kronos-web -f

# 查看Nginx日志
tail -f /var/log/nginx/access.log
```

## 配置说明

### 1. 环境变量配置

部署完成后，可以通过修改`.env`文件来调整应用配置：

```bash
# 编辑环境配置文件
nano /opt/kronos/.env
```

主要配置项：

- `SECRET_KEY`: Flask应用密钥
- `FLASK_ENV`: 运行环境（development/production）
- `PORT`: 应用端口
- `DEFAULT_MODEL`: 默认模型
- `LOG_LEVEL`: 日志级别

### 2. Nginx配置

Nginx配置文件位于`/etc/nginx/sites-available/kronos`（Ubuntu/Debian）或`/etc/nginx/conf.d/kronos.conf`（CentOS/RHEL）。

修改配置后，需要重新加载Nginx：

```bash
# 测试配置
nginx -t

# 重新加载配置
nginx -s reload
```

### 3. SSL证书配置（可选）

如果需要启用HTTPS，需要配置SSL证书：

1. 获取SSL证书（可以使用Let's Encrypt免费证书）
2. 修改Nginx配置文件，启用HTTPS配置
3. 重新加载Nginx配置

使用Let's Encrypt获取证书的示例：

```bash
# 安装Certbot
apt-get install certbot python3-certbot-nginx

# 获取证书
certbot --nginx -d your-domain.com
```

## 维护与监控

### 1. 日志管理

应用日志位于以下位置：

- 应用日志：`/var/log/kronos/`
- Nginx日志：`/var/log/nginx/`
- Docker日志：`docker-compose logs`

日志轮转已配置，默认保留30天的日志。

### 2. 性能监控

可以使用以下工具监控服务器性能：

```bash
# 查看系统资源使用
htop

# 查看磁盘使用
df -h

# 查看内存使用
free -h

# 查看网络连接
netstat -tulpn
```

### 3. 备份策略

建议定期备份以下数据：

- 应用数据：`/opt/kronos/data/`
- 预测结果：`/opt/kronos/results/`
- 配置文件：`/opt/kronos/.env`

备份脚本示例：

```bash
#!/bin/bash
BACKUP_DIR="/backup/kronos"
DATE=$(date +%Y%m%d_%H%M%S)

mkdir -p $BACKUP_DIR

# 备份数据
tar -czf $BACKUP_DIR/data_$DATE.tar.gz /opt/kronos/data /opt/kronos/results

# 备份配置
cp /opt/kronos/.env $BACKUP_DIR/env_$DATE

# 清理旧备份（保留7天）
find $BACKUP_DIR -name "*.tar.gz" -mtime +7 -delete
find $BACKUP_DIR -name "env_*" -mtime +7 -delete
```

## 故障排除

### 1. 应用无法访问

检查步骤：

1. 检查服务状态：
   ```bash
   systemctl status nginx
   systemctl status kronos-web
   ```

2. 检查端口是否被占用：
   ```bash
   netstat -tulpn | grep :80
   netstat -tulpn | grep :5000
   ```

3. 检查防火墙设置：
   ```bash
   ufw status
   firewall-cmd --list-all
   ```

4. 查看应用日志：
   ```bash
   journalctl -u kronos-web -f
   ```

### 2. 模型加载失败

检查步骤：

1. 检查模型文件是否存在：
   ```bash
   ls -la /opt/kronos/models/
   ```

2. 检查模型文件权限：
   ```bash
   chown -R kronos:kronos /opt/kronos/models/
   ```

3. 查看应用日志，确认具体错误信息。

### 3. 性能问题

优化建议：

1. 增加服务器内存
2. 调整Gunicorn工作进程数：
   ```bash
   # 编辑配置文件
   nano /opt/kronos/deploy/gunicorn.conf.py
   
   # 修改workers数量，通常为CPU核心数*2+1
   workers = 4
   ```

3. 启用Nginx缓存：
   ```nginx
   location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg)$ {
       expires 1y;
       add_header Cache-Control "public, immutable";
   }
   ```

### 4. 更新应用

更新应用步骤：

1. 备份当前数据：
   ```bash
   cp -r /opt/kronos/data /backup/kronos/data_$(date +%Y%m%d)
   cp -r /opt/kronos/results /backup/kronos/results_$(date +%Y%m%d)
   ```

2. 更新代码：
   ```bash
   cd /opt/kronos
   git pull origin main
   ```

3. 更新依赖：
   ```bash
   sudo -u kronos /opt/kronos/venv/bin/pip install -r requirements.txt
   ```

4. 重启服务：
   ```bash
   systemctl restart kronos-web
   ```

## 联系支持

如果在部署过程中遇到问题，可以通过以下方式获取支持：

1. 查看项目文档
2. 提交Issue到GitHub仓库
3. 联系技术支持团队

---

**注意**：在生产环境中，请确保定期更新系统和依赖包，以保持安全性。