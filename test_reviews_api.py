#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
测试评价API接口
"""

import requests
import json

def test_reviews_api():
    """测试评价API接口"""
    base_url = "http://116.62.32.193:8080"
    
    # 测试获取路线评价列表
    print("🔍 测试获取路线评价列表...")
    
    # 首先获取附近路线
    nearby_url = f"{base_url}/api/trails/nearby"
    nearby_params = {
        "latitude": 31.2397,
        "longitude": 121.4998,
        "radius": 50,
        "limit": 5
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
                
                if trails:
                    # 选择第一条路线来测试评价API
                    first_trail = trails[0]
                    trail_id = first_trail.get("id")
                    trail_name = first_trail.get("name", "未知路线")
                    
                    print(f"\n🎯 选择路线进行评价测试:")
                    print(f"  ID: {trail_id}")
                    print(f"  名称: {trail_name}")
                    
                    # 测试评价API
                    reviews_url = f"{base_url}/api/trails/{trail_id}/reviews"
                    reviews_params = {
                        "page": 1,
                        "pageSize": 10,
                        "sortBy": "newest"
                    }
                    
                    print(f"\n📝 测试评价API: {reviews_url}")
                    reviews_response = requests.get(reviews_url, params=reviews_params, timeout=10)
                    
                    if reviews_response.status_code == 200:
                        reviews_data = reviews_response.json()
                        print("✅ 评价API调用成功!")
                        print(f"响应数据结构: {json.dumps(reviews_data, indent=2, ensure_ascii=False)}")
                        
                        # 分析评价数据
                        if reviews_data.get("success"):
                            if "data" in reviews_data:
                                reviews = reviews_data["data"]
                                if isinstance(reviews, list):
                                    print(f"\n📊 获取到 {len(reviews)} 条评价")
                                    
                                    if reviews:
                                        first_review = reviews[0]
                                        print(f"\n第一条评价信息:")
                                        print(f"  ID: {first_review.get('id')}")
                                        print(f"  评分: {first_review.get('rating')}")
                                        print(f"  内容: {first_review.get('comment', 'N/A')[:100]}...")
                                        print(f"  用户: {first_review.get('user', {}).get('fullName', 'N/A')}")
                                        print(f"  标签: {first_review.get('extractedTags', [])}")
                                    else:
                                        print("⚠️ 该路线暂无评价数据")
                                else:
                                    print(f"⚠️ 评价数据结构不符合预期: {type(reviews)}")
                            else:
                                print("⚠️ 响应中没有data字段")
                        else:
                            print(f"❌ API返回错误: {reviews_data.get('message', 'Unknown error')}")
                    else:
                        print(f"❌ 评价API调用失败: {reviews_response.status_code}")
                        print(f"响应内容: {reviews_response.text}")
                else:
                    print("⚠️ 没有找到路线数据")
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

def test_specific_trail_reviews():
    """测试特定路线的评价（中山公园相关）"""
    print("\n" + "="*50)
    print("🔍 测试特定路线评价（中山公园相关）...")
    
    base_url = "http://116.62.32.193:8080"
    
    # 尝试一些可能的路线ID
    possible_trail_ids = ["1", "2", "3", "4", "5"]
    
    for trail_id in possible_trail_ids:
        try:
            reviews_url = f"{base_url}/api/trails/{trail_id}/reviews"
            print(f"\n📍 测试路线ID {trail_id}: {reviews_url}")
            
            reviews_response = requests.get(reviews_url, timeout=10)
            
            if reviews_response.status_code == 200:
                reviews_data = reviews_response.json()
                print(f"✅ 路线 {trail_id} 评价API调用成功!")
                
                if reviews_data.get("success"):
                    if "data" in reviews_data:
                        reviews = reviews_data["data"]
                        if isinstance(reviews, list):
                            print(f"📊 路线 {trail_id} 有 {len(reviews)} 条评价")
                            
                            if reviews:
                                first_review = reviews[0]
                                print(f"  第一条评价: {first_review.get('comment', 'N/A')[:50]}...")
                        else:
                            print(f"⚠️ 路线 {trail_id} 评价数据结构不符合预期")
                    else:
                        print(f"⚠️ 路线 {trail_id} 响应中没有data字段")
                else:
                    print(f"❌ 路线 {trail_id} API返回错误: {reviews_data.get('message', 'Unknown error')}")
            else:
                print(f"❌ 路线 {trail_id} 评价API调用失败: {reviews_response.status_code}")
                
        except Exception as e:
            print(f"❌ 测试路线 {trail_id} 时出错: {e}")

if __name__ == "__main__":
    test_reviews_api()
    test_specific_trail_reviews()
