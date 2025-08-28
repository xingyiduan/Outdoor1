#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
GPX轨迹接口集成测试
测试徒步轨迹APP中GPX轨迹相关的接口功能
"""

import requests
import json
from typing import Dict, Any, Optional

class GPXTrailAPITester:
    def __init__(self, base_url: str = "http://localhost:8000"):
        self.base_url = base_url
        self.session = requests.Session()
        
    def test_get_trail_gpx_info(self, trail_id: str) -> Optional[Dict[str, Any]]:
        """测试获取路线GPX轨迹文件信息"""
        url = f"{self.base_url}/api/trails/{trail_id}/gpx"
        
        try:
            response = self.session.get(url)
            print(f"📍 获取路线GPX信息 - 状态码: {response.status_code}")
            
            if response.status_code == 200:
                data = response.json()
                print(f"✅ 成功获取GPX信息: {data.get('data', {}).get('fileName', 'N/A')}")
                return data
            else:
                print(f"❌ 获取GPX信息失败: {response.text}")
                return None
                
        except Exception as e:
            print(f"❌ 请求异常: {e}")
            return None
    
    def test_get_trail_gpx_download(self, trail_id: str) -> Optional[Dict[str, Any]]:
        """测试获取路线GPX轨迹下载信息"""
        url = f"{self.base_url}/api/trails/{trail_id}/gpx/download"
        
        try:
            response = self.session.get(url)
            print(f"📍 获取路线GPX下载信息 - 状态码: {response.status_code}")
            
            if response.status_code == 200:
                data = response.json()
                print(f"✅ 成功获取下载信息: {data.get('data', {}).get('trailName', 'N/A')}")
                return data
            else:
                print(f"❌ 获取下载信息失败: {response.text}")
                return None
                
        except Exception as e:
            print(f"❌ 请求异常: {e}")
            return None
    
    def test_batch_get_trails_gpx(self, trail_ids: list) -> Optional[Dict[str, Any]]:
        """测试批量获取多个路线的GPX轨迹信息"""
        ids_string = ",".join(map(str, trail_ids))
        url = f"{self.base_url}/api/trails/gpx/batch?trailIds={ids_string}"
        
        try:
            response = self.session.get(url)
            print(f"📍 批量获取路线GPX信息 - 状态码: {response.status_code}")
            
            if response.status_code == 200:
                data = response.json()
                trails_count = len(data.get('data', {}).get('trails', []))
                print(f"✅ 成功获取 {trails_count} 条路线的GPX信息")
                return data
            else:
                print(f"❌ 批量获取失败: {response.text}")
                return None
                
        except Exception as e:
            print(f"❌ 请求异常: {e}")
            return None
    
    def test_download_gpx_file(self, download_url: str, save_path: str = None) -> bool:
        """测试下载GPX文件"""
        try:
            response = self.session.get(download_url, stream=True)
            print(f"📍 下载GPX文件 - 状态码: {response.status_code}")
            
            if response.status_code == 200:
                if save_path:
                    with open(save_path, 'wb') as f:
                        for chunk in response.iter_content(chunk_size=8192):
                            f.write(chunk)
                    print(f"✅ 文件已保存到: {save_path}")
                else:
                    content = response.content
                    print(f"✅ 文件下载成功，大小: {len(content)} 字节")
                return True
            else:
                print(f"❌ 文件下载失败: {response.text}")
                return False
                
        except Exception as e:
            print(f"❌ 下载异常: {e}")
            return False
    
    def run_all_tests(self):
        """运行所有测试"""
        print("🚀 开始GPX轨迹接口集成测试")
        print("=" * 50)
        
        # 测试路线ID列表
        test_trail_ids = ["1", "2", "3"]
        
        for trail_id in test_trail_ids:
            print(f"\n🔍 测试路线 {trail_id}:")
            print("-" * 30)
            
            # 测试获取GPX信息
            gpx_info = self.test_get_trail_gpx_info(trail_id)
            
            # 测试获取下载信息
            download_info = self.test_get_trail_gpx_download(trail_id)
            
            # 如果有下载链接，测试下载功能
            if download_info and 'data' in download_info:
                download_url = download_info['data'].get('downloadUrl')
                if download_url:
                    print(f"📥 测试下载GPX文件...")
                    self.test_download_gpx_file(download_url)
        
        # 测试批量获取
        print(f"\n🔍 测试批量获取GPX信息:")
        print("-" * 30)
        self.test_batch_get_trails_gpx(test_trail_ids)
        
        print("\n" + "=" * 50)
        print("🎉 GPX轨迹接口集成测试完成")

def main():
    """主函数"""
    # 创建测试器实例
    tester = GPXTrailAPITester()
    
    # 运行所有测试
    tester.run_all_tests()

if __name__ == "__main__":
    main()

