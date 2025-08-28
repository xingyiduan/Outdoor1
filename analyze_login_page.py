import os
import time
from selenium import webdriver
from selenium.webdriver.chrome.options import Options
from selenium.webdriver.chrome.service import Service
from selenium.webdriver.common.by import By
from webdriver_manager.chrome import ChromeDriverManager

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
    
    try:
        service = Service(ChromeDriverManager().install())
        driver = webdriver.Chrome(service=service, options=chrome_options)
        
        # 设置页面加载超时
        driver.set_page_load_timeout(60)
        driver.implicitly_wait(20)
        
        print("✅ Chrome浏览器启动成功")
        return driver
        
    except Exception as e:
        print(f"❌ 启动Chrome浏览器失败: {e}")
        return None

def analyze_login_page(driver):
    """分析登录页面的结构"""
    print("正在访问AllTrails登录页面...")
    
    try:
        driver.get("https://www.alltrails.com/login")
        print("页面加载中，请稍候...")
        time.sleep(10)
        
        print(f"当前页面标题: {driver.title}")
        print(f"当前页面URL: {driver.current_url}")
        
        # 保存页面源码
        page_source = driver.page_source
        with open("login_page_debug.html", "w", encoding="utf-8") as f:
            f.write(page_source)
        print("已保存登录页面源码到: login_page_debug.html")
        
        # 分析页面结构
        print("\n=== 页面结构分析 ===")
        
        # 查找所有input元素
        inputs = driver.find_elements(By.TAG_NAME, "input")
        print(f"\n找到 {len(inputs)} 个input元素:")
        for i, input_elem in enumerate(inputs):
            input_type = input_elem.get_attribute("type")
            input_name = input_elem.get_attribute("name")
            input_id = input_elem.get_attribute("id")
            input_class = input_elem.get_attribute("class")
            input_placeholder = input_elem.get_attribute("placeholder")
            
            print(f"  Input {i+1}:")
            print(f"    Type: {input_type}")
            print(f"    Name: {input_name}")
            print(f"    ID: {input_id}")
            print(f"    Class: {input_class}")
            print(f"    Placeholder: {input_placeholder}")
            print()
        
        # 查找所有button元素
        buttons = driver.find_elements(By.TAG_NAME, "button")
        print(f"\n找到 {len(buttons)} 个button元素:")
        for i, button in enumerate(buttons):
            button_text = button.text
            button_type = button.get_attribute("type")
            button_class = button.get_attribute("class")
            
            print(f"  Button {i+1}:")
            print(f"    Text: {button_text}")
            print(f"    Type: {button_type}")
            print(f"    Class: {button_class}")
            print()
        
        # 查找所有包含"email"、"password"、"login"、"sign"等关键词的元素
        print("\n=== 关键词搜索 ===")
        keywords = ["email", "password", "login", "sign", "submit", "user", "pass"]
        
        for keyword in keywords:
            try:
                elements = driver.find_elements(By.XPATH, f"//*[contains(translate(text(), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), '{keyword}')]")
                if elements:
                    print(f"\n包含 '{keyword}' 的元素:")
                    for elem in elements[:5]:  # 只显示前5个
                        tag_name = elem.tag_name
                        text = elem.text[:100] if elem.text else "无文本"
                        print(f"  {tag_name}: {text}")
            except:
                pass
        
        # 尝试查找登录表单
        print("\n=== 查找登录表单 ===")
        try:
            forms = driver.find_elements(By.TAG_NAME, "form")
            print(f"找到 {len(forms)} 个form元素:")
            for i, form in enumerate(forms):
                form_action = form.get_attribute("action")
                form_method = form.get_attribute("method")
                form_class = form.get_attribute("class")
                print(f"  Form {i+1}: action={form_action}, method={form_method}, class={form_class}")
        except:
            print("未找到form元素")
        
        return True
        
    except Exception as e:
        print(f"分析页面时出错: {e}")
        import traceback
        traceback.print_exc()
        return False

def main():
    """主函数"""
    driver = None
    try:
        driver = setup_driver()
        
        if not driver:
            print("❌ 浏览器启动失败")
            return
        
        # 分析登录页面
        analyze_login_page(driver)
        
    except Exception as e:
        print(f"程序执行出错: {e}")
        import traceback
        traceback.print_exc()
        
    finally:
        if driver:
            print("浏览器保持打开状态，您可以手动检查页面")
            # driver.quit()  # 注释掉，保持浏览器打开

if __name__ == "__main__":
    main() 