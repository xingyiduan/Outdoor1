#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
调试前端数据状态和ID匹配问题
"""

import requests
import json

def debug_frontend_data():
    """调试前端数据状态"""
    base_url = "http://116.62.32.193:8080"
    
    print("🔍 调试前端数据状态...")
    
    # 1. 检查路线数据
    print("\n1️⃣ 检查路线数据...")
    nearby_url = f"{base_url}/api/trails/nearby"
    nearby_params = {
        "latitude": 31.2397,
        "longitude": 121.4998,
        "radius": 50,
        "limit": 5
    }
    
    try:
        nearby_response = requests.get(nearby_url, params=nearby_params, timeout=10)
        if nearby_response.status_code == 200:
            nearby_data = nearby_response.json()
            if nearby_data.get("success") and "data" in nearby_data and "trails" in nearby_data["data"]:
                trails = nearby_data["data"]["trails"]
                print(f"✅ 找到 {len(trails)} 条路线")
                
                # 查找中山公园路线
                zhongshan_trail = None
                for trail in trails:
                    if "中山公园" in trail.get("name", ""):
                        zhongshan_trail = trail
                        break
                
                if zhongshan_trail:
                    print(f"🎯 中山公园路线详情:")
                    print(f"  ID: {zhongshan_trail.get('id')} (类型: {type(zhongshan_trail.get('id')).__name__})")
                    print(f"  名称: {zhongshan_trail.get('name')}")
                    print(f"  评价数量: {zhongshan_trail.get('ratingCount')}")
                    
                    # 2. 检查评价数据
                    print(f"\n2️⃣ 检查评价数据...")
                    trail_id = zhongshan_trail.get("id")
                    reviews_url = f"{base_url}/api/trails/{trail_id}/reviews"
                    
                    reviews_response = requests.get(reviews_url, timeout=10)
                    if reviews_response.status_code == 200:
                        reviews_data = reviews_response.json()
                        if reviews_data.get("success"):
                            if "data" in reviews_data and "data" in reviews_data["data"]:
                                reviews = reviews_data["data"]["data"]
                                print(f"✅ 找到 {len(reviews)} 条评价")
                                
                                if reviews:
                                    first_review = reviews[0]
                                    print(f"  第一条评价详情:")
                                    print(f"    ID: {first_review.get('id')} (类型: {type(first_review.get('id')).__name__})")
                                    print(f"    trailId: {first_review.get('trailId')} (类型: {type(first_review.get('trailId')).__name__})")
                                    print(f"    userId: {first_review.get('userId')} (类型: {type(first_review.get('userId')).__name__})")
                                    print(f"    评分: {first_review.get('rating')}")
                                    print(f"    内容: {first_review.get('comment', 'N/A')[:100]}...")
                                    
                                    # 3. 分析ID匹配问题
                                    print(f"\n3️⃣ 分析ID匹配问题...")
                                    print(f"  路线ID: {trail_id} (类型: {type(trail_id).__name__})")
                                    print(f"  评价trailId: {first_review.get('trailId')} (类型: {type(first_review.get('trailId')).__name__})")
                                    print(f"  是否匹配: {trail_id == first_review.get('trailId')}")
                                    
                                    # 4. 模拟前端ID匹配逻辑
                                    print(f"\n4️⃣ 模拟前端ID匹配逻辑...")
                                    trail_id_str = str(trail_id)
                                    review_trail_id_str = str(first_review.get('trailId'))
                                    
                                    print(f"  路线ID字符串: '{trail_id_str}'")
                                    print(f"  评价trailId字符串: '{review_trail_id_str}'")
                                    print(f"  字符串匹配: {trail_id_str == review_trail_id_str}")
                                    
                                    # 检查UUID转换
                                    try:
                                        import uuid
                                        trail_uuid = uuid.uuid4()  # 模拟UUID
                                        trail_uuid_str = str(trail_uuid)
                                        print(f"  模拟UUID: {trail_uuid}")
                                        print(f"  UUID字符串: '{trail_uuid_str}'")
                                        print(f"  与路线ID字符串匹配: {trail_uuid_str == trail_id_str}")
                                    except ImportError:
                                        print("  无法导入uuid模块")
                                    
                else:
                    print("❌ 未找到中山公园路线")
            else:
                print("❌ 路线API响应结构不符合预期")
        else:
            print(f"❌ 路线API调用失败: {nearby_response.status_code}")
            
    except Exception as e:
        print(f"❌ 调试过程中出错: {e}")

def test_id_matching():
    """测试ID匹配逻辑"""
    print("\n" + "="*50)
    print("🧪 测试ID匹配逻辑...")
    
    # 模拟前端的数据匹配逻辑
    trail_id_api = 26  # API返回的路线ID
    trail_id_str = "26"  # 前端可能使用的字符串ID
    review_trail_id = 26  # API返回的评价trailId
    
    print(f"API路线ID: {trail_id_api} (类型: {type(trail_id_api).__name__})")
    print(f"前端路线ID字符串: '{trail_id_str}' (类型: {type(trail_id_str).__name__})")
    print(f"评价trailId: {review_trail_id} (类型: {type(review_trail_id).__name__})")
    
    # 测试各种匹配方式
    print(f"\n匹配测试:")
    print(f"  直接比较: {trail_id_api == review_trail_id}")
    print(f"  字符串比较: {str(trail_id_api) == str(review_trail_id)}")
    print(f"  前端ID与评价ID比较: {trail_id_str == str(review_trail_id)}")
    
    # 模拟UUID情况
    try:
        import uuid
        mock_uuid = uuid.uuid4()
        mock_uuid_str = str(mock_uuid)
        print(f"\nUUID模拟:")
        print(f"  模拟UUID: {mock_uuid}")
        print(f"  UUID字符串: '{mock_uuid_str}'")
        print(f"  UUID与路线ID匹配: {mock_uuid_str == str(trail_id_api)}")
    except ImportError:
        print("无法导入uuid模块")

if __name__ == "__main__":
    debug_frontend_data()
    test_id_matching()
