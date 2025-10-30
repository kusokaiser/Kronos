# Python 3.12 兼容性说明

## 问题描述

在Python 3.12.0环境下安装原始的requirements.txt时，会遇到以下错误：
```
AttributeError: module 'pkgutil' has no attribute 'ImpImporter'. Did you mean: 'zipimporter'?
```

## 解决方案

1. 更新pip到最新版本：
   ```bash
   pip install --upgrade pip
   ```

2. 修改numpy版本要求，将`numpy==1.24.3`改为`numpy>=1.26.0`，因为numpy 1.24.3与Python 3.12不兼容。

3. 逐个安装依赖包，确保每个包都能正确安装。

## 修改后的requirements.txt

```
flask==2.3.3
flask-cors==4.0.0
pandas==2.2.2
numpy>=1.26.0
plotly==5.17.0
torch>=2.1.0
huggingface_hub==0.33.1
```

## 安装步骤

1. 确保使用Python 3.12.0
2. 激活虚拟环境
3. 更新pip：`pip install --upgrade pip`
4. 安装依赖：`pip install -r requirements.txt`

## 注意事项

- numpy 1.24.3及更早版本与Python 3.12不兼容，必须使用1.26.0或更高版本
- 其他包版本保持不变，与Python 3.12兼容