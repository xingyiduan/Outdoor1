#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
测试路线数据状态
"""

import requests
import json

def test_trails_data():
    """测试路线数据状态"""
    base_url = "http://116.62.32.193:8080"
    
    print("🔍 测试路线数据状态...")
    
    # 获取附近路线
    nearby_url = f"{base_url}/api/trails/nearby"
    nearby_params = {
        "latitude": 31.2397,
        "longitude": 121.4998,
        "radius": 50,
        "limit": 20
    }
    
    try:
        print(f"📍 获取附近路线: {nearby_url}")
        nearby_response = requests.get(nearby_url, params=nearby_params, timeout=10)
        
        if nearby_response.status_code == 200:
            nearby_data = nearby_response.json()
            print("✅ 成功获取附近路线")
            
            if nearby_data.get("success") and "data" in nearby_data and "trails" in nearby_data["data"]:
                trails = nearby_data["data"]["trails"]
                print(f"📊 找到 {len(trails)} 条路线")
                
                # 查找中山公园路线
                zhongshan_park_trail = None
                for trail in trails:
                    if "中山公园" in trail.get("name", ""):
                        zhongshan_park_trail = trail
                        break
                
                if zhongshan_park_trail:
                    print(f"\n🎯 找到中山公园路线:")
                    print(f"  ID: {zhongshan_park_trail.get('id')}")
                    print(f"  名称: {zhongshan_park_trail.get('name')}")
                    print(f"  描述: {zhongshan_park_trail.get('description', 'N/A')[:100]}...")
                    print(f"  位置: {zhongshan_park_trail.get('locationText')}")
                    print(f"  长度: {zhongshan_park_trail.get('lengthKm')} km")
                    print(f"  难度: {zhongshan_park_trail.get('difficulty')}")
                    print(f"  评分: {zhongshan_park_trail.get('averageRating')}")
                    print(f"  评价数量: {zhongshan_park_trail.get('ratingCount')}")
                    
                    # 检查是否有评价数据
                    trail_id = zhongshan_park_trail.get("id")
                    reviews_url = f"{base_url}/api/trails/{trail_id}/reviews"
                    
                    print(f"\n📝 检查评价数据: {reviews_url}")
                    reviews_response = requests.get(reviews_url, timeout=10)
                    
                    if reviews_response.status_code == 200:
                        reviews_data = reviews_response.json()
                        if reviews_data.get("success"):
                            if "data" in reviews_data and "data" in reviews_data["data"]:
                                reviews = reviews_data["data"]["data"]
                                print(f"✅ 中山公园路线有 {len(reviews)} 条评价")
                                
                                if reviews:
                                    first_review = reviews[0]
                                    print(f"  第一条评价: {first_review.get('comment', 'N/A')[:100]}...")
                                    print(f"  评分: {first_review.get('rating')}")
                            else:
                                print("⚠️ 评价数据结构不符合预期")
                        else:
                            print(f"❌ 评价API返回错误: {reviews_data.get('message')}")
                    else:
                        print(f"❌ 评价API调用失败: {reviews_response.status_code}")
                        
                else:
                    print("\n❌ 未找到中山公园路线")
                    print("\n所有路线列表:")
                    for i, trail in enumerate(trails):
                        print(f"  {i+1}. ID: {trail.get('id')}, 名称: {trail.get('name')}")
                
            else:
                print("❌ 附近路线API响应结构不符合预期")
                print(f"响应数据: {json.dumps(nearby_data, indent=2, ensure_ascii=False)}")
        else:
            print(f"❌ 获取附近路线失败: {nearby_response.status_code}")
            print(f"响应内容: {nearby_response.text}")
            
    except requests.exceptions.RequestException as e:
        print(f"❌ 网络请求异常: {e}")
    except json.JSONDecodeError as e:
        print(f"❌ JSON解析失败: {e}")
    except Exception as e:
        print(f"❌ 其他错误: {e}")

if __name__ == "__main__":
    test_trails_data()
