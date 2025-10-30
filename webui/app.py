import os
import pandas as pd
import numpy as np
import json
import plotly.graph_objects as go
import plotly.utils
from flask import Flask, render_template, request, jsonify
from flask_cors import CORS
import sys
import warnings
import datetime
from datetime import timedelta
import akshare as ak
import time
import random
import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry
import holidays
warnings.filterwarnings('ignore')

# Add project root directory to path
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

try:
    from model import Kronos, KronosTokenizer, KronosPredictor
    MODEL_AVAILABLE = True
except ImportError:
    MODEL_AVAILABLE = False
    print("Warning: Kronos model cannot be imported, will use simulated data for demonstration")

# Global variables to store models
tokenizer = None
model = None
predictor = None

# Available model configurations
AVAILABLE_MODELS = {
    'kronos-mini': {
        'name': 'Kronos-mini',
        'model_id': 'NeoQuasar/Kronos-mini',
        'tokenizer_id': 'NeoQuasar/Kronos-Tokenizer-2k',
        'context_length': 2048,
        'params': '4.1M',
        'description': 'Lightweight model, suitable for fast prediction'
    },
    'kronos-small': {
        'name': 'Kronos-small',
        'model_id': 'NeoQuasar/Kronos-small',
        'tokenizer_id': 'NeoQuasar/Kronos-Tokenizer-base',
        'context_length': 512,
        'params': '24.7M',
        'description': 'Small model, balanced performance and speed'
    },
    'kronos-base': {
        'name': 'Kronos-base',
        'model_id': 'NeoQuasar/Kronos-base',
        'tokenizer_id': 'NeoQuasar/Kronos-Tokenizer-base',
        'context_length': 512,
        'params': '102.3M',
        'description': 'Base model, provides better prediction quality'
    }
}

# Import Flask components
from flask import Flask, render_template, request, jsonify
from flask_cors import CORS

def create_app(config_name=None):
    """应用工厂函数"""
    app = Flask(__name__)
    
    # 加载配置
    if config_name is None:
        config_name = os.environ.get('FLASK_ENV', 'development')  # 改为development
    
    try:
        from config import config
        app.config.from_object(config[config_name])
    except ImportError:
        # 如果没有配置文件，使用默认配置
        app.config['DEBUG'] = True  # 开发环境默认开启调试
        app.config['SECRET_KEY'] = os.environ.get('SECRET_KEY', 'dev-secret-key')
        # 使用本地目录路径
        app.config['MODEL_CACHE_DIR'] = os.environ.get('MODEL_CACHE_DIR', './models')
        app.config['DEFAULT_MODEL'] = os.environ.get('DEFAULT_MODEL', 'kronos-small')
        app.config['DEFAULT_DEVICE'] = os.environ.get('DEFAULT_DEVICE', 'cpu')
        app.config['DATA_DIR'] = os.environ.get('DATA_DIR', './data')
        app.config['RESULTS_DIR'] = os.environ.get('RESULTS_DIR', './prediction_results')
        app.config['MAX_PREDICTION_LENGTH'] = int(os.environ.get('MAX_PREDICTION_LENGTH', 500))
        app.config['MAX_CONCURRENT_REQUESTS'] = int(os.environ.get('MAX_CONCURRENT_REQUESTS', 10))
        app.config['LOG_LEVEL'] = os.environ.get('LOG_LEVEL', 'INFO')
        app.config['LOG_FILE'] = os.environ.get('LOG_FILE', './app.log')
        app.config['CORS_ORIGINS'] = os.environ.get('CORS_ORIGINS', '*').split(',')
    
    # 启用CORS
    CORS(app, origins=app.config['CORS_ORIGINS'])
    
    # 创建必要的目录 - 只在本地环境创建
    if config_name == 'development':
        for dir_path in [
            app.config.get('MODEL_CACHE_DIR'),
            app.config.get('DATA_DIR'),
            app.config.get('RESULTS_DIR')
        ]:
            if dir_path and not dir_path.startswith('/app'):
                os.makedirs(dir_path, exist_ok=True)
    
    # 注册路由
    register_routes(app)
    
    return app

def register_routes(app):
    """注册所有路由"""
    
    @app.route('/')
    def index():
        """主页"""
        return render_template('index.html')
    
    @app.route('/api/data-files')
    def get_data_files():
        """获取可用股票代码列表"""
        try:
            stock_codes = load_data_files()
            return jsonify({'success': True, 'stocks': stock_codes})
        except Exception as e:
            return jsonify({'error': str(e)}), 500
    
    @app.route('/api/load-data', methods=['POST'])
    def load_data():
        """加载股票数据"""
        try:
            data = request.get_json()
            stock_code = data.get('stock_code')
            
            if not stock_code:
                return jsonify({'error': 'Stock code is required'}), 400
            
            # 下载股票数据
            df = download_stock_data(stock_code)
            if df is None:
                return jsonify({'error': f'Failed to download data for stock {stock_code}'}), 400
            
            # 重置索引，将timestamps从索引变为列
            df = df.reset_index()
            
            # 返回 data summary
            data_summary = {
                'rows': len(df),
                'columns': list(df.columns),
                'date_range': {
                    'start': df['timestamps'].min().isoformat(),
                    'end': df['timestamps'].max().isoformat()
                },
                'price_range': {
                    'open': {'min': float(df['open'].min()), 'max': float(df['open'].max())},
                    'high': {'min': float(df['high'].min()), 'max': float(df['high'].max())},
                    'low': {'min': float(df['low'].min()), 'max': float(df['low'].max())},
                    'close': {'min': float(df['close'].min()), 'max': float(df['close'].max())}
                },
                'sample_data': df.head(10).to_dict('records')
            }
            
            return jsonify({
                'success': True,
                'data_summary': data_summary,
                'stock_code': stock_code
            })
            
        except Exception as e:
            return jsonify({'error': str(e)}), 500
    
    @app.route('/api/predict', methods=['POST'])
    def predict():
        """执行预测"""
        global tokenizer, model, predictor
        
        try:
            data = request.get_json()
            stock_code = data.get('stock_code')
            model_key = data.get('model_key', 'kronos-small')
            device = data.get('device', 'cpu')
            lookback = int(data.get('lookback', 400))
            pred_len = int(data.get('pred_len', 120))
            temperature = float(data.get('temperature', 1.0))
            top_p = float(data.get('top_p', 0.9))
            sample_count = int(data.get('sample_count', 1))
            prediction_type = data.get('prediction_type', 'latest')
            start_date = data.get('start_date', None)
            
            # 验证参数
            if pred_len > app.config.get('MAX_PREDICTION_LENGTH', 500):
                return jsonify({'error': f'Prediction length exceeds maximum limit ({app.config.get("MAX_PREDICTION_LENGTH", 500)})'}), 400
            
            if not stock_code:
                return jsonify({'error': 'Stock code is required'}), 400
            
            # 下载股票数据
            df = download_stock_data(stock_code)
            if df is None:
                return jsonify({'error': f'Failed to download data for stock {stock_code}'}), 400
            
            # 重置索引，将timestamps从索引变为列
            df = df.reset_index()
            
            # 检查数据长度
            if len(df) < lookback:
                return jsonify({'error': f'Insufficient data: need at least {lookback} data points, got {len(df)}'}), 400
            
            # 加载模型（如果尚未加载）
            if MODEL_AVAILABLE and (predictor is None or predictor.model_name != model_key):
                model_config = AVAILABLE_MODELS[model_key]
                
                # 加载tokenizer和模型
                tokenizer = KronosTokenizer.from_pretrained(model_config['tokenizer_id'])
                model = Kronos.from_pretrained(model_config['model_id'])
                
                # 创建predictor
                predictor = KronosPredictor(model, tokenizer, device=device, max_context=model_config['context_length'])
                predictor.model_name = model_key
            
            # 执行预测
            if MODEL_AVAILABLE and predictor is not None:
                # 使用真实模型预测
                # 提取价格数据
                price_data = df[['open', 'high', 'low', 'close']].values
                
                # 根据预测类型选择数据
                if prediction_type == 'latest':
                    # 使用最新数据
                    x_df = df.iloc[-lookback:].copy()
                elif prediction_type == 'custom_range' and start_date:
                    # 使用自定义时间范围
                    start_dt = pd.to_datetime(start_date)
                    mask = df['timestamps'] >= start_dt
                    time_range_df = df[mask]
                    
                    if len(time_range_df) < lookback:
                        return jsonify({'error': f'Insufficient data in selected time range: need at least {lookback} data points, got {len(time_range_df)}'}), 400
                    
                    x_df = time_range_df.iloc[:lookback].copy()
                else:
                    # 默认使用最新数据
                    x_df = df.iloc[-lookback:].copy()
                
                # 执行预测
                # 计算时间戳
                historical_timestamps = x_df['timestamps'] if 'timestamps' in x_df.columns else pd.date_range(start='2020-01-01', periods=len(x_df), freq='D')
                
                # 确保时间戳是Series类型而不是DatetimeIndex
                if isinstance(historical_timestamps, pd.DatetimeIndex):
                    historical_timestamps = pd.Series(historical_timestamps)
                
                # 计算预测时间戳
                last_timestamp = historical_timestamps.iloc[-1]
                time_diff = historical_timestamps.iloc[1] - historical_timestamps.iloc[0] if len(historical_timestamps) > 1 else pd.Timedelta(days=1)
                future_timestamps = pd.date_range(
                    start=last_timestamp + time_diff,
                    periods=pred_len,
                    freq=time_diff
                )
                
                # 确保预测时间戳是Series类型而不是DatetimeIndex
                if isinstance(future_timestamps, pd.DatetimeIndex):
                    future_timestamps = pd.Series(future_timestamps)
                
                # 调用模型预测
                pred_df = predictor.predict(
                    df=x_df,
                    x_timestamp=historical_timestamps,
                    y_timestamp=future_timestamps,
                    pred_len=pred_len,
                    T=temperature,  # 使用T而不是temperature
                    top_p=top_p,
                    sample_count=sample_count,
                    verbose=False
                )
            else:
                # 使用模拟数据
                if prediction_type == 'latest':
                    x_df = df.iloc[-lookback:].copy()
                elif prediction_type == 'custom_range' and start_date:
                    start_dt = pd.to_datetime(start_date)
                    mask = df['timestamps'] >= start_dt
                    time_range_df = df[mask]
                    
                    if len(time_range_df) < lookback:
                        return jsonify({'error': f'Insufficient data in selected time range: need at least {lookback} data points, got {len(time_range_df)}'}), 400
                    
                    x_df = time_range_df.iloc[:lookback].copy()
                else:
                    x_df = df.iloc[-lookback:].copy()
                
                # 生成模拟预测数据
                pred_df = generate_mock_prediction(x_df, pred_len)
            
            # 获取实际数据（用于比较）
            actual_data = []
            actual_df = None
            
            if prediction_type == 'custom_range' and start_date:
                # Custom time range: get actual data after selected window
                start_dt = pd.to_datetime(start_date)
                mask = df['timestamps'] >= start_dt
                time_range_df = df[mask]
                
                # Get last 120 data points within selected window as actual values
                actual_df = time_range_df.iloc[lookback:lookback+pred_len]
                
                for i, (_, row) in enumerate(actual_df.iterrows()):
                    actual_data.append({
                        'timestamp': row['timestamps'].isoformat(),
                        'open': float(row['open']),
                        'high': float(row['high']),
                        'low': float(row['low']),
                        'close': float(row['close']),
                        'volume': float(row['volume']) if 'volume' in row else 0,
                        'amount': float(row['amount']) if 'amount' in row else 0
                    })
            else:  # Latest data
                # Prediction uses first 400 data points
                # Actual data should be 120 data points after first 400 data points
                if len(df) >= lookback + pred_len:
                    actual_df = df.iloc[lookback:lookback+pred_len]
                    for i, (_, row) in enumerate(actual_df.iterrows()):
                        actual_data.append({
                            'timestamp': row['timestamps'].isoformat(),
                            'open': float(row['open']),
                            'high': float(row['high']),
                            'low': float(row['low']),
                            'close': float(row['close']),
                            'volume': float(row['volume']) if 'volume' in row else 0,
                            'amount': float(row['amount']) if 'amount' in row else 0
                        })
            
            # Create chart - pass historical data start position
            if start_date:
                # Custom time period: find starting position of historical data in original df
                start_dt = pd.to_datetime(start_date)
                mask = df['timestamps'] >= start_dt
                historical_start_idx = df[mask].index[0] if len(df[mask]) > 0 else 0
            else:
                # Latest data: start from beginning
                historical_start_idx = 0
            
            chart_json = create_prediction_chart(df, pred_df, lookback, pred_len, actual_df, historical_start_idx)
            
            # Prepare prediction result data - fix timestamp calculation logic
            if 'timestamps' in df.columns:
                if start_date:
                    # Custom time period: use selected window data to calculate timestamps
                    start_dt = pd.to_datetime(start_date)
                    mask = df['timestamps'] >= start_dt
                    time_range_df = df[mask]
                    
                    if len(time_range_df) >= lookback:
                        # Calculate prediction timestamps starting from last time point of selected window
                        last_timestamp = time_range_df['timestamps'].iloc[lookback-1]
                        time_diff = df['timestamps'].iloc[1] - df['timestamps'].iloc[0]
                        future_timestamps = pd.date_range(
                            start=last_timestamp + time_diff,
                            periods=pred_len,
                            freq=time_diff
                        )
                    else:
                        future_timestamps = []
                else:
                    # Latest data: calculate from last time point of entire data file
                    last_timestamp = df['timestamps'].iloc[-1]
                    time_diff = df['timestamps'].iloc[1] - df['timestamps'].iloc[0]
                    future_timestamps = pd.date_range(
                        start=last_timestamp + time_diff,
                        periods=pred_len,
                        freq=time_diff
                    )
            else:
                future_timestamps = range(len(df), len(df) + pred_len)
            
            prediction_results = []
            for i, (_, row) in enumerate(pred_df.iterrows()):
                prediction_results.append({
                    'timestamp': future_timestamps[i].isoformat() if i < len(future_timestamps) else f"T{i}",
                    'open': float(row['open']),
                    'high': float(row['high']),
                    'low': float(row['low']),
                    'close': float(row['close']),
                    'volume': float(row['volume']) if 'volume' in row else 0,
                    'amount': float(row['amount']) if 'amount' in row else 0
                })
            
            # Save prediction results to file
            try:
                save_prediction_results(
                    stock_code=stock_code,
                    prediction_type=prediction_type,
                    prediction_results=prediction_results,
                    actual_data=actual_data,
                    input_data=x_df,
                    prediction_params={
                        'lookback': lookback,
                        'pred_len': pred_len,
                        'temperature': temperature,
                        'top_p': top_p,
                        'sample_count': sample_count,
                        'start_date': start_date if start_date else 'latest'
                    }
                )
            except Exception as e:
                app.logger.error(f"Failed to save prediction results: {e}")
            
            return jsonify({
                'success': True,
                'prediction_type': prediction_type,
                'chart': chart_json,
                'prediction_results': prediction_results,
                'actual_data': actual_data,
                'has_comparison': len(actual_data) > 0,
                'message': f'Prediction completed, generated {pred_len} prediction points' + (f', including {len(actual_data)} actual data points for comparison' if len(actual_data) > 0 else '')
            })
            
        except Exception as e:
            app.logger.error(f"Prediction failed: {str(e)}")
            return jsonify({'error': f'Prediction failed: {str(e)}'}), 500
    
    @app.route('/api/load-model', methods=['POST'])
    def load_model():
        """Load Kronos model"""
        global tokenizer, model, predictor
        
        try:
            if not MODEL_AVAILABLE:
                return jsonify({'error': 'Kronos model library not available'}), 400
            
            data = request.get_json()
            model_key = data.get('model_key', 'kronos-small')
            device = data.get('device', 'cpu')
            
            if model_key not in AVAILABLE_MODELS:
                return jsonify({'error': f'Unsupported model: {model_key}'}), 400
            
            model_config = AVAILABLE_MODELS[model_key]
            
            # Load tokenizer and model
            tokenizer = KronosTokenizer.from_pretrained(model_config['tokenizer_id'])
            model = Kronos.from_pretrained(model_config['model_id'])
            
            # Create predictor
            predictor = KronosPredictor(model, tokenizer, device=device, max_context=model_config['context_length'])
            predictor.model_name = model_key
            
            return jsonify({
                'success': True,
                'message': f'Model loaded successfully: {model_config["name"]} ({model_config["params"]}) on {device}',
                'model_info': {
                    'name': model_config['name'],
                    'params': model_config['params'],
                    'context_length': model_config['context_length'],
                    'description': model_config['description']
                }
            })
            
        except Exception as e:
            app.logger.error(f"Model loading failed: {str(e)}")
            return jsonify({'error': f'Model loading failed: {str(e)}'}), 500
    
    @app.route('/api/available-models')
    def get_available_models():
        """Get available model list"""
        return jsonify({
            'models': AVAILABLE_MODELS,
            'model_available': MODEL_AVAILABLE
        })
    
    @app.route('/api/model-status')
    def get_model_status():
        """获取模型状态"""
        if MODEL_AVAILABLE:
            if predictor is not None:
                return jsonify({
                    'available': True,
                    'loaded': True,
                    'message': 'Kronos model loaded and available',
                    'current_model': {
                        'name': predictor.model.__class__.__name__,
                        'device': str(next(predictor.model.parameters()).device)
                    }
                })
            else:
                return jsonify({
                    'available': True,
                    'loaded': False,
                    'message': 'Kronos model available but not loaded'
                })
        else:
            return jsonify({
                'available': False,
                'loaded': False,
                'message': 'Kronos model library not available, please install related dependencies'
            })
    
    return app

def create_production_app(flask_app):
    """为生产环境创建应用"""
    # 复制原有app的路由到新应用
    register_routes(flask_app)
    return flask_app

def is_trading_day(date):
    """判断是否为交易日（排除周末和节假日）"""
    # 排除周末
    if date.weekday() >= 5:  # 5=周六, 6=周日
        return False
    # 排除节假日
    cn_holidays = holidays.China()
    if date in cn_holidays:
        return False
    return True

def generate_trading_days(start_date, num_days):
    """生成指定数量的交易日"""
    trading_days = []
    current_date = start_date
    
    while len(trading_days) < num_days:
        if is_trading_day(current_date):
            trading_days.append(current_date)
        current_date += timedelta(days=1)
    
    return trading_days

def download_stock_data(stock_code, days=100, max_retries=5):
    """下载股票数据"""
    # 配置重试策略
    session = requests.Session()
    retry_strategy = Retry(
        total=2,
        backoff_factor=2,
        status_forcelist=[429, 500, 502, 503, 504],
        allowed_methods=["HEAD", "GET", "OPTIONS"]
    )
    adapter = HTTPAdapter(max_retries=retry_strategy)
    session.mount("http://", adapter)
    session.mount("https://", adapter)
    
    for attempt in range(max_retries):
        try:
            if attempt > 0:
                print(f"正在重试下载股票 {stock_code} 的数据... (第 {attempt + 1} 次)")
                # 递增等待时间，并添加随机抖动
                wait_time = 8 * attempt + random.uniform(1, 3)
                print(f"⏳ 等待 {wait_time:.1f} 秒后重试...")
                time.sleep(wait_time)
            else:
                print(f"正在下载股票 {stock_code} 的数据...")
            
            # 计算日期范围（最近100个交易日）
            end_date = datetime.datetime.now()
            start_date = end_date - timedelta(days=days*2)  # 多取一些天数确保有足够的交易日
            
            print(f"   请求日期范围: {start_date.strftime('%Y-%m-%d')} 至 {end_date.strftime('%Y-%m-%d')}")
            
            # 添加请求前的短暂延迟，避免请求过于频繁
            if attempt > 0:
                time.sleep(2)
            
            # 使用akshare下载数据
            data = ak.stock_zh_a_hist(
                symbol=stock_code,
                period="daily",
                start_date=start_date.strftime('%Y%m%d'),
                end_date=end_date.strftime('%Y%m%d'),
                adjust="qfq"  # 前复权
            )
            
            if data.empty:
                print(f"❌ 股票 {stock_code}: 未找到数据")
                return None
            
            # 重命名列以匹配Kronos格式
            data = data.rename(columns={
                '日期': 'timestamps',
                '开盘': 'open',
                '收盘': 'close',
                '最高': 'high',
                '最低': 'low',
                '成交量': 'volume',
                '成交额': 'amount'
            })
            
            # 设置日期为索引
            data['timestamps'] = pd.to_datetime(data['timestamps'])
            data = data.set_index('timestamps')
            
            # 只取最近100个交易日
            if len(data) > days:
                data = data.tail(days)
            
            print(f"✅ 股票 {stock_code}: 成功下载 {len(data)} 条记录")
            print(f"   数据范围: {data.index[0].strftime('%Y-%m-%d')} 至 {data.index[-1].strftime('%Y-%m-%d')}")
            
            return data
            
        except Exception as e:
            error_msg = str(e)
            print(f"❌ 股票 {stock_code}: 下载失败 (第 {attempt + 1} 次) - {error_msg}")
            
            # 分析错误类型
            if "Connection reset by peer" in error_msg:
                print("   🔍 分析: 连接被服务器重置，可能是请求过于频繁")
            elif "timeout" in error_msg.lower():
                print("   🔍 分析: 请求超时，网络可能较慢")
            elif "Connection aborted" in error_msg:
                print("   🔍 分析: 连接被中断，可能是网络不稳定")
            
            if attempt == max_retries - 1:
                print(f"❌ 股票 {stock_code}: 经过 {max_retries} 次尝试后仍然失败")
                print("💡 建议:")
                print("   1. 检查网络连接是否稳定")
                print("   2. 稍后重试（服务器可能负载较高）")
                print("   3. 确认股票代码是否正确")
                print("   4. 尝试使用其他网络环境")
                return None
            else:
                # 更长的等待时间
                wait_time = 8 * (attempt + 1)
                print(f"⏳ 等待 {wait_time} 秒后重试...")
                time.sleep(wait_time)
    
    return None

def get_stock_codes():
    """获取常用股票代码列表"""
    # 返回一些常用的股票代码
    stock_codes = [
        {'code': '000001', 'name': '平安银行', 'market': '深交所主板'},
        {'code': '000002', 'name': '万科A', 'market': '深交所主板'},
        {'code': '000858', 'name': '五粮液', 'market': '深交所主板'},
        {'code': '002415', 'name': '海康威视', 'market': '深交所中小板'},
        {'code': '300059', 'name': '东方财富', 'market': '深交所创业板'},
        {'code': '600036', 'name': '招商银行', 'market': '上交所主板'},
        {'code': '600519', 'name': '贵州茅台', 'market': '上交所主板'},
        {'code': '600887', 'name': '伊利股份', 'market': '上交所主板'},
        {'code': '688599', 'name': '天合光能', 'market': '上交所科创板'},
        {'code': '300750', 'name': '宁德时代', 'market': '深交所创业板'}
    ]
    
    return stock_codes

def load_data_files():
    """Scan data directory and return available data files"""
    # 修改为返回股票代码列表而非文件列表
    stock_codes = get_stock_codes()
    return stock_codes

def load_data_file(file_path):
    """Load data file"""
    try:
        if file_path.endswith('.csv'):
            df = pd.read_csv(file_path)
        elif file_path.endswith('.feather'):
            df = pd.read_feather(file_path)
        else:
            return None, "Unsupported file format"
        
        # Check required columns (case-insensitive)
        required_cols = ['open', 'high', 'low', 'close']
        df_columns_lower = [col.lower() for col in df.columns]
        missing_cols = [col for col in required_cols if col not in df_columns_lower]
        if missing_cols:
            return None, f"Missing required columns: {missing_cols}"
        
        # Create a mapping from lowercase column names to actual column names
        col_mapping = {col.lower(): col for col in df.columns}
        
        # Process timestamp column
        if 'timestamps' in df.columns:
            df['timestamps'] = pd.to_datetime(df['timestamps'])
        elif 'timestamp' in df.columns:
            df['timestamps'] = pd.to_datetime(df['timestamp'])
        elif 'date' in df.columns:
            # If column name is 'date', rename it to 'timestamps'
            df['timestamps'] = pd.to_datetime(df['date'])
        else:
            # If no timestamp column exists, create one
            df['timestamps'] = pd.date_range(start='2024-01-01', periods=len(df), freq='1H')
        
        # Ensure numeric columns are numeric type (case-insensitive)
        for col in ['open', 'high', 'low', 'close']:
            actual_col = col_mapping.get(col)
            if actual_col:
                df[col] = pd.to_numeric(df[actual_col], errors='coerce')
        
        # Process volume column (optional, case-insensitive)
        if 'volume' in col_mapping:
            df['volume'] = pd.to_numeric(df[col_mapping['volume']], errors='coerce')
        
        # Process amount column (optional, but not used for prediction, case-insensitive)
        if 'amount' in col_mapping:
            df['amount'] = pd.to_numeric(df[col_mapping['amount']], errors='coerce')
        
        # Remove rows containing NaN values
        df = df.dropna()
        
        # Create a new dataframe with standardized lowercase column names
        # Keep only the columns we need, with standardized names
        standardized_df = pd.DataFrame()
        standardized_df['timestamps'] = df['timestamps']
        
        for col in ['open', 'high', 'low', 'close']:
            if col in df.columns:
                standardized_df[col] = df[col]
        
        if 'volume' in df.columns:
            standardized_df['volume'] = df['volume']
            
        if 'amount' in df.columns:
            standardized_df['amount'] = df['amount']
        
        return standardized_df, None
        
    except Exception as e:
        return None, f"Failed to load file: {str(e)}"

def save_prediction_results(stock_code, prediction_type, prediction_results, actual_data, input_data, prediction_params):
    """Save prediction results to file"""
    try:
        # Create prediction results directory
        results_dir = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'prediction_results')
        os.makedirs(results_dir, exist_ok=True)
        
        # Generate filename
        timestamp = datetime.datetime.now().strftime('%Y%m%d_%H%M%S')
        filename = f'prediction_{stock_code}_{timestamp}.json'
        filepath = os.path.join(results_dir, filename)
        
        # Prepare data for saving
        save_data = {
            'timestamp': datetime.datetime.now().isoformat(),
            'stock_code': stock_code,
            'prediction_type': prediction_type,
            'prediction_params': prediction_params,
            'input_data_summary': {
                'rows': len(input_data),
                'columns': list(input_data.columns),
                'price_range': {
                    'open': {'min': float(input_data['open'].min()), 'max': float(input_data['open'].max())},
                    'high': {'min': float(input_data['high'].min()), 'max': float(input_data['high'].max())},
                    'low': {'min': float(input_data['low'].min()), 'max': float(input_data['low'].max())},
                    'close': {'min': float(input_data['close'].min()), 'max': float(input_data['close'].max())}
                },
                'last_values': {
                    'open': float(input_data['open'].iloc[-1]),
                    'high': float(input_data['high'].iloc[-1]),
                    'low': float(input_data['low'].iloc[-1]),
                    'close': float(input_data['close'].iloc[-1])
                }
            },
            'prediction_results': prediction_results,
            'actual_data': actual_data,
            'analysis': {}
        }
        
        # If actual data exists, perform comparison analysis
        if actual_data and len(actual_data) > 0:
            # Calculate continuity analysis
            if len(prediction_results) > 0 and len(actual_data) > 0:
                last_pred = prediction_results[0]  # First prediction point
            first_actual = actual_data[0]      # First actual point
                
            save_data['analysis']['continuity'] = {
                    'last_prediction': {
                        'open': last_pred['open'],
                        'high': last_pred['high'],
                        'low': last_pred['low'],
                        'close': last_pred['close']
                    },
                    'first_actual': {
                        'open': first_actual['open'],
                        'high': first_actual['high'],
                        'low': first_actual['low'],
                        'close': first_actual['close']
                    },
                    'gaps': {
                        'open_gap': abs(last_pred['open'] - first_actual['open']),
                        'high_gap': abs(last_pred['high'] - first_actual['high']),
                        'low_gap': abs(last_pred['low'] - first_actual['low']),
                        'close_gap': abs(last_pred['close'] - first_actual['close'])
                    },
                    'gap_percentages': {
                        'open_gap_pct': (abs(last_pred['open'] - first_actual['open']) / first_actual['open']) * 100,
                        'high_gap_pct': (abs(last_pred['high'] - first_actual['high']) / first_actual['high']) * 100,
                        'low_gap_pct': (abs(last_pred['low'] - first_actual['low']) / first_actual['low']) * 100,
                        'close_gap_pct': (abs(last_pred['close'] - first_actual['close']) / first_actual['close']) * 100
                    }
                }
        
        # Save to file
        with open(filepath, 'w', encoding='utf-8') as f:
            json.dump(save_data, f, indent=2, ensure_ascii=False)
        
        print(f"Prediction results saved to: {filepath}")
        return filepath
        
    except Exception as e:
        print(f"Failed to save prediction results: {e}")
        return None

def create_prediction_chart(df, pred_df, lookback, pred_len, actual_df=None, historical_start_idx=0):
    """Create prediction chart"""
    # Use specified historical data start position, not always from the beginning of df
    if historical_start_idx + lookback + pred_len <= len(df):
        # Display lookback historical points + pred_len prediction points starting from specified position
        historical_df = df.iloc[historical_start_idx:historical_start_idx+lookback]
        prediction_range = range(historical_start_idx+lookback, historical_start_idx+lookback+pred_len)
    else:
        # If data is insufficient, adjust to maximum available range
        available_lookback = min(lookback, len(df) - historical_start_idx)
        available_pred_len = min(pred_len, max(0, len(df) - historical_start_idx - available_lookback))
        historical_df = df.iloc[historical_start_idx:historical_start_idx+available_lookback]
        prediction_range = range(historical_start_idx+available_lookback, historical_start_idx+available_lookback+available_pred_len)
    
    # Create chart
    fig = go.Figure()
    
    # Add historical data (candlestick chart)
    fig.add_trace(go.Candlestick(
        x=historical_df['timestamps'] if 'timestamps' in historical_df.columns else historical_df.index,
        open=historical_df['open'],
        high=historical_df['high'],
        low=historical_df['low'],
        close=historical_df['close'],
        name='Historical Data (400 data points)',
        increasing_line_color='#26A69A',
        decreasing_line_color='#EF5350'
    ))
    
    # Add prediction data (candlestick chart)
    if pred_df is not None and len(pred_df) > 0:
        # Calculate prediction data timestamps - ensure continuity with historical data
        if 'timestamps' in df.columns and len(historical_df) > 0:
            # Start from the last timestamp of historical data, create prediction timestamps with the same time interval
            last_timestamp = historical_df['timestamps'].iloc[-1]
            time_diff = df['timestamps'].iloc[1] - df['timestamps'].iloc[0] if len(df) > 1 else pd.Timedelta(hours=1)
            
            pred_timestamps = pd.date_range(
                start=last_timestamp + time_diff,
                periods=len(pred_df),
                freq=time_diff
            )
        else:
            # If no timestamps, use index
            pred_timestamps = range(len(historical_df), len(historical_df) + len(pred_df))
        
        fig.add_trace(go.Candlestick(
            x=pred_timestamps,
            open=pred_df['open'],
            high=pred_df['high'],
            low=pred_df['low'],
            close=pred_df['close'],
            name='Prediction Data (120 data points)',
            increasing_line_color='#66BB6A',
            decreasing_line_color='#FF7043'
        ))
    
    # Add actual data for comparison (if exists)
    if actual_df is not None and len(actual_df) > 0:
        # Actual data should be in the same time period as prediction data
        if 'timestamps' in df.columns:
            # Actual data should use the same timestamps as prediction data to ensure time alignment
            if 'pred_timestamps' in locals():
                actual_timestamps = pred_timestamps
            else:
                # If no prediction timestamps, calculate from the last timestamp of historical data
                if len(historical_df) > 0:
                    last_timestamp = historical_df['timestamps'].iloc[-1]
                    time_diff = df['timestamps'].iloc[1] - df['timestamps'].iloc[0] if len(df) > 1 else pd.Timedelta(hours=1)
                    actual_timestamps = pd.date_range(
                        start=last_timestamp + time_diff,
                        periods=len(actual_df),
                        freq=time_diff
                    )
                else:
                    actual_timestamps = range(len(historical_df), len(historical_df) + len(actual_df))
        else:
            actual_timestamps = range(len(historical_df), len(historical_df) + len(actual_df))
        
        fig.add_trace(go.Candlestick(
            x=actual_timestamps,
            open=actual_df['open'],
            high=actual_df['high'],
            low=actual_df['low'],
            close=actual_df['close'],
            name='Actual Data (120 data points)',
            increasing_line_color='#FF9800',
            decreasing_line_color='#F44336'
        ))
    
    # Update layout
    fig.update_layout(
        title='Kronos Financial Prediction Results - 400 Historical Points + 120 Prediction Points vs 120 Actual Points',
        xaxis_title='Time',
        yaxis_title='Price',
        template='plotly_white',
        height=600,
        showlegend=True
    )
    
    # Ensure x-axis time continuity
    if 'timestamps' in historical_df.columns:
        # Get all timestamps and sort them
        all_timestamps = []
        if len(historical_df) > 0:
            all_timestamps.extend(historical_df['timestamps'])
        if 'pred_timestamps' in locals():
            all_timestamps.extend(pred_timestamps)
        if 'actual_timestamps' in locals():
            all_timestamps.extend(actual_timestamps)
        
        if all_timestamps:
            all_timestamps = sorted(all_timestamps)
            fig.update_xaxes(
                range=[all_timestamps[0], all_timestamps[-1]],
                rangeslider_visible=False,
                type='date'
            )
    
    return json.dumps(fig, cls=plotly.utils.PlotlyJSONEncoder)

if __name__ == '__main__':
    print("Starting Kronos Web UI...")
    print(f"Model availability: {MODEL_AVAILABLE}")
    if MODEL_AVAILABLE:
        print("Tip: You can load Kronos model through /api/load-model endpoint")
    else:
        print("Tip: Will use simulated data for demonstration")
    
    app = create_app()
    app.run(debug=True, host='0.0.0.0', port=7070)
