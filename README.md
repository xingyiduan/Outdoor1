# Outdoor1 - 户外徒步应用

一个基于SwiftUI开发的iOS户外徒步应用，对标AllTrails平台，为用户提供全面的户外徒步路线发现和决策功能。

## 🏔️ 项目概述

### 应用描述
发现并决策户外徒步路线 - 为用户提供全面的、时效的、符合用户偏好的户外徒步路线信息及推荐。

### 核心功能
- **路线发现** - 浏览和搜索附近的徒步路线
- **路线筛选** - 按难度、距离、评分等条件筛选
- **路线详情** - 查看详细的路线信息、图片、评论
- **地图导航** - 路线导航和实时定位
- **社区功能** - 用户评价、分享和互动
- **个人收藏** - 保存喜欢的路线和创建个人列表

## 📱 技术栈

- **开发语言**: Swift
- **UI框架**: SwiftUI
- **架构模式**: MVVM (Model-View-ViewModel)
- **地图服务**: MapKit
- **定位服务**: CoreLocation
- **最低支持**: iOS 16.4+

## 🏗️ 项目结构

```
Outdoor1/
├── Models.swift              # 数据模型定义
├── DataService.swift         # 数据服务层
├── ContentView.swift         # 主视图（TabView）
├── ExploreView.swift         # 探索页面
├── TrailDetailView.swift     # 路线详情页面
├── ReviewsView.swift         # 评论页面
├── MapDetailView.swift       # 地图详情页面
├── ProfileView.swift         # 个人资料页面
├── CommunityView.swift       # 社区页面
├── NavigationView.swift      # 导航页面
├── SavedView.swift          # 收藏页面
└── Outdoor1App.swift        # 应用入口
```

## 🎯 核心功能模块

### 1. 探索页面 (ExploreView)
- 路线列表展示
- 搜索功能
- 难度筛选
- 路线卡片展示

### 2. 路线详情 (TrailDetailView)
- 路线图片轮播
- 统计信息展示
- 操作按钮（导航、地图、评论、收藏）
- 路线描述

### 3. 地图导航 (NavigationView)
- MapKit地图集成
- 实时定位
- 路线选择
- 导航控制面板

### 4. 社区功能 (CommunityView)
- 用户动态
- 热门内容
- 附近活动

### 5. 个人中心 (ProfileView)
- 用户资料
- 活动统计
- 徒步日记
- 设置选项

### 6. 收藏管理 (SavedView)
- 收藏路线
- 个人列表
- 创建新列表

## 🚀 快速开始

### 环境要求
- Xcode 15.0+
- iOS 16.4+
- macOS 13.0+

### 安装步骤

1. **克隆仓库**
   ```bash
   git clone https://github.com/yourusername/Outdoor1.git
   cd Outdoor1
   ```

2. **打开项目**
   ```bash
   open Outdoor1.xcodeproj
   ```

3. **选择模拟器**
   - 在Xcode中选择iPhone 14 Pro或其他iOS模拟器

4. **运行应用**
   - 点击Xcode左上角的播放按钮或按 `Cmd + R`

## 📊 数据模型

### 核心实体
- **User** - 用户信息
- **Trail** - 徒步路线
- **Review** - 用户评价
- **Photo** - 路线图片
- **Activity** - 用户活动
- **Tag** - 路线标签
- **List** - 收藏列表

### 枚举类型
- **TrailDifficulty** - 路线难度（简单、中等、困难）
- **PrivacyLevel** - 隐私级别（公开、关注者可见、仅自己可见）

## 🎨 UI设计

应用采用现代化的UI设计，主要特点：
- 清新的绿色主题色调
- 卡片式布局
- 流畅的动画效果
- 直观的图标设计
- 响应式布局

## 🔧 开发状态

- ✅ 基础架构搭建
- ✅ 数据模型定义
- ✅ 主要页面开发
- ✅ 导航功能
- ✅ 地图集成
- 🔄 持续优化中...

## 🤝 贡献指南

欢迎提交Issue和Pull Request来帮助改进这个项目！

### 贡献步骤
1. Fork 这个仓库
2. 创建你的特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交你的更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 打开一个 Pull Request

## 📄 许可证

本项目采用 MIT 许可证 - 查看 [LICENSE](LICENSE) 文件了解详情。

## 📞 联系方式

- 项目链接: [https://github.com/yourusername/Outdoor1](https://github.com/yourusername/Outdoor1)
- 问题反馈: [Issues](https://github.com/yourusername/Outdoor1/issues)

---

**让户外徒步更简单，让探索更有趣！** 🏔️ 