// 多语言支持
const languages = {
    'en': {
        // 页面标题
        'page_title': 'Kronos Financial Prediction Web UI',
        'page_subtitle': 'AI-based financial K-line data prediction analysis platform',

        // 控制面板
        'control_panel': 'Control Panel',
        'select_model': 'Select Model:',
        'select_device': 'Select Device:',
        'model_select_placeholder': 'Please load available models first',
        'device_select_placeholder': 'Please select model',
        'model_select_hint': 'Select the Kronos model to use',
        'device_select_hint': 'Select the device to run the model on',
        'load_model': 'Load Model',
        'load_data': 'Load Data',
        'data_file_select': 'Select Data File:',
        'data_file_placeholder': 'Please load data file list first',
        'data_file_hint': 'Select K-line data file from data directory',

        // 数据信息
        'data_info_title': 'Data Information',
        'data_rows': 'Rows:',
        'data_cols': 'Columns:',
        'data_time_range': 'Time Range:',
        'data_price_range': 'Price Range:',
        'data_timeframe': 'Time Frequency:',
        'data_prediction_cols': 'Prediction Columns:',

        // 时间窗口
        'time_window_title': 'Time Window Selection',
        'time_window_info': 'Drag slider to select time window position for 520 data points, green area represents fixed 400+120 data point range',
        'window_start': 'Start: --',
        'window_end': 'End: --',
        'window_size': 'Window Size: 400+120=520 data points',

        // 预测参数
        'prediction_params_title': 'Prediction Parameters',
        'lookback_size': 'Lookback Window Size:',
        'lookback_hint': 'Fixed at 400 data points',
        'pred_len': 'Prediction Length:',
        'pred_len_hint': 'Fixed at 120 data points',
        'temperature': 'Prediction Temperature (T):',
        'temperature_hint': 'Controls prediction randomness, higher values make predictions more diverse, lower values make predictions more conservative',
        'top_p': 'Nucleus Sampling Parameter (top_p):',
        'top_p_hint': 'Controls prediction diversity, higher values consider broader probability distributions',
        'sample_count': 'Sample Count:',
        'sample_count_hint': 'Generate multiple prediction samples to improve quality (recommended 1-3)',
        'start_prediction': 'Start Prediction',

        // 图表
        'chart_title': 'Prediction Results Chart',

        // 比较分析
        'comparison_title': 'Prediction vs Actual Data Comparison',
        'comparison_info': 'Comparison Information',
        'prediction_type': 'Prediction Type:',
        'comparison_data': 'Comparison Data:',
        'detailed_comparison': 'Detailed Comparison Data',
        'mean_absolute_error': 'Mean Absolute Error',
        'root_mean_square_error': 'Root Mean Square Error',
        'mean_absolute_percentage_error': 'Mean Absolute Percentage Error',
        'actual': 'Actual',
        'predicted': 'Predicted',
        'time': 'Time',
        'open': 'Open',
        'high': 'High',
        'low': 'Low',
        'close': 'Close',

        // 状态消息
        'loading': 'Processing, please wait...',
        'model_loaded': 'Model loaded successfully',
        'data_loaded': 'Data loaded successfully',
        'prediction_completed': 'Prediction completed successfully',
        'model_loading_failed': 'Model loading failed',
        'data_loading_failed': 'Data loading failed',
        'prediction_failed': 'Prediction failed',
        'insufficient_data': 'Insufficient data',
        'model_not_loaded': 'Please load model first',
        'data_not_loaded': 'Please load data file first',
        'model_not_available': 'Kronos model library not available, will use simulated prediction',
        'failed_to_load_available_models': 'Failed to load available models',
        'failed_to_load_data_file_list': 'Failed to load data file list',
        'select_model_first': 'Please select a model to load',
        'select_data_file_first': 'Please select a data file to load',
        'time_window_not_initialized': 'Time window slider not initialized',

        // 语言切换
        'language_switch': 'Language / 语言',
        'english': 'English',
        'chinese': '中文'
    },
    'zh': {
        // 页面标题
        'page_title': 'Kronos金融预测Web界面',
        'page_subtitle': '基于AI的金融K线数据预测分析平台',

        // 控制面板
        'control_panel': '控制面板',
        'select_model': '选择模型:',
        'select_device': '选择设备:',
        'model_select_placeholder': '请先加载可用模型',
        'device_select_placeholder': '请选择模型',
        'model_select_hint': '选择要使用的Kronos模型',
        'device_select_hint': '选择运行模型的设备',
        'load_model': '加载模型',
        'load_data': '加载数据',
        'data_file_select': '选择数据文件:',
        'data_file_placeholder': '请先加载数据文件列表',
        'data_file_hint': '从数据目录中选择K线数据文件',

        // 数据信息
        'data_info_title': '数据信息',
        'data_rows': '行数:',
        'data_cols': '列数:',
        'data_time_range': '时间范围:',
        'data_price_range': '价格范围:',
        'data_timeframe': '时间频率:',
        'data_prediction_cols': '预测列:',

        // 时间窗口
        'time_window_title': '时间窗口选择',
        'time_window_info': '拖拽滑块选择520个数据点的时间窗口位置，绿色区域表示固定的400+120数据点范围',
        'window_start': '开始: --',
        'window_end': '结束: --',
        'window_size': '窗口大小: 400+120=520个数据点',

        // 预测参数
        'prediction_params_title': '预测参数',
        'lookback_size': '回顾窗口大小:',
        'lookback_hint': '固定为400个数据点',
        'pred_len': '预测长度:',
        'pred_len_hint': '固定为120个数据点',
        'temperature': '预测温度(T):',
        'temperature_hint': '控制预测随机性，较高值使预测更多样化，较低值使预测更保守',
        'top_p': '核采样参数(top_p):',
        'top_p_hint': '控制预测多样性，较高值考虑更广泛的概率分布',
        'sample_count': '采样数量:',
        'sample_count_hint': '生成多个预测样本以提高质量（推荐1-3个）',
        'start_prediction': '开始预测',

        // 图表
        'chart_title': '预测结果图表',

        // 比较分析
        'comparison_title': '预测与实际数据对比',
        'comparison_info': '对比信息',
        'prediction_type': '预测类型:',
        'comparison_data': '对比数据:',
        'detailed_comparison': '详细对比数据',
        'mean_absolute_error': '平均绝对误差',
        'root_mean_square_error': '均方根误差',
        'mean_absolute_percentage_error': '平均绝对百分比误差',
        'actual': '实际',
        'predicted': '预测',
        'time': '时间',
        'open': '开盘',
        'high': '最高',
        'low': '最低',
        'close': '收盘',

        // 状态消息
        'loading': '正在处理，请稍候...',
        'model_loaded': '模型加载成功',
        'data_loaded': '数据加载成功',
        'prediction_completed': '预测完成',
        'model_loading_failed': '模型加载失败',
        'data_loading_failed': '数据加载失败',
        'prediction_failed': '预测失败',
        'insufficient_data': '数据不足',
        'model_not_loaded': '请先加载模型',
        'data_not_loaded': '请先加载数据文件',
        'model_not_available': 'Kronos模型库不可用，将使用模拟预测',
        'failed_to_load_available_models': '加载可用模型失败',
        'failed_to_load_data_file_list': '加载数据文件列表失败',
        'select_model_first': '请先选择要加载的模型',
        'select_data_file_first': '请先选择要加载的数据文件',
        'time_window_not_initialized': '时间窗口滑块未初始化',

        // 语言切换
        'language_switch': 'Language / 语言',
        'english': 'English',
        'chinese': '中文'
    }
};

// 当前语言
let currentLanguage = 'zh'; // 默认中文

// 获取当前语言的文本
function getText(key) {
    return languages[currentLanguage][key] || key;
}

// 设置语言
function setLanguage(lang) {
    if (languages[lang]) {
        currentLanguage = lang;
        updatePageText();
        localStorage.setItem('language', lang);
    }
}

// 更新页面文本
function updatePageText() {
    // 更新页面标题
    document.title = getText('page_title');

    // 更新主要标题
    const mainTitle = document.querySelector('h1');
    if (mainTitle) mainTitle.textContent = getText('page_title');

    const subtitle = document.querySelector('.header p');
    if (subtitle) subtitle.textContent = getText('page_subtitle');

    // 更新控制面板
    const controlPanelTitle = document.querySelector('.control-panel h2');
    if (controlPanelTitle) controlPanelTitle.textContent = getText('control_panel');

    // 更新表单标签
    updateElementText('label[for="model-select"]', 'select_model');
    updateElementText('label[for="device-select"]', 'select_device');
    updateElementText('label[for="data-file-select"]', 'data_file_select');
    updateElementText('label[for="lookback"]', 'lookback_size');
    updateElementText('label[for="pred-len"]', 'pred_len');
    updateElementText('label[for="temperature"]', 'temperature');
    updateElementText('label[for="top-p"]', 'top_p');
    updateElementText('label[for="sample-count"]', 'sample_count');

    // 更新按钮文字
    updateElementText('#load-model-btn', 'load_model');
    updateElementText('#load-data-btn', 'load_data');
    updateElementText('#predict-btn', 'start_prediction');

    // 更新表单提示
    updateElementText('select[id="model-select"] + small', 'model_select_hint');
    updateElementText('select[id="device-select"] + small', 'device_select_hint');
    updateElementText('select[id="data-file-select"] + small', 'data_file_hint');
    updateElementText('input[id="lookback"] + small', 'lookback_hint');
    updateElementText('input[id="pred-len"] + small', 'pred_len_hint');
    updateElementText('input[id="temperature"] + input + small', 'temperature_hint');
    updateElementText('input[id="top-p"] + input + small', 'top_p_hint');
    updateElementText('input[id="sample-count"] + small', 'sample_count_hint');

    // 更新数据信息标题
    const dataInfoTitle = document.querySelector('#data-info h3');
    if (dataInfoTitle) dataInfoTitle.textContent = getText('data_info_title');

    // 更新数据信息标签
    updateElementText('label[for="data-rows"]', 'data_rows');
    updateElementText('label[for="data-cols"]', 'data_cols');
    updateElementText('label[for="data-time-range"]', 'data_time_range');
    updateElementText('label[for="data-price-range"]', 'data_price_range');
    updateElementText('label[for="data-timeframe"]', 'data_timeframe');
    updateElementText('label[for="data-prediction-cols"]', 'data_prediction_cols');

    // 更新时间窗口标题
    const timeWindowTitle = document.querySelector('.time-window-container h3');
    if (timeWindowTitle) timeWindowTitle.textContent = getText('time_window_title');

    // 更新时间窗口信息
    const timeWindowInfo = document.querySelector('.time-window-slider + small');
    if (timeWindowInfo) timeWindowInfo.textContent = getText('time_window_info');

    // 更新图表标题
    const chartTitle = document.querySelector('.chart-container h2');
    if (chartTitle) chartTitle.textContent = getText('chart_title');

    // 更新比较分析标题
    const comparisonTitle = document.querySelector('#comparison-section h3');
    if (comparisonTitle) comparisonTitle.textContent = getText('comparison_title');

    // 更新表格标题
    updateElementText('h4', 'detailed_comparison');

    // 更新错误统计标签
    const errorStats = document.querySelectorAll('.error-stat h4');
    errorStats.forEach(stat => {
        if (stat.textContent.includes('Mean Absolute Error')) {
            stat.textContent = getText('mean_absolute_error');
        } else if (stat.textContent.includes('Root Mean Square Error')) {
            stat.textContent = getText('root_mean_square_error');
        } else if (stat.textContent.includes('Mean Absolute Percentage Error')) {
            stat.textContent = getText('mean_absolute_percentage_error');
        }
    });

    // 更新表格头部
    const tableHeaders = document.querySelectorAll('.comparison-table th');
    tableHeaders.forEach(th => {
        const text = th.textContent.trim();
        if (text === 'Time') th.textContent = getText('time');
        else if (text === 'Actual Open') th.textContent = getText('actual') + ' ' + getText('open');
        else if (text === 'Predicted Open') th.textContent = getText('predicted') + ' ' + getText('open');
        else if (text === 'Actual High') th.textContent = getText('actual') + ' ' + getText('high');
        else if (text === 'Predicted High') th.textContent = getText('predicted') + ' ' + getText('high');
        else if (text === 'Actual Low') th.textContent = getText('actual') + ' ' + getText('low');
        else if (text === 'Predicted Low') th.textContent = getText('predicted') + ' ' + getText('low');
        else if (text === 'Actual Close') th.textContent = getText('actual') + ' ' + getText('close');
        else if (text === 'Predicted Close') th.textContent = getText('predicted') + ' ' + getText('close');
    });

    // 更新加载状态
    const loadingText = document.querySelector('#loading p');
    if (loadingText) loadingText.textContent = getText('loading');
}

// 辅助函数：更新元素文本
function updateElementText(selector, key) {
    const element = document.querySelector(selector);
    if (element) element.textContent = getText(key);
}

// 初始化语言设置
function initializeLanguage() {
    const savedLang = localStorage.getItem('language') || 'zh';
    setLanguage(savedLang);
}
