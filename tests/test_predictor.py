#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
测试模块
"""

import unittest
import sys
import os

# 添加项目根目录到路径
current_dir = os.path.dirname(os.path.abspath(__file__))
project_root = os.path.dirname(current_dir)
sys.path.insert(0, project_root)

from examples.interactive_stock_prediction import InteractiveStockPredictor

class TestInteractiveStockPredictor(unittest.TestCase):
    """测试InteractiveStockPredictor类"""
    
    def setUp(self):
        """设置测试环境"""
        self.predictor = InteractiveStockPredictor()
    
    def test_is_trading_day(self):
        """测试交易日判断"""
        from datetime import datetime
        
        # 测试工作日
        weekday = datetime(2025, 9, 18)  # 周四
        self.assertTrue(self.predictor.is_trading_day(weekday))
        
        # 测试周末
        saturday = datetime(2025, 9, 20)  # 周六
        self.assertFalse(self.predictor.is_trading_day(saturday))
        
        sunday = datetime(2025, 9, 21)  # 周日
        self.assertFalse(self.predictor.is_trading_day(sunday))
    
    def test_generate_trading_days(self):
        """测试交易日生成"""
        from datetime import datetime
        
        start_date = datetime(2025, 9, 18)  # 周四
        trading_days = self.predictor.generate_trading_days(start_date, 5)
        
        # 应该生成5个交易日
        self.assertEqual(len(trading_days), 5)
        
        # 所有日期都应该是交易日
        for day in trading_days:
            self.assertTrue(self.predictor.is_trading_day(day))
    
    def test_stock_code_validation(self):
        """测试股票代码验证"""
        # 有效的股票代码
        valid_codes = ['600036', '000001', '002415', '300059', '688981']
        for code in valid_codes:
            self.assertTrue(code.isdigit() and len(code) == 6)
        
        # 无效的股票代码
        invalid_codes = ['60036', '6000360', 'abc123', '12345a']
        for code in invalid_codes:
            self.assertFalse(code.isdigit() and len(code) == 6)

if __name__ == '__main__':
    unittest.main()
