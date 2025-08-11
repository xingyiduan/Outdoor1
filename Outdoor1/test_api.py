#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
测试新的API端点
"""

import requests
import json

def test_new_api():
    """测试新的API端点"""
    url = "http://116.62.32.193:8080/api/trails/nearby"
    params = {
        "latitude": 31.2397,
        "longitude": 121.4998,
        "radius": 50,
        "limit": 20
    }
    
    print("测试新的API端点...")
    print(f"URL: {url}")
    print(f"参数: {params}")
    print("-" * 50)
    
    try:
        response = requests.get(url, params=params, timeout=10)
        print(f"状态码: {response.status_code}")
        print(f"响应头: {dict(response.headers)}")
        
        if response.status_code == 200:
            data = response.json()
            print("✅ API请求成功!")
            print(f"响应数据结构: {json.dumps(data, indent=2, ensure_ascii=False)}")
            
            # 验证数据结构
            if "success" in data and data["success"]:
                if "data" in data and "trails" in data["data"]:
                    trails = data["data"]["trails"]
                    print(f"\n📊 获取到 {len(trails)} 条路线")
                    
                    if trails:
                        first_trail = trails[0]
                        print(f"\n第一条路线信息:")
                        print(f"  ID: {first_trail.get('id')}")
                        print(f"  名称: {first_trail.get('name')}")
                        print(f"  描述: {first_trail.get('description', 'N/A')[:100]}...")
                        print(f"  位置: {first_trail.get('locationText')}")
                        print(f"  长度: {first_trail.get('lengthKm')} km")
                        print(f"  难度: {first_trail.get('difficulty')}")
                        print(f"  评分: {first_trail.get('averageRating')}")
                        
                        # 检查可选字段
                        optional_fields = ['imageURLs', 'tags', 'routeType', 'tips', 'bestTimeToVisit']
                        for field in optional_fields:
                            value = first_trail.get(field)
                            print(f"  {field}: {value} ({type(value).__name__})")
                else:
                    print("❌ 响应数据结构不符合预期")
            else:
                print(f"❌ API返回错误: {data.get('error', 'Unknown error')}")
        else:
            print(f"❌ HTTP请求失败: {response.status_code}")
            print(f"响应内容: {response.text}")
            
    except requests.exceptions.RequestException as e:
        print(f"❌ 网络请求异常: {e}")
    except json.JSONDecodeError as e:
        print(f"❌ JSON解析失败: {e}")
    except Exception as e:
        print(f"❌ 其他错误: {e}")

if __name__ == "__main__":
    test_new_api() 