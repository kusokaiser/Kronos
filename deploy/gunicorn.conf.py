# Gunicorn配置文件

# 服务器套接字
bind = "0.0.0.0:5000"
backlog = 2048

# 工作进程
workers = 4
worker_class = "sync"
worker_connections = 1000
timeout = 120
keepalive = 5
max_requests = 1000
max_requests_jitter = 100
preload_app = True

# 日志
accesslog = "/var/log/kronos/gunicorn_access.log"
errorlog = "/var/log/kronos/gunicorn_error.log"
loglevel = "info"
access_log_format = '%(h)s %(l)s %(u)s %(t)s "%(r)s" %(s)s %(b)s "%(f)s" "%(a)s" %(D)s'

# 进程命名
proc_name = "kronos-web"

# 安全
limit_request_line = 4094
limit_request_fields = 100
limit_request_field_size = 8190

# 服务器机制
daemon = False
pidfile = "/var/run/kronos-web.pid"
user = "kronos"
group = "kronos"
tmp_upload_dir = None

# SSL（如果需要）
# keyfile = "/path/to/keyfile"
# certfile = "/path/to/certfile"