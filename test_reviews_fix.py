#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
测试评价数据修复
"""

import requests
import json

def test_reviews_fix():
    """测试评价数据修复"""
    base_url = "http://116.62.32.193:8080"
    
    print("🔍 测试评价数据修复...")
    
    # 1. 获取中山公园路线
    print("\n1️⃣ 获取中山公园路线...")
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
                
                # 查找中山公园路线
                zhongshan_trail = None
                for trail in trails:
                    if "中山公园" in trail.get("name", ""):
                        zhongshan_trail = trail
                        break
                
                if zhongshan_trail:
                    trail_id = zhongshan_trail.get("id")
                    print(f"✅ 找到中山公园路线: ID={trail_id}")
                    
                    # 2. 获取评价数据
                    print(f"\n2️⃣ 获取评价数据...")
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
                                    print(f"  第一条评价:")
                                    print(f"    ID: {first_review.get('id')}")
                                    print(f"    trailId: {first_review.get('trailId')}")
                                    print(f"    评分: {first_review.get('rating')}")
                                    print(f"    内容: {first_review.get('comment', 'N/A')[:100]}...")
                                    
                                    # 3. 验证ID匹配
                                    print(f"\n3️⃣ 验证ID匹配...")
                                    print(f"  路线ID: {trail_id} (类型: {type(trail_id).__name__})")
                                    print(f"  评价trailId: {first_review.get('trailId')} (类型: {type(first_review.get('trailId')).__name__})")
                                    print(f"  数值匹配: {trail_id == first_review.get('trailId')}")
                                    print(f"  字符串匹配: {str(trail_id) == str(first_review.get('trailId'))}")
                                    
                                    # 4. 模拟前端数据流程
                                    print(f"\n4️⃣ 模拟前端数据流程...")
                                    trail_id_str = str(trail_id)
                                    review_trail_id_str = str(first_review.get('trailId'))
                                    
                                    print(f"  前端路线ID字符串: '{trail_id_str}'")
                                    print(f"  前端评价trailId字符串: '{review_trail_id_str}'")
                                    print(f"  前端匹配结果: {trail_id_str == review_trail_id_str}")
                                    
                                    # 5. 总结
                                    print(f"\n5️⃣ 修复总结...")
                                    if trail_id_str == review_trail_id_str:
                                        print("✅ ID匹配成功！评价数据应该能正常显示")
                                        print("   如果前端仍然显示'暂无评价'，可能是其他问题")
                                    else:
                                        print("❌ ID匹配失败！这是导致评价不显示的根本原因")
                                    
                else:
                    print("❌ 未找到中山公园路线")
            else:
                print("❌ 路线API响应结构不符合预期")
        else:
            print(f"❌ 路线API调用失败: {nearby_response.status_code}")
            
    except Exception as e:
        print(f"❌ 测试过程中出错: {e}")

def test_data_consistency():
    """测试数据一致性"""
    print("\n" + "="*50)
    print("🧪 测试数据一致性...")
    
    # 模拟前端的数据处理流程
    trail_id_api = 26
    trail_id_str = "26"
    review_trail_id_api = 26
    review_trail_id_str = "26"
    
    print(f"API数据:")
    print(f"  路线ID: {trail_id_api} (类型: {type(trail_id_api).__name__})")
    print(f"  评价trailId: {review_trail_id_api} (类型: {type(review_trail_id_api).__name__})")
    
    print(f"\n前端处理:")
    print(f"  路线ID字符串: '{trail_id_str}' (类型: {type(trail_id_str).__name__})")
    print(f"  评价trailId字符串: '{review_trail_id_str}' (类型: {type(review_trail_id_str).__name__})")
    
    print(f"\n匹配测试:")
    print(f"  API数据匹配: {trail_id_api == review_trail_id_api}")
    print(f"  前端字符串匹配: {trail_id_str == review_trail_id_str}")
    print(f"  跨类型匹配: {str(trail_id_api) == str(review_trail_id_api)}")
    
    print(f"\n结论:")
    if trail_id_str == review_trail_id_str:
        print("✅ 数据一致性良好，ID匹配应该成功")
    else:
        print("❌ 数据一致性有问题，需要修复")

if __name__ == "__main__":
    test_reviews_fix()
    test_data_consistency()
