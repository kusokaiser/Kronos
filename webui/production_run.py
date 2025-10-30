#!/usr/bin/env python3
"""
Kronos Web UI 生产环境启动脚本
"""

import os
import sys
import logging
from logging.handlers import RotatingFileHandler
import argparse

# 添加父目录到路径，以便导入模型
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

def setup_logging(app):
    """配置日志"""
    log_level = getattr(logging, app.config.get('LOG_LEVEL', 'INFO'))
    log_file = app.config.get('LOG_FILE')
    
    # 创建日志目录
    if log_file:
        log_dir = os.path.dirname(log_file)
        os.makedirs(log_dir, exist_ok=True)
    
    # 配置日志格式
    formatter = logging.Formatter(
        '%(asctime)s %(levelname)s: %(message)s [in %(pathname)s:%(lineno)d]'
    )
    
    # 文件日志处理器
    if log_file:
        file_handler = RotatingFileHandler(
            log_file, maxBytes=10240000, backupCount=10
        )
        file_handler.setFormatter(formatter)
        file_handler.setLevel(log_level)
        app.logger.addHandler(file_handler)
    
    # 控制台日志处理器
    stream_handler = logging.StreamHandler()
    stream_handler.setFormatter(formatter)
    stream_handler.setLevel(log_level)
    app.logger.addHandler(stream_handler)
    
    app.logger.setLevel(log_level)
    app.logger.info('Kronos Web UI startup')

def create_app(config_name=None):
    """创建Flask应用"""
    from flask import Flask
    from flask_cors import CORS
    import app as webui_app  # 导入原有的app模块
    
    # 创建Flask应用
    flask_app = Flask(__name__)
    
    # 加载配置
    if config_name is None:
        config_name = os.environ.get('FLASK_ENV', 'production')
    
    from config import config
    flask_app.config.from_object(config[config_name])
    
    # 设置日志
    setup_logging(flask_app)
    
    # 启用CORS
    CORS(flask_app, origins=flask_app.config['CORS_ORIGINS'])
    
    # 创建必要的目录
    for dir_path in [
        flask_app.config.get('MODEL_CACHE_DIR'),
        flask_app.config.get('DATA_DIR'),
        flask_app.config.get('RESULTS_DIR')
    ]:
        if dir_path:
            os.makedirs(dir_path, exist_ok=True)
    
    # 注册蓝图和路由
    # 这里需要根据原有app.py的内容进行适配
    # 暂时使用原有app.py的路由
    flask_app = webui_app.create_production_app(flask_app)
    
    return flask_app

def main():
    """主函数"""
    parser = argparse.ArgumentParser(description='Kronos Stock Prediction Web UI')
    parser.add_argument('--host', default='0.0.0.0', help='Host to bind to')
    parser.add_argument('--port', type=int, default=5000, help='Port to bind to')
    parser.add_argument('--config', default='production', help='Configuration name')
    parser.add_argument('--workers', type=int, default=1, help='Number of worker processes')
    
    args = parser.parse_args()
    
    # 创建应用
    app = create_app(args.config)
    
    # 检查模型可用性
    try:
        from model import Kronos, KronosTokenizer, KronosPredictor
        app.logger.info("Kronos model library available")
    except ImportError:
        app.logger.warning("Kronos model library not available, will use simulated prediction")
    
    # 启动服务器
    if args.workers > 1:
        # 使用Gunicorn启动多进程服务器
        from gunicorn.app.base import BaseApplication
        
        class Application(BaseApplication):
            def __init__(self, app, options=None):
                self.options = options or {}
                self.application = app
                super().__init__()
            
            def load_config(self):
                config = {key: value for key, value in self.options.items()
                         if key in self.cfg.settings and value is not None}
                for key, value in config.items():
                    self.cfg.set(key.lower(), value)
            
            def load(self):
                return self.application
        
        options = {
            'bind': f'{args.host}:{args.port}',
            'workers': args.workers,
            'timeout': 120,
            'keepalive': 5,
            'max_requests': 1000,
            'max_requests_jitter': 100,
            'preload_app': True,
        }
        
        Application(app, options).run()
    else:
        # 单进程模式
        app.run(host=args.host, port=args.port, debug=False)

if __name__ == "__main__":
    main()