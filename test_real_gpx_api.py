#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
测试真实的GPX API接口 - 多路线测试
"""

import requests
import json

def test_single_trail(trail_id):
    """测试单个路线的GPX API"""
    
    base_url = "http://116.62.32.193:8080"
    result_lines = []
    
    result_lines.append(f"\n📍 测试路线 {trail_id} 的GPX信息")
    result_lines.append("-" * 40)
    
    try:
        url = f"{base_url}/api/trails/{trail_id}/gpx"
        result_lines.append(f"请求URL: {url}")
        
        response = requests.get(url, timeout=10)
        result_lines.append(f"HTTP状态码: {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            
            if data.get('success') == True and data.get('data'):
                # 成功获取GPX数据
                gpx_info = data['data']
                result_lines.append(f"✅ 成功获取路线 {trail_id} 的GPX数据:")
                result_lines.append(f"   - 文件名: {gpx_info.get('fileName')}")
                result_lines.append(f"   - 描述: {gpx_info.get('description')}")
                result_lines.append(f"   - 文件大小: {gpx_info.get('fileSize')} 字节")
                result_lines.append(f"   - 下载URL: {gpx_info.get('downloadUrl')}")
                
                # 尝试下载GPX文件
                download_url = gpx_info.get('downloadUrl')
                if download_url:
                    try:
                        gpx_response = requests.get(download_url, timeout=15)
                        if gpx_response.status_code == 200:
                            gpx_content = gpx_response.text
                            
                            # 解析轨迹点
                            track_points = []
                            lines = gpx_content.split('\n')
                            for line in lines:
                                line = line.strip()
                                if '<trkpt' in line:
                                    if 'lat=' in line and 'lon=' in line:
                                        try:
                                            lat_start = line.find('lat="') + 5
                                            lat_end = line.find('"', lat_start)
                                            lat = float(line[lat_start:lat_end])
                                            
                                            lon_start = line.find('lon="') + 5
                                            lon_end = line.find('"', lon_start)
                                            lon = float(line[lon_start:lon_end])
                                            
                                            track_points.append((lat, lon))
                                        except:
                                            pass
                            
                            result_lines.append(f"   - 轨迹点数量: {len(track_points)} 个")
                            if track_points:
                                result_lines.append(f"   - 坐标范围: 纬度({min(p[0] for p in track_points):.5f}, {max(p[0] for p in track_points):.5f})")
                                result_lines.append(f"             经度({min(p[1] for p in track_points):.5f}, {max(p[1] for p in track_points):.5f})")
                        else:
                            result_lines.append(f"   - ❌ 下载失败: {gpx_response.status_code}")
                            
                    except Exception as e:
                        result_lines.append(f"   - ❌ 下载出错: {e}")
                else:
                    result_lines.append(f"   - ❌ 下载URL为空")
                    
            elif data.get('success') == False:
                # API调用成功但业务逻辑失败
                error_info = data.get('error', {})
                error_code = error_info.get('code', 'unknown')
                error_message = error_info.get('message', '未知错误')
                
                if error_code == '500':
                    result_lines.append(f"⚠️  路线 {trail_id}: {error_message}")
                elif error_code == '2001':
                    result_lines.append(f"❌ 路线 {trail_id}: {error_message}")
                else:
                    result_lines.append(f"❌ 路线 {trail_id}: 错误代码 {error_code} - {error_message}")
            else:
                result_lines.append(f"❌ 路线 {trail_id}: 响应格式异常")
                result_lines.append(f"   响应结构: {list(data.keys()) if isinstance(data, dict) else type(data)}")
                
        elif response.status_code == 404:
            result_lines.append(f"❌ 路线 {trail_id}: HTTP 404 - 接口不存在")
        else:
            result_lines.append(f"❌ 路线 {trail_id}: HTTP {response.status_code} - 请求失败")
            
    except requests.exceptions.RequestException as e:
        result_lines.append(f"❌ 路线 {trail_id}: 网络请求错误 - {e}")
    except Exception as e:
        result_lines.append(f"❌ 路线 {trail_id}: 其他错误 - {e}")
    
    # 打印结果
    result_text = "\n".join(result_lines)
    print(result_text)
    
    # 返回结果类型用于统计
    if "✅ 成功获取" in result_text:
        return "success"
    elif "⚠️" in result_text:
        return "no_gpx"
    elif "❌ 路线" in result_text and "路线不存在" in result_text:
        return "not_exist"
    else:
        return "other"

def test_multiple_trails():
    """测试多个路线的GPX API"""
    
    print("🧪 开始测试多个路线的GPX API接口")
    print("=" * 60)
    
    # 测试更大范围的路线ID
    trail_ids = list(range(1, 51)) + [60, 70, 80, 90, 100, 150, 200, 250, 300]
    
    success_count = 0
    no_gpx_count = 0
    not_exist_count = 0
    
    for trail_id in trail_ids:
        result = test_single_trail(trail_id)
        
        # 统计结果
        if result == "success":
            success_count += 1
        elif result == "no_gpx":
            no_gpx_count += 1
        elif result == "not_exist":
            not_exist_count += 1
    
    print("\n" + "=" * 60)
    print("📊 测试统计结果:")
    print(f"   - 成功获取GPX数据: {success_count} 个路线")
    print(f"   - 路线存在但无GPX: {no_gpx_count} 个路线")
    print(f"   - 路线不存在: {not_exist_count} 个路线")
    print(f"   - 总计测试: {len(trail_ids)} 个路线ID")
    print("=" * 60)
    print("🧪 多路线测试完成")

def test_real_gpx_api():
    """测试真实的GPX API接口"""
    
    # 真实API地址
    base_url = "http://116.62.32.193:8080"
    
    print("🧪 开始测试真实的GPX API接口")
    print("=" * 50)
    
    # 测试1: 获取路线26的GPX信息
    print("📍 测试1: 获取路线26的GPX信息")
    try:
        url = f"{base_url}/api/trails/26/gpx"
        print(f"请求URL: {url}")
        
        response = requests.get(url, timeout=10)
        print(f"HTTP状态码: {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            print("✅ 成功获取数据:")
            print(json.dumps(data, indent=2, ensure_ascii=False))
            
            # 提取关键信息
            if data.get('success') and data.get('data'):
                gpx_info = data['data']
                print(f"\n📊 解析结果:")
                print(f"   - 文件名: {gpx_info.get('fileName')}")
                print(f"   - 原始文件名: {gpx_info.get('originalFileName')}")
                print(f"   - 描述: {gpx_info.get('description')}")
                print(f"   - 文件大小: {gpx_info.get('fileSize')} 字节")
                print(f"   - 下载URL: {gpx_info.get('downloadUrl')}")
                print(f"   - 上传时间: {gpx_info.get('uploadedAt')}")
                print(f"   - 上传者: {gpx_info.get('uploadedBy')}")
                
                # 测试2: 下载GPX文件
                print(f"\n📍 测试2: 下载GPX文件")
                download_url = gpx_info.get('downloadUrl')
                if download_url:
                    print(f"下载URL: {download_url}")
                    
                    try:
                        gpx_response = requests.get(download_url, timeout=15)
                        print(f"下载状态码: {gpx_response.status_code}")
                        
                        if gpx_response.status_code == 200:
                            gpx_content = gpx_response.text
                            print(f"✅ 成功下载GPX文件")
                            print(f"   文件大小: {len(gpx_content)} 字符")
                            print(f"   文件内容预览:")
                            print("-" * 40)
                            print(gpx_content[:500] + "..." if len(gpx_content) > 500 else gpx_content)
                            print("-" * 40)
                            
                            # 简单解析GPX内容
                            track_points = []
                            lines = gpx_content.split('\n')
                            for line in lines:
                                line = line.strip()
                                if '<trkpt' in line:
                                    # 提取经纬度
                                    if 'lat=' in line and 'lon=' in line:
                                        try:
                                            # 简单的正则提取
                                            lat_start = line.find('lat="') + 5
                                            lat_end = line.find('"', lat_start)
                                            lat = float(line[lat_start:lat_end])
                                            
                                            lon_start = line.find('lon="') + 5
                                            lon_end = line.find('"', lon_start)
                                            lon = float(line[lon_start:lon_end])
                                            
                                            track_points.append((lat, lon))
                                        except:
                                            pass
                            
                            print(f"\n📍 GPX解析结果:")
                            print(f"   找到 {len(track_points)} 个轨迹点")
                            if track_points:
                                print(f"   第一个点: 纬度={track_points[0][0]}, 经度={track_points[0][1]}")
                                print(f"   最后一个点: 纬度={track_points[-1][0]}, 经度={track_points[-1][1]}")
                        else:
                            print(f"❌ 下载失败: {gpx_response.status_code}")
                            
                    except Exception as e:
                        print(f"❌ 下载GPX文件时出错: {e}")
                else:
                    print("❌ 下载URL为空")
            else:
                print("❌ API响应格式不正确")
                
        else:
            print(f"❌ 请求失败: {response.status_code}")
            print(f"响应内容: {response.text}")
            
    except requests.exceptions.RequestException as e:
        print(f"❌ 网络请求错误: {e}")
    except Exception as e:
        print(f"❌ 其他错误: {e}")
    
    print("\n" + "=" * 50)
    print("🧪 测试完成")

if __name__ == "__main__":
    # 测试多个路线
    test_multiple_trails()
