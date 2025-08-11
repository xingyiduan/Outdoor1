import os
import time
import json
import re
from selenium import webdriver
from selenium.webdriver.chrome.options import Options
from selenium.webdriver.chrome.service import Service
from selenium.webdriver.common.by import By
from webdriver_manager.chrome import ChromeDriverManager

# 你的 AllTrails 账号
ALLTRAILS_EMAIL = "xing.yd@foxmail.com"
ALLTRAILS_PASSWORD = "Wdjh2479@"

# 浙江地区页面URL
ZHEJIANG_URL = "https://www.alltrails.com/china/zhejiang"

# 输出目录
OUTPUT_DIR = "alltrails_gpx"
os.makedirs(OUTPUT_DIR, exist_ok=True)

def setup_driver():
    """设置Chrome浏览器驱动"""
    chrome_options = Options()
    
    # 基本设置
    chrome_options.add_argument("--no-sandbox")
    chrome_options.add_argument("--disable-dev-shm-usage")
    chrome_options.add_argument("--disable-gpu")
    chrome_options.add_argument("--disable-extensions")
    chrome_options.add_argument("--disable-plugins")
    
    # 保持浏览器打开
    chrome_options.add_experimental_option("detach", True)
    chrome_options.add_experimental_option("excludeSwitches", ["enable-automation"])
    chrome_options.add_experimental_option('useAutomationExtension', False)
    
    # 设置下载目录
    prefs = {
        "download.default_directory": os.path.abspath(OUTPUT_DIR),
        "download.prompt_for_download": False,
        "download.directory_upgrade": True,
        "safebrowsing.enabled": True
    }
    chrome_options.add_experimental_option("prefs", prefs)
    
    # 设置用户代理
    chrome_options.add_argument("--user-agent=Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
    
    # 禁用图片加载以提高速度
    chrome_options.add_argument("--blink-settings=imagesEnabled=false")
    
    try:
        service = Service(ChromeDriverManager().install())
        driver = webdriver.Chrome(service=service, options=chrome_options)
        
        # 设置页面加载超时
        driver.set_page_load_timeout(30)
        driver.implicitly_wait(10)
        
        print("✅ Chrome浏览器启动成功")
        return driver
        
    except Exception as e:
        print(f"❌ 启动Chrome浏览器失败: {e}")
        return None

def login_alltrails(driver):
    """登录AllTrails账号"""
    print("正在访问AllTrails登录页面...")
    driver.get("https://www.alltrails.com/login")
    time.sleep(5)
    
    print(f"当前页面标题: {driver.title}")
    print(f"当前页面URL: {driver.current_url}")
    
    try:
        # 尝试多种方式查找登录元素
        email_input = driver.find_element(By.ID, "user_email")
        password_input = driver.find_element(By.ID, "user_password")
        submit_button = driver.find_element(By.NAME, "commit")
    except:
        try:
            email_input = driver.find_element(By.CSS_SELECTOR, "input[type='email']")
            password_input = driver.find_element(By.CSS_SELECTOR, "input[type='password']")
            submit_button = driver.find_element(By.CSS_SELECTOR, "button[type='submit']")
        except:
            try:
                email_input = driver.find_element(By.XPATH, "//input[@type='email']")
                password_input = driver.find_element(By.XPATH, "//input[@type='password']")
                submit_button = driver.find_element(By.XPATH, "//button[@type='submit']")
            except Exception as e:
                print(f"无法找到登录元素: {e}")
                print("页面源码预览:")
                print(driver.page_source[:1000])
                return False
    
    print("找到登录元素，正在输入账号信息...")
    email_input.send_keys(ALLTRAILS_EMAIL)
    password_input.send_keys(ALLTRAILS_PASSWORD)
    submit_button.click()
    time.sleep(8)
    
    # 检查是否登录成功
    if "login" not in driver.current_url.lower():
        print("✅ 登录成功")
        return True
    else:
        print("❌ 登录可能失败，继续尝试...")
        return True

def get_zhejiang_trails(driver):
    """获取浙江地区的路线列表"""
    print(f"正在访问浙江地区页面: {ZHEJIANG_URL}")
    driver.get(ZHEJIANG_URL)
    time.sleep(8)
    
    print(f"当前页面标题: {driver.title}")
    print(f"当前页面URL: {driver.current_url}")
    
    # 保存页面源码用于分析
    page_source = driver.page_source
    with open(os.path.join(OUTPUT_DIR, "zhejiang_page.html"), "w", encoding="utf-8") as f:
        f.write(page_source)
    
    # 查找路线链接
    trail_links = []
    
    # 方法1: 查找路线卡片链接
    try:
        trail_cards = driver.find_elements(By.CSS_SELECTOR, "a[href*='/trail/']")
        for card in trail_cards:
            href = card.get_attribute("href")
            if href and "/trail/" in href:
                trail_links.append(href)
    except Exception as e:
        print(f"查找路线卡片时出错: {e}")
    
    # 方法2: 使用正则表达式查找
    if not trail_links:
        trail_links = re.findall(r'href="(/trail/[^"]+)"', page_source)
        trail_links = [f"https://www.alltrails.com{link}" for link in trail_links if link.startswith('/trail/')]
    
    # 方法3: 查找"查看路线"按钮
    if not trail_links:
        try:
            view_buttons = driver.find_elements(By.XPATH, "//a[contains(text(), 'View Trail') or contains(text(), '查看路线')]")
            for button in view_buttons:
                href = button.get_attribute("href")
                if href and "/trail/" in href:
                    trail_links.append(href)
        except Exception as e:
            print(f"查找查看路线按钮时出错: {e}")
    
    # 去重
    trail_links = list(set(trail_links))
    
    print(f"找到 {len(trail_links)} 个路线链接")
    return trail_links

def download_trail_details(driver, trail_urls, max_trails=10):
    """下载路线详情和GPX文件"""
    processed_trails = []
    
    for i, trail_url in enumerate(trail_urls[:max_trails]):
        print(f"\n🔍 正在处理第 {i+1} 个路线: {trail_url}")
        
        try:
            driver.get(trail_url)
            time.sleep(5)
            
            # 获取路线页面信息
            trail_page_source = driver.page_source
            
            # 提取路线名称
            trail_name = "unknown_trail"
            name_match = re.search(r'<title>([^<]+)</title>', trail_page_source)
            if name_match:
                trail_name = name_match.group(1).replace(' | AllTrails', '').strip()
                trail_name = re.sub(r'[^\w\s-]', '', trail_name)  # 清理文件名
            
            # 尝试下载GPX文件
            gpx_downloaded = False
            gpx_file_path = None
            
            try:
                # 1. 查找并点击"Download the route"按钮
                download_buttons = driver.find_elements(By.XPATH, "//a[contains(text(), 'Download the route') or contains(text(), 'Download')]")
                if not download_buttons:
                    # 尝试其他可能的文本
                    download_buttons = driver.find_elements(By.XPATH, "//button[contains(text(), 'Download') or contains(text(), '下载')]")
                
                if download_buttons:
                    print("找到下载按钮，正在点击...")
                    download_buttons[0].click()
                    time.sleep(3)
                    
                    # 2. 在弹出的模态框中查找"Export map file"选项
                    export_options = driver.find_elements(By.XPATH, "//div[contains(text(), 'Export map file') or contains(text(), '导出地图文件')]")
                    if not export_options:
                        # 尝试其他可能的文本
                        export_options = driver.find_elements(By.XPATH, "//*[contains(text(), 'Export') or contains(text(), '导出')]")
                    
                    if export_options:
                        print("找到导出选项，正在点击...")
                        export_options[0].click()
                        time.sleep(2)
                        
                        # 3. 选择GPX Track格式
                        gpx_format_options = driver.find_elements(By.XPATH, "//*[contains(text(), 'GPX Track') or contains(text(), 'GPX')]")
                        if gpx_format_options:
                            print("找到GPX格式选项，正在选择...")
                            gpx_format_options[0].click()
                            time.sleep(1)
                            
                            # 4. 点击Export按钮
                            export_buttons = driver.find_elements(By.XPATH, "//button[contains(text(), 'Export') or contains(text(), '导出')]")
                            if export_buttons:
                                print("找到Export按钮，正在点击下载...")
                                export_buttons[0].click()
                                time.sleep(5)  # 等待下载开始
                                
                                # 检查下载目录中是否有新的GPX文件
                                gpx_file_path = check_for_new_gpx_file(trail_name)
                                if gpx_file_path:
                                    gpx_downloaded = True
                                    print(f"✅ GPX文件下载成功: {gpx_file_path}")
                                else:
                                    print("⚠️ GPX文件下载可能失败，请检查下载目录")
                            else:
                                print("❌ 未找到Export按钮")
                        else:
                            print("❌ 未找到GPX格式选项")
                    else:
                        print("❌ 未找到Export map file选项")
                else:
                    print("❌ 未找到Download the route按钮")
                    
            except Exception as e:
                print(f"下载GPX文件时出错: {e}")
            
            # 保存页面源码作为备份
            trail_file = os.path.join(OUTPUT_DIR, f"{i+1}_{trail_name}.html")
            with open(trail_file, "w", encoding="utf-8") as f:
                f.write(trail_page_source)
            
            print(f"✅ 已保存页面源码: {trail_file}")
            
            processed_trails.append({
                'url': trail_url,
                'name': trail_name,
                'html_file': trail_file,
                'gpx_file': gpx_file_path,
                'gpx_downloaded': gpx_downloaded
            })
            
        except Exception as e:
            print(f"❌ 处理路线时出错: {e}")
            continue
    
    return processed_trails

def check_for_new_gpx_file(trail_name):
    """检查下载目录中是否有新的GPX文件"""
    import glob
    import time
    
    # 获取当前时间戳
    current_time = time.time()
    
    # 查找最近下载的GPX文件
    gpx_files = glob.glob(os.path.join(OUTPUT_DIR, "*.gpx"))
    
    for gpx_file in gpx_files:
        # 检查文件修改时间（最近5分钟内）
        if current_time - os.path.getmtime(gpx_file) < 300:  # 5分钟 = 300秒
            # 检查文件名是否包含路线名称的一部分
            trail_name_clean = re.sub(r'[^\w\s]', '', trail_name).lower()
            file_name_clean = os.path.basename(gpx_file).lower()
            
            # 如果文件名包含路线名称的关键词，认为是匹配的文件
            if any(word in file_name_clean for word in trail_name_clean.split() if len(word) > 2):
                return gpx_file
    
    return None

def main():
    """主函数"""
    driver = None
    try:
        driver = setup_driver()
        
        # 登录
        if not login_alltrails(driver):
            print("登录失败，退出程序")
            return
        
        # 获取浙江路线
        trail_urls = get_zhejiang_trails(driver)
        
        if trail_urls:
            print(f"\n📊 成功找到 {len(trail_urls)} 个路线")
            
            # 下载路线详情
            processed_trails = download_trail_details(driver, trail_urls, max_trails=15)
            
            print(f"\n📊 成功处理了 {len(processed_trails)} 个路线")
            for trail in processed_trails:
                status = "✅" if trail['gpx_downloaded'] else "⚠️"
                print(f"  {status} {trail['name']}")
                print(f"    HTML文件: {trail['html_file']}")
                if trail['gpx_file']:
                    print(f"    GPX文件: {trail['gpx_file']}")
                else:
                    print(f"    GPX文件: 下载失败")
            
            # 保存处理结果到JSON文件
            results_file = os.path.join(OUTPUT_DIR, "zhejiang_trails_results.json")
            with open(results_file, "w", encoding="utf-8") as f:
                json.dump(processed_trails, f, ensure_ascii=False, indent=2)
            print(f"\n📄 处理结果已保存到: {results_file}")
            
        else:
            print("未找到任何路线链接")
            print("页面源码预览:")
            print(driver.page_source[:1000])
            
    except Exception as e:
        print(f"程序执行出错: {e}")
        import traceback
        traceback.print_exc()
        
    finally:
        if driver:
            driver.quit()
            print("浏览器已关闭")

if __name__ == "__main__":
    main() 