# 生产环境配置
import os
from datetime import timedelta

class ProductionConfig:
    """生产环境配置"""
    # 基本配置
    SECRET_KEY = os.environ.get('SECRET_KEY') or 'your-secret-key-change-in-production'
    
    # Flask配置
    DEBUG = False
    TESTING = False
    
    # 服务器配置
    HOST = '0.0.0.0'
    PORT = int(os.environ.get('PORT', 5000))
    
    # 数据库配置（如果需要）
    # SQLALCHEMY_DATABASE_URI = os.environ.get('DATABASE_URL') or 'sqlite:///kronos.db'
    
    # 日志配置
    LOG_LEVEL = 'INFO'
    LOG_FILE = os.environ.get('LOG_FILE') or '/var/log/kronos/app.log'
    
    # 模型配置
    MODEL_CACHE_DIR = os.environ.get('MODEL_CACHE_DIR') or '/app/models'
    DEFAULT_MODEL = os.environ.get('DEFAULT_MODEL', 'kronos-small')
    DEFAULT_DEVICE = os.environ.get('DEFAULT_DEVICE', 'cpu')
    
    # 数据存储配置
    DATA_DIR = os.environ.get('DATA_DIR') or '/app/data'
    RESULTS_DIR = os.environ.get('RESULTS_DIR') or '/app/results'
    MAX_CONTENT_LENGTH = 100 * 1024 * 1024  # 100MB
    
    # 安全配置
    SESSION_COOKIE_SECURE = True
    SESSION_COOKIE_HTTPONLY = True
    SESSION_COOKIE_SAMESITE = 'Lax'
    PERMANENT_SESSION_LIFETIME = timedelta(hours=24)
    
    # CORS配置
    CORS_ORIGINS = os.environ.get('CORS_ORIGINS', '*').split(',')
    
    # 性能配置
    MAX_PREDICTION_LENGTH = int(os.environ.get('MAX_PREDICTION_LENGTH', 120))
    MAX_CONCURRENT_REQUESTS = int(os.environ.get('MAX_CONCURRENT_REQUESTS', 10))
    
    # 监控配置
    ENABLE_METRICS = os.environ.get('ENABLE_METRICS', 'False').lower() == 'true'
    METRICS_PORT = int(os.environ.get('METRICS_PORT', 9090))

class DevelopmentConfig(ProductionConfig):
    """开发环境配置"""
    DEBUG = True
    LOG_LEVEL = 'DEBUG'
    SESSION_COOKIE_SECURE = False
    
class TestingConfig(ProductionConfig):
    """测试环境配置"""
    TESTING = True
    LOG_LEVEL = 'DEBUG'

# 配置字典
config = {
    'production': ProductionConfig,
    'development': DevelopmentConfig,
    'testing': TestingConfig,
    'default': ProductionConfig
}