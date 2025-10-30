# API修复文档

## 问题描述

在调用`/api/predict`接口时，出现以下错误：
```
"error": "Prediction failed: KronosPredictor.predict() got an unexpected keyword argument 'temperature'"
```

## 问题原因

1. **参数名称不匹配**：KronosPredictor类的predict方法使用参数名`T`而不是`temperature`来表示采样温度。
2. **缺少必需参数**：KronosPredictor.predict()方法需要`x_timestamp`和`y_timestamp`参数，但在调用时未提供。
3. **时间戳类型问题**：KronosPredictor的calc_time_stamps函数期望接收pandas Series类型的时间戳，而不是DatetimeIndex。

## 解决方案

### 1. 修改参数名称

将`temperature`参数改为`T`：

```python
# 修改前
pred_df = predictor.predict(
    df=x_df,
    pred_len=pred_len,
    temperature=temperature,
    top_p=top_p,
    sample_count=sample_count
)

# 修改后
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
```

### 2. 添加时间戳参数

添加了`x_timestamp`和`y_timestamp`参数：

```python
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
```

### 3. 修复时间戳类型问题

确保传递给predict方法的时间戳是pandas Series类型而不是DatetimeIndex：

```python
# 确保时间戳是Series类型而不是DatetimeIndex
if isinstance(historical_timestamps, pd.DatetimeIndex):
    historical_timestamps = pd.Series(historical_timestamps)

# 确保预测时间戳是Series类型而不是DatetimeIndex
if isinstance(future_timestamps, pd.DatetimeIndex):
    future_timestamps = pd.Series(future_timestamps)
```

## 测试结果

修复后，API可以正常工作，以下是一些测试用例：

1. **使用默认参数预测**：
```bash
curl -X POST http://localhost:7070/api/predict \
  -H "Content-Type: application/json" \
  -d '{"stock_code":"601012","lookback":100,"pred_len":30,"start_date":"2025-06-19T08:48","temperature":1,"top_p":0.9,"sample_count":3}'
```

2. **使用自定义时间范围预测**：
```bash
curl -X POST http://localhost:7070/api/predict \
  -H "Content-Type: application/json" \
  -d '{"stock_code":"601012","lookback":50,"pred_len":20,"start_date":"2023-01-01T00:00","temperature":0.8,"top_p":0.95,"sample_count":5}'
```

## 总结

通过修改参数名称、添加必需的时间戳参数以及修复时间戳类型问题，成功解决了`/api/predict`接口的错误。现在API可以正常处理预测请求，并返回预期的结果。