# GitHub发布指南

## 准备工作

### 1. 创建GitHub仓库

1. 登录GitHub
2. 点击右上角的 "+" 按钮，选择 "New repository"
3. 填写仓库信息：
   - Repository name: `kronos-stock-prediction`
   - Description: `基于Kronos模型的智能股票预测系统`
   - 选择 Public
   - 不要初始化README（我们已经有了）

### 2. 本地Git设置

```bash
# 进入项目目录
cd /Users/yongtaoliu/Downloads/Kronos-master

# 初始化Git仓库
git init

# 添加远程仓库
git remote add origin https://github.com/yourusername/kronos-stock-prediction.git

# 添加所有文件
git add .

# 提交
git commit -m "Initial commit: Kronos股票预测系统"

# 推送到GitHub
git push -u origin main
```

## 发布步骤

### 1. 创建发布版本

```bash
# 创建并切换到发布分支
git checkout -b release/v1.0.0

# 更新版本号（如果需要）
# 编辑 setup.py 中的 version

# 提交更改
git add .
git commit -m "Release: v1.0.0"

# 推送到GitHub
git push origin release/v1.0.0
```

### 2. 创建GitHub Release

1. 访问GitHub仓库页面
2. 点击 "Releases" 标签
3. 点击 "Create a new release"
4. 填写发布信息：
   - Tag version: `v1.0.0`
   - Release title: `Kronos股票预测系统 v1.0.0`
   - Description: 复制以下内容

### 3. 发布说明模板

```markdown
# Kronos股票预测系统 v1.0.0

## 🎉 首次发布

基于Kronos深度学习模型的智能股票预测系统正式发布！

## ✨ 主要特性

- **实时数据获取**：使用Akshare获取最新A股数据
- **智能预测**：基于Kronos深度学习模型进行股票价格和成交量预测
- **节假日处理**：自动排除周末和节假日，生成准确的交易日预测
- **交互式界面**：支持命令行和交互式两种使用方式
- **可视化展示**：生成详细的预测图表和统计报告
- **批量处理**：支持多只股票同时预测

## 🚀 快速开始

```bash
# 克隆仓库
git clone https://github.com/yourusername/kronos-stock-prediction.git
cd kronos-stock-prediction

# 安装依赖
pip install -r requirements.txt

# 运行示例
python examples/interactive_stock_prediction.py 600036
```

## 📦 安装

```bash
pip install kronos-stock-prediction
```

## 📖 文档

- [使用说明](USAGE.md)
- [贡献指南](CONTRIBUTING.md)
- [API文档](docs/api.md)

## 🔧 系统要求

- Python 3.8+
- CUDA 11.0+ (可选，用于GPU加速)

## 📝 更新日志

### v1.0.0 (2025-09-18)

- 首次发布
- 支持A股市场预测
- 交互式命令行界面
- 自动节假日处理
- 可视化预测结果

## 🤝 贡献

欢迎提交Issue和Pull Request！

## 📄 许可证

MIT License

## 🙏 致谢

- [Kronos](https://github.com/shiyu-coder/Kronos) - 基础模型
- [Akshare](https://github.com/akfamily/akshare) - 股票数据源
- [Hugging Face](https://huggingface.co/) - 模型托管
```

### 4. 发布到PyPI（可选）

```bash
# 安装构建工具
pip install build twine

# 构建包
python -m build

# 检查包
twine check dist/*

# 上传到PyPI
twine upload dist/*
```

## 后续维护

### 1. 定期更新

- 监控依赖更新
- 修复bug
- 添加新功能
- 更新文档

### 2. 社区管理

- 回复Issues
- 审查Pull Requests
- 维护文档
- 发布新版本

### 3. 推广

- 在相关社区分享
- 写技术博客
- 参加开源活动
- 收集用户反馈

## 注意事项

1. **版本号**：遵循语义化版本规范
2. **文档**：保持文档与代码同步
3. **测试**：确保所有测试通过
4. **兼容性**：考虑向后兼容性
5. **安全**：定期检查安全漏洞

## 联系信息

- GitHub: [yourusername](https://github.com/yourusername)
- Email: your.email@example.com
- 项目地址: https://github.com/yourusername/kronos-stock-prediction
