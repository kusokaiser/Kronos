# 使用Python 3.11作为基础镜像（兼容性更好）
FROM python:3.11-slim

# 设置工作目录
WORKDIR /app

# 设置环境变量
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    DEBIAN_FRONTEND=noninteractive

# 安装系统依赖
RUN apt-get update && apt-get install -y \
    build-essential \
    curl \
    software-properties-common \
    git \
    && rm -rf /var/lib/apt/lists/*

# 复制requirements文件
COPY requirements.txt .
COPY webui/requirements.txt ./webui/

# 升级pip并安装Python依赖
RUN pip install --upgrade pip setuptools wheel && \
    pip install --no-cache-dir -r requirements.txt && \
    pip install --no-cache-dir -r webui/requirements.txt && \
    pip install gunicorn

# 复制项目文件
COPY . .

# 创建必要的目录
RUN mkdir -p /app/data /app/results /app/models /var/log/kronos

# 设置权限
RUN chmod +x webui/production_run.py

# 暴露端口
EXPOSE 5000

# 健康检查
HEALTHCHECK --interval=30s --timeout=30s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:5000/api/model-status || exit 1

# 启动命令
CMD ["python", "webui/production_run.py", "--host", "0.0.0.0", "--port", "5000", "--config", "production"]