import os
import time
import json
import re
from selenium import webdriver
from selenium.webdriver.chrome.options import Options
from selenium.webdriver.chrome.service import Service
from selenium.webdriver.common.by import By
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC
from webdriver_manager.chrome import ChromeDriverManager

# 你的 AllTrails 账号
ALLTRAILS_EMAIL = "xing.yd@foxmail.com"
ALLTRAILS_PASSWORD = "Wdjh2479@"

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
    
    # 增加超时设置
    chrome_options.add_argument("--timeout=60000")
    chrome_options.add_argument("--page-load-strategy=eager")
    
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
    
    try:
        service = Service(ChromeDriverManager().install())
        driver = webdriver.Chrome(service=service, options=chrome_options)
        
        # 设置页面加载超时
        driver.set_page_load_timeout(60)  # 增加到60秒
        driver.implicitly_wait(20)  # 增加到20秒
        
        print("✅ Chrome浏览器启动成功")
        return driver
        
    except Exception as e:
        print(f"❌ 启动Chrome浏览器失败: {e}")
        return None

def login_alltrails(driver):
    """登录AllTrails账号"""
    print("正在访问AllTrails登录页面...")
    
    try:
        driver.get("https://www.alltrails.com/login")
        print("页面加载中，请稍候...")
        time.sleep(10)  # 增加等待时间
        
        print(f"当前页面标题: {driver.title}")
        print(f"当前页面URL: {driver.current_url}")
        
        # 等待页面完全加载
        WebDriverWait(driver, 30).until(
            EC.presence_of_element_located((By.TAG_NAME, "body"))
        )
        
        # 尝试多种方式查找登录元素
        email_input = None
        password_input = None
        submit_button = None
        
        try:
            # 方法1: 查找包含"email"的输入框
            email_input = driver.find_element(By.CSS_SELECTOR, "input[type='email'], input[name*='email'], input[id*='email']")
            password_input = driver.find_element(By.CSS_SELECTOR, "input[type='password'], input[name*='password'], input[id*='password']")
            submit_button = driver.find_element(By.CSS_SELECTOR, "button[type='submit'], input[type='submit'], button:contains('Sign In'), button:contains('登录')")
        except:
            try:
                # 方法2: 使用XPath查找
                email_input = driver.find_element(By.XPATH, "//input[@type='email' or contains(@name, 'email') or contains(@id, 'email')]")
                password_input = driver.find_element(By.XPATH, "//input[@type='password' or contains(@name, 'password') or contains(@id, 'password')]")
                submit_button = driver.find_element(By.XPATH, "//button[@type='submit'] or //input[@type='submit'] or //button[contains(text(), 'Sign In')]")
            except:
                try:
                    # 方法3: 查找任何可能的登录元素
                    all_inputs = driver.find_elements(By.TAG_NAME, "input")
                    for input_elem in all_inputs:
                        input_type = input_elem.get_attribute("type")
                        input_name = input_elem.get_attribute("name") or ""
                        input_id = input_elem.get_attribute("id") or ""
                        
                        if input_type == "email" or "email" in input_name.lower() or "email" in input_id.lower():
                            email_input = input_elem
                        elif input_type == "password" or "password" in input_name.lower() or "password" in input_id.lower():
                            password_input = input_elem
                        elif input_type == "submit":
                            submit_button = input_elem
                    
                    # 如果还没找到提交按钮，查找包含"Sign In"的按钮
                    if not submit_button:
                        buttons = driver.find_elements(By.TAG_NAME, "button")
                        for button in buttons:
                            button_text = button.text.lower()
                            if "sign" in button_text or "login" in button_text or "submit" in button_text:
                                submit_button = button
                                break
                except Exception as e:
                    print(f"查找登录元素时出错: {e}")
        
        if not email_input or not password_input or not submit_button:
            print("❌ 无法找到登录元素")
            print("页面源码预览:")
            print(driver.page_source[:2000])
            return False
        
        print("找到登录元素，正在输入账号信息...")
        email_input.clear()
        email_input.send_keys(ALLTRAILS_EMAIL)
        time.sleep(1)
        
        password_input.clear()
        password_input.send_keys(ALLTRAILS_PASSWORD)
        time.sleep(1)
        
        print("正在点击登录按钮...")
        driver.execute_script("arguments[0].click();", submit_button)
        time.sleep(10)  # 增加登录后等待时间
        
        # 检查是否登录成功
        current_url = driver.current_url.lower()
        if "login" not in current_url and "signin" not in current_url:
            print("✅ 登录成功")
            return True
        else:
            print("⚠️ 登录可能失败，但继续尝试...")
            return True
            
    except Exception as e:
        print(f"登录过程中出错: {e}")
        import traceback
        traceback.print_exc()
        return False

def get_zhejiang_trail_urls():
    """从已有的HTML文件中提取浙江路线的URL"""
    trail_urls = []
    
    # 从已有的HTML文件名中提取路线信息
    html_files = [f for f in os.listdir(OUTPUT_DIR) if f.endswith('.html') and 'Zhejiang' in f]
    
    for html_file in html_files:
        # 从文件名中提取路线名称
        trail_name = html_file.replace('.html', '').split('_', 1)[1] if '_' in html_file else html_file.replace('.html', '')
        print(f"找到浙江路线: {trail_name}")
        
        # 构造可能的URL格式
        # 根据文件名构造URL
        if "Mount Mogan" in trail_name:
            trail_urls.append("https://www.alltrails.com/trail/china/zhejiang/mount-mogan-solvang-viewpoint-loop")
        elif "Nine Streams" in trail_name:
            trail_urls.append("https://www.alltrails.com/trail/china/zhejiang/nine-streams-and-eighteen-streams-trail")
        elif "Jiufengshan" in trail_name:
            trail_urls.append("https://www.alltrails.com/trail/china/zhejiang/jiufengshan-gorge-trail")
        elif "Double Moon Bay" in trail_name:
            trail_urls.append("https://www.alltrails.com/trail/china/zhejiang/double-moon-bay-on-huizhou-peninsula")
        elif "FaTou South" in trail_name:
            trail_urls.append("https://www.alltrails.com/trail/china/zhejiang/fatou-south-trail")
    
    return trail_urls

def download_gpx_from_trail(driver, trail_url, trail_name):
    """按照指定路径下载路线的GPX文件"""
    print(f"\n🔍 正在处理路线: {trail_name}")
    print(f"URL: {trail_url}")
    
    try:
        # 访问路线页面
        driver.get(trail_url)
        print("页面加载中，请稍候...")
        time.sleep(8)  # 增加等待时间
        
        print(f"当前页面标题: {driver.title}")
        
        # 等待页面加载完成
        WebDriverWait(driver, 30).until(
            EC.presence_of_element_located((By.TAG_NAME, "body"))
        )
        
        # 1. 查找并点击"Download the route"按钮
        print("正在查找Download the route按钮...")
        
        # 尝试多种方式查找下载按钮
        download_button = None
        try:
            # 方法1: 查找包含"Download"文本的按钮
            download_button = driver.find_element(By.XPATH, "//button[contains(text(), 'Download') or contains(text(), '下载')]")
        except:
            try:
                # 方法2: 查找包含"Download"文本的链接
                download_button = driver.find_element(By.XPATH, "//a[contains(text(), 'Download') or contains(text(), '下载')]")
            except:
                try:
                    # 方法3: 查找包含"Download"文本的任何元素
                    download_button = driver.find_element(By.XPATH, "//*[contains(text(), 'Download') or contains(text(), '下载')]")
                except:
                    print("❌ 未找到Download按钮，尝试其他方法...")
                    
                    # 保存页面源码用于分析
                    page_source = driver.page_source
                    with open(os.path.join(OUTPUT_DIR, f"debug_{trail_name}.html"), "w", encoding="utf-8") as f:
                        f.write(page_source)
                    print(f"已保存调试页面: debug_{trail_name}.html")
                    return False
        
        if download_button:
            print("找到Download按钮，正在点击...")
            driver.execute_script("arguments[0].click();", download_button)
            time.sleep(5)  # 增加等待时间
            
            # 2. 在弹出的模态框中查找"Export map file"选项
            print("正在查找Export map file选项...")
            export_option = None
            
            try:
                # 尝试多种方式查找导出选项
                export_option = driver.find_element(By.XPATH, "//*[contains(text(), 'Export map file') or contains(text(), '导出地图文件')]")
            except:
                try:
                    export_option = driver.find_element(By.XPATH, "//*[contains(text(), 'Export') or contains(text(), '导出')]")
                except:
                    print("❌ 未找到Export map file选项")
                    return False
            
            if export_option:
                print("找到Export map file选项，正在点击...")
                driver.execute_script("arguments[0].click();", export_option)
                time.sleep(3)  # 增加等待时间
                
                # 3. 选择GPX Track格式
                print("正在选择GPX Track格式...")
                gpx_option = None
                
                try:
                    gpx_option = driver.find_element(By.XPATH, "//*[contains(text(), 'GPX Track') or contains(text(), 'GPX')]")
                except:
                    print("❌ 未找到GPX Track选项")
                    return False
                
                if gpx_option:
                    print("找到GPX Track选项，正在选择...")
                    driver.execute_script("arguments[0].click();", gpx_option)
                    time.sleep(2)  # 增加等待时间
                    
                    # 4. 点击Export按钮
                    print("正在查找Export按钮...")
                    export_button = None
                    
                    try:
                        export_button = driver.find_element(By.XPATH, "//button[contains(text(), 'Export') or contains(text(), '导出')]")
                    except:
                        print("❌ 未找到Export按钮")
                        return False
                    
                    if export_button:
                        print("找到Export按钮，正在点击下载...")
                        driver.execute_script("arguments[0].click();", export_button)
                        time.sleep(8)  # 增加等待时间
                        
                        # 检查下载目录中是否有新的GPX文件
                        gpx_file = check_for_new_gpx_file(trail_name)
                        if gpx_file:
                            print(f"✅ GPX文件下载成功: {gpx_file}")
                            return True
                        else:
                            print("⚠️ GPX文件下载可能失败，请检查下载目录")
                            return False
                    else:
                        print("❌ 未找到Export按钮")
                        return False
                else:
                    print("❌ 未找到GPX Track选项")
                    return False
            else:
                print("❌ 未找到Export map file选项")
                return False
        else:
            print("❌ 未找到Download按钮")
            return False
            
    except Exception as e:
        print(f"❌ 处理路线时出错: {e}")
        import traceback
        traceback.print_exc()
        return False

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
        
        if not driver:
            print("❌ 浏览器启动失败")
            return
        
        # 登录
        print("开始登录AllTrails...")
        if not login_alltrails(driver):
            print("登录失败，退出程序")
            return
        
        # 获取浙江路线URL
        print("获取浙江路线列表...")
        trail_urls = get_zhejiang_trail_urls()
        
        if trail_urls:
            print(f"\n📊 找到 {len(trail_urls)} 个浙江路线")
            
            # 下载每个路线的GPX文件
            success_count = 0
            for i, trail_url in enumerate(trail_urls):
                trail_name = trail_url.split('/')[-1].replace('-', ' ').title()
                print(f"\n处理第 {i+1}/{len(trail_urls)} 个路线")
                
                if download_gpx_from_trail(driver, trail_url, trail_name):
                    success_count += 1
                
                # 等待一段时间再处理下一个
                if i < len(trail_urls) - 1:  # 不是最后一个
                    print("等待5秒后处理下一个路线...")
                    time.sleep(5)
            
            print(f"\n📊 成功下载了 {success_count}/{len(trail_urls)} 个GPX文件")
            
        else:
            print("未找到任何浙江路线")
            
    except Exception as e:
        print(f"程序执行出错: {e}")
        import traceback
        traceback.print_exc()
        
    finally:
        if driver:
            print("浏览器保持打开状态，您可以手动检查下载结果")
            print("下载目录:", os.path.abspath(OUTPUT_DIR))
            # driver.quit()  # 注释掉，保持浏览器打开

if __name__ == "__main__":
    main() 