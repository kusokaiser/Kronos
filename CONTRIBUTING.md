# 贡献指南

感谢您对Kronos股票预测系统的关注！我们欢迎各种形式的贡献。

## 如何贡献

### 1. Fork 项目

1. 点击项目页面右上角的 "Fork" 按钮
2. 将您的fork克隆到本地：
```bash
git clone https://github.com/yourusername/kronos-stock-prediction.git
cd kronos-stock-prediction
```

### 2. 创建分支

```bash
git checkout -b feature/your-feature-name
```

### 3. 进行更改

- 修改代码
- 添加测试
- 更新文档
- 确保代码符合项目规范

### 4. 提交更改

```bash
git add .
git commit -m "Add: 描述您的更改"
```

### 5. 推送并创建Pull Request

```bash
git push origin feature/your-feature-name
```

然后在GitHub上创建Pull Request。

## 开发环境设置

### 1. 安装依赖

```bash
pip install -r requirements.txt
pip install -e .  # 开发模式安装
```

### 2. 安装开发依赖

```bash
pip install -r requirements.txt[dev]
```

### 3. 运行测试

```bash
pytest tests/ -v
```

### 4. 代码格式化

```bash
black examples/ tests/
flake8 examples/ tests/
```

## 代码规范

### Python代码规范

- 使用Black进行代码格式化
- 使用flake8进行代码检查
- 遵循PEP 8规范
- 添加适当的类型注解

### 提交信息规范

- 使用中文描述
- 格式：`类型: 简短描述`
- 类型包括：Add, Fix, Update, Remove, Refactor, Docs, Test

示例：
```
Add: 添加节假日处理功能
Fix: 修复绘图中的空白问题
Update: 更新README文档
```

## 报告问题

### Bug报告

请使用GitHub Issues报告bug，包含以下信息：

1. 问题描述
2. 复现步骤
3. 预期行为
4. 实际行为
5. 环境信息（Python版本、操作系统等）
6. 错误日志

### 功能请求

请使用GitHub Issues提出功能请求，包含：

1. 功能描述
2. 使用场景
3. 预期效果
4. 可能的实现方案

## 开发指南

### 项目结构

```
kronos-stock-prediction/
├── examples/                    # 示例和工具
├── model/                      # Kronos模型
├── finetune/                   # 模型微调
├── kronos_stock_prediction/    # 主包
├── tests/                      # 测试
├── scripts/                    # 脚本
└── docs/                       # 文档
```

### 添加新功能

1. 在相应模块中添加代码
2. 添加单元测试
3. 更新文档
4. 确保向后兼容性

### 修改现有功能

1. 确保不破坏现有功能
2. 更新相关测试
3. 更新文档
4. 考虑向后兼容性

## 发布流程

### 版本号规范

使用语义化版本号：`主版本.次版本.修订版本`

- 主版本：不兼容的API修改
- 次版本：向下兼容的功能性新增
- 修订版本：向下兼容的问题修正

### 发布步骤

1. 更新版本号
2. 更新CHANGELOG.md
3. 运行测试
4. 构建包
5. 创建Git标签
6. 发布到PyPI

## 许可证

本项目使用MIT许可证。贡献的代码将使用相同的许可证。

## 联系方式

- GitHub Issues: [项目Issues页面]
- Email: [your-email@example.com]

感谢您的贡献！
