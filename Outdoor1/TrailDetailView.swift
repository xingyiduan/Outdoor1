import SwiftUI
import MapKit

struct TrailDetailView: View {
    let trail: Trail
    @EnvironmentObject var dataService: DataService
    @State private var showingReviews = false
    @State private var showingMap = false
    @State private var currentImageIndex = 0
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // 路线图片轮播
                ImageCarouselView(images: trail.imageURLs ?? [], currentIndex: $currentImageIndex)
                    .frame(height: 300)
                
                VStack(alignment: .leading, spacing: 20) {
                    Group {
                        // 路线标题和评分
                        VStack(alignment: .leading, spacing: 8) {
                            Text(trail.name)
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            HStack {
                                HStack(spacing: 4) {
                                    Image(systemName: "star.fill")
                                        .foregroundColor(.yellow)
                                    Text(String(format: "%.1f", trail.averageRating))
                                        .fontWeight(.medium)
                                }
                                
                                Text("•")
                                    .foregroundColor(.secondary)
                                
                                Text(trail.difficulty.displayName)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(difficultyColor.opacity(0.2))
                                    .foregroundColor(difficultyColor)
                                    .cornerRadius(4)
                                
                                Text("•")
                                    .foregroundColor(.secondary)
                                
                                Text(trail.locationText)
                                    .foregroundColor(.secondary)
                            }
                            .font(.subheadline)
                        }
                        
                        // 路线统计信息
                        TrailStatsView(trail: trail)
                        
                        // 路线难度详情
                        TrailDifficultyCard(trail: trail)
                        
                        // 路线统计图表
                        TrailChartView(trail: trail)
                    }
                    
                    Group {
                        // 路线描述
                        VStack(alignment: .leading, spacing: 8) {
                            Text("路线介绍")
                                .font(.headline)
                            
                            Text(trail.description)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                        
                        // 路线贴士
                        if let tips = trail.tips, !tips.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("徒步贴士")
                                    .font(.headline)
                                
                                VStack(alignment: .leading, spacing: 8) {
                                    ForEach(tips, id: \.self) { tip in
                                        HStack(alignment: .top, spacing: 8) {
                                            Image(systemName: "lightbulb.fill")
                                                .foregroundColor(.yellow)
                                                .font(.system(size: 14))
                                            
                                            Text(tip)
                                                .font(.subheadline)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                        
                        // 最佳游览时间
                        if let bestTime = trail.bestTimeToVisit, !bestTime.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("最佳游览时间")
                                    .font(.headline)
                                
                                HStack {
                                    Image(systemName: "calendar")
                                        .foregroundColor(.green)
                                    Text(bestTime)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        
                        // 天气信息
                        if let weatherInfo = trail.weatherInfo {
                            WeatherInfoView(weatherInfo: weatherInfo)
                        }
                        
                        // 路线安全信息
                        TrailSafetyCard(trail: trail)
                    }
                    
                    Group {
                        // 路线地图预览
                        VStack(alignment: .leading, spacing: 8) {
                            Text("路线地图")
                                .font(.headline)
                            
                            TrailMapPreview(trail: trail)
                                .frame(height: 200)
                                .cornerRadius(12)
                        }
                        
                        // 标签
                        if let tags = trail.tags, !tags.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("特色标签")
                                    .font(.headline)
                                
                                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                                    ForEach(tags, id: \.self) { tag in
                                        Text(tag)
                                            .font(.caption)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(Color.green.opacity(0.1))
                                            .foregroundColor(.green)
                                            .cornerRadius(12)
                                    }
                                }
                            }
                        }
                        
                        // 评价预览
                        ReviewsPreviewView(trail: trail, dataService: dataService, showingReviews: $showingReviews)
                        
                        // 操作按钮
                        ActionButtonsView(trail: trail, showingReviews: $showingReviews, showingMap: $showingMap)
                    }
                }
                .padding()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack {
                    Button(action: {}) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    
                    Button(action: {}) {
                        Image(systemName: "checkmark.circle")
                    }
                    
                    Button(action: {}) {
                        Image(systemName: "bookmark")
                    }
                }
            }
        }
        .sheet(isPresented: $showingReviews) {
            ReviewsView(trail: trail)
                .environmentObject(dataService)
        }
        .sheet(isPresented: $showingMap) {
            MapDetailView(trail: trail)
                .environmentObject(dataService)
        }
        .onAppear {
            // 页面加载时获取路线的评价数据和GPX轨迹信息
            Task {
                await dataService.fetchTrailReviews(trailId: trail.id)
                // 获取GPX轨迹信息
                if let gpxInfo = await dataService.fetchTrailGPXInfo(trailId: trail.id) {
                    print("📍 获取到GPX信息: \(gpxInfo.fileName)")
                    // 如果路线没有轨迹点数据，则下载并解析GPX文件
                    if trail.gpxTrackPoints == nil || trail.gpxTrackPoints?.isEmpty == true {
                        if let trackPoints = await dataService.downloadAndParseGPX(downloadUrl: gpxInfo.downloadUrl) {
                            print("📍 解析到 \(trackPoints.count) 个轨迹点")
                        }
                    }
                }
            }
        }
    }
    
    private var difficultyColor: Color {
        switch trail.difficulty {
        case .easy: return .green
        case .moderate: return .orange
        case .hard: return .red
        }
    }
}

// MARK: - 图片轮播组件
struct ImageCarouselView: View {
    let images: [String]
    @Binding var currentIndex: Int
    
    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $currentIndex) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, imageURL in
                    ZStack {
                        // 使用AsyncImage加载实际图片
                        AsyncImage(url: URL(string: imageURL)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            // 加载中的占位符
                            Rectangle()
                                .fill(Color.green.opacity(0.3))
                                .overlay(
                                    VStack {
                                        ProgressView()
                                            .scaleEffect(1.2)
                                            .progressViewStyle(CircularProgressViewStyle(tint: .green))
                                        Text("正在加载图片...")
                                            .font(.caption)
                                            .foregroundColor(.green)
                                            .padding(.top, 8)
                                    }
                                )
                        }
                        .clipped()
                        
                        // 图片指示器
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                Text("\(index + 1)/\(images.count)")
                                    .font(.caption)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.black.opacity(0.6))
                                    .cornerRadius(8)
                                    .padding(.trailing, 16)
                                    .padding(.bottom, 16)
                            }
                        }
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            
            // 页面指示器
            HStack(spacing: 8) {
                ForEach(0..<images.count, id: \.self) { index in
                    Circle()
                        .fill(index == currentIndex ? Color.white : Color.white.opacity(0.5))
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.bottom, 16)
        }
    }
}

// MARK: - 天气信息组件
struct WeatherInfoView: View {
    let weatherInfo: WeatherInfo
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("天气信息")
                .font(.headline)
            
            VStack(spacing: 12) {
                // 当前天气
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("当前")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(Int(weatherInfo.currentTemperature))°")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(weatherInfo.condition)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("高/低")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(Int(weatherInfo.highTemperature))°/\(Int(weatherInfo.lowTemperature))°")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Text("湿度 \(weatherInfo.humidity)%")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                // 日出日落
                HStack {
                    HStack {
                        Image(systemName: "sunrise")
                            .foregroundColor(.orange)
                        Text("日出 \(weatherInfo.sunrise)")
                            .font(.caption)
                    }
                    
                    Spacer()
                    
                    HStack {
                        Image(systemName: "sunset")
                            .foregroundColor(.orange)
                        Text("日落 \(weatherInfo.sunset)")
                            .font(.caption)
                    }
                }
                
                // 天气预报
                if !weatherInfo.forecast.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("3天预报")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        HStack(spacing: 16) {
                            ForEach(weatherInfo.forecast, id: \.date) { forecast in
                                VStack(spacing: 4) {
                                    Text(forecast.date)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    
                                    Image(systemName: forecast.icon)
                                        .font(.system(size: 20))
                                        .foregroundColor(.blue)
                                    
                                    Text("\(Int(forecast.highTemp))°")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                    
                                    Text("\(Int(forecast.lowTemp))°")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
                
                // 天气警告
                if let warning = weatherInfo.warning {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.orange)
                        Text(warning)
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(8)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }
}

// MARK: - 路线统计信息组件
struct TrailStatsView: View {
    let trail: Trail
    
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
            StatItem(title: "距离", value: String(format: "%.1f公里", trail.lengthKm), icon: "ruler")
            StatItem(title: "爬升", value: "\(trail.elevationGainM)米", icon: "arrow.up")
            StatItem(title: "预计时长", value: formatDuration(trail.estimatedDurationMin), icon: "clock")
            StatItem(title: "路线类型", value: trail.routeType?.displayName ?? "未知", icon: "arrow.clockwise")
        }
        .padding(.vertical, 8)
    }
    
    private func formatDuration(_ minutes: Int) -> String {
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 {
            return "\(hours)小时\(mins)分钟"
        } else {
            return "\(mins)分钟"
        }
    }
}

struct StatItem: View {
    let title: String
    let value: String
    let icon: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(.green)
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Text(value)
                .font(.headline)
                .fontWeight(.medium)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - 评价预览组件
struct ReviewsPreviewView: View {
    let trail: Trail
    let dataService: DataService
    @Binding var showingReviews: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("用户评价")
                    .font(.headline)
                
                Spacer()
                
                Button("查看全部") {
                    showingReviews = true
                }
                .font(.subheadline)
                .foregroundColor(.green)
            }
            
            let reviews = dataService.getReviews(for: trail.id)
            if !reviews.isEmpty {
                ForEach(reviews.prefix(2)) { review in
                    ReviewRowView(review: review)
                }
            } else {
                Text("暂无评价")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.vertical, 8)
            }
        }
    }
}

struct ReviewRowView: View {
    let review: Review
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle()
                    .fill(Color.green.opacity(0.3))
                    .frame(width: 32, height: 32)
                    .overlay(
                        Text(String(review.user?.fullName?.prefix(1) ?? "U"))
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.green)
                    )
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(review.user?.fullName ?? "匿名用户")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    HStack {
                        HStack(spacing: 2) {
                            ForEach(0..<5) { index in
                                Image(systemName: index < review.rating ? "star.fill" : "star")
                                    .font(.system(size: 12))
                                    .foregroundColor(.yellow)
                            }
                        }
                        
                        Text("•")
                            .foregroundColor(.secondary)
                        
                        Text("5天前")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
            }
            
            if let comment = review.comment {
                Text(comment)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - 操作按钮组件
struct ActionButtonsView: View {
    let trail: Trail
    @Binding var showingReviews: Bool
    @Binding var showingMap: Bool
    
    var body: some View {
        VStack(spacing: 12) {
            // 下载按钮
            Button(action: {}) {
                HStack {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.system(size: 20))
                    Text("下载路线")
                        .fontWeight(.medium)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.green)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            
            // 地图按钮
            Button(action: { showingMap = true }) {
                HStack {
                    Image(systemName: "map")
                        .font(.system(size: 20))
                    Text("查看地图")
                        .fontWeight(.medium)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color(.systemGray6))
                .foregroundColor(.primary)
                .cornerRadius(12)
            }
        }
    }
}

// MARK: - 路线地图预览组件
struct TrailMapPreview: View {
    let trail: Trail
    @EnvironmentObject var dataService: DataService
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 39.9042, longitude: 116.4074), // 默认北京坐标
        span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
    )
    @State private var trackPoints: [GPXTrackPoint] = []
    @State private var isLoading = false
    
    var body: some View {
        ZStack {
            // 如果有真实的轨迹数据，显示地图
            if !trackPoints.isEmpty {
                // 计算地图中心点和范围
                let center = calculateMapCenter(from: trackPoints)
                let span = calculateMapSpan(from: trackPoints)
                
                Map(coordinateRegion: .constant(MKCoordinateRegion(center: center, span: span)), annotationItems: [trail]) { trail in
                    MapAnnotation(coordinate: center) {
                        VStack {
                            Image(systemName: "mountain.2.fill")
                                .font(.title2)
                                .foregroundColor(.green)
                                .background(
                                    Circle()
                                        .fill(.white)
                                        .frame(width: 30, height: 30)
                                )
                            Text(trail.name)
                                .font(.caption)
                                .background(Color.white.opacity(0.8))
                                .cornerRadius(4)
                        }
                    }
                }
                .overlay(
                    // 使用Path绘制轨迹线
                    Path { path in
                        guard trackPoints.count > 1 else { return }
                        
                        // 将坐标转换为屏幕坐标
                        let points = trackPoints.map { point in
                            let latRatio = (point.latitude - center.latitude) / span.latitudeDelta
                            let lngRatio = (point.longitude - center.longitude) / span.longitudeDelta
                            
                            let x = (lngRatio + 0.5) * 200  // 200是地图宽度
                            let y = (0.5 - latRatio) * 200   // 200是地图高度
                            
                            return CGPoint(x: x, y: y)
                        }
                        
                        // 绘制轨迹线
                        path.move(to: points[0])
                        for i in 1..<points.count {
                            path.addLine(to: points[i])
                        }
                    }
                    .stroke(Color.green, lineWidth: 3)
                )
                        } else {
                // 没有轨迹数据时显示占位符
                Rectangle()
                    .fill(Color.green.opacity(0.3))
                    .overlay(
                        VStack {
                            if isLoading {
                                ProgressView()
                                    .scaleEffect(1.2)
                                    .progressViewStyle(CircularProgressViewStyle(tint: .green))
                                Text("正在加载轨迹数据...")
                                    .font(.caption)
                                    .foregroundColor(.green)
                                    .padding(.top, 8)
                            } else {
                                Image(systemName: "map")
                                    .font(.system(size: 40))
                                    .foregroundColor(.green)
                                Text("点击查看详细地图")
                                    .font(.caption)
                                    .foregroundColor(.green)
                            }
                        }
                    )
                
                // 路线标记
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Image(systemName: "mountain.2.fill")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding(8)
                            .background(Color.green)
                            .clipShape(Circle())
                            .padding(.trailing, 16)
                            .padding(.bottom, 16)
                    }
                }
            }
        }
        .onAppear {
            // 加载轨迹数据
            loadTrailGPXData()
        }
    }
    
    // 计算地图中心点
    private func calculateMapCenter(from trackPoints: [GPXTrackPoint]) -> CLLocationCoordinate2D {
        guard !trackPoints.isEmpty else {
            return CLLocationCoordinate2D(latitude: 39.9042, longitude: 116.4074)
        }
        
        let avgLat = trackPoints.map { $0.latitude }.reduce(0, +) / Double(trackPoints.count)
        let avgLng = trackPoints.map { $0.longitude }.reduce(0, +) / Double(trackPoints.count)
        
        return CLLocationCoordinate2D(latitude: avgLat, longitude: avgLng)
    }
    
    // 计算地图显示范围
    private func calculateMapSpan(from trackPoints: [GPXTrackPoint]) -> MKCoordinateSpan {
        guard trackPoints.count > 1 else {
            return MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
        }
        
        let lats = trackPoints.map { $0.latitude }
        let lngs = trackPoints.map { $0.longitude }
        
        let latDelta = (lats.max()! - lats.min()!) * 1.2 // 增加20%边距
        let lngDelta = (lngs.max()! - lngs.min()!) * 1.2
        
        return MKCoordinateSpan(
            latitudeDelta: max(latDelta, 0.01), // 最小0.01度
            longitudeDelta: max(lngDelta, 0.01)
        )
    }
    
    // 加载轨迹数据
    private func loadTrailGPXData() {
        guard !isLoading else { return }
        isLoading = true
        
        print("🚀 开始加载轨迹数据，路线ID: \(trail.id)")
        
        Task {
            // 获取GPX轨迹信息
            if let gpxInfo = await dataService.fetchTrailGPXInfo(trailId: trail.id) {
                print("📍 获取到GPX信息: \(gpxInfo.fileName)")
                print("📍 下载URL: \(gpxInfo.downloadUrl)")
                
                // 下载并解析GPX文件
                if let points = await dataService.downloadAndParseGPX(downloadUrl: gpxInfo.downloadUrl) {
                    print("📍 解析到 \(points.count) 个轨迹点")
                    print("📍 第一个点坐标: \(points.first?.coordinate.latitude ?? 0), \(points.first?.coordinate.longitude ?? 0)")
                    
                    await MainActor.run {
                        self.trackPoints = points
                        print("📍 轨迹点已更新到UI，当前数量: \(self.trackPoints.count)")
                        
                        // 更新地图区域
                        let center = calculateMapCenter(from: points)
                        let span = calculateMapSpan(from: points)
                        self.region = MKCoordinateRegion(center: center, span: span)
                        print("📍 地图区域已更新: 中心(\(center.latitude), \(center.longitude)), 范围(\(span.latitudeDelta), \(span.longitudeDelta))")
                    }
                } else {
                    print("❌ 下载或解析GPX文件失败")
                }
            } else {
                print("❌ 获取GPX信息失败")
            }
            
            await MainActor.run {
                self.isLoading = false
                print("📍 加载完成，当前轨迹点数量: \(self.trackPoints.count)")
            }
        }
    }
}

// MARK: - 路线难度详情卡片
struct TrailDifficultyCard: View {
    let trail: Trail
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("难度详情")
                .font(.title2)
                .fontWeight(.bold)
                .padding(.bottom, 4)
            
            VStack(spacing: 20) {
                // 难度等级说明
                HStack(alignment: .top, spacing: 16) {
                    Image(systemName: difficultyIcon)
                        .font(.title)
                        .foregroundColor(difficultyColor)
                        .frame(width: 32, height: 32)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Text(trail.difficulty.displayName)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(difficultyColor)
                        
                        Text(difficultyDescription)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .lineSpacing(2)
                    }
                    
                    Spacer()
                }
                
                // 适合人群
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.blue)
                            .frame(width: 20, height: 20)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("适合人群")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            
                            Text(suitablePeople)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .lineSpacing(2)
                        }
                    }
                }
                
                // 装备建议
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "backpack.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.orange)
                            .frame(width: 20, height: 20)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("装备建议")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            
                            Text(equipmentSuggestion)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .lineSpacing(2)
                        }
                    }
                }
                
                // 注意事项
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.red)
                            .frame(width: 20, height: 20)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("注意事项")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            
                            Text(importantNotes)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .lineSpacing(2)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
            .background(Color(.systemGray6))
            .cornerRadius(16)
        }
    }
    
    private var difficultyIcon: String {
        switch trail.difficulty {
        case .easy: return "figure.walk"
        case .moderate: return "figure.hiking"
        case .hard: return "figure.climbing"
        }
    }
    
    private var difficultyDescription: String {
        switch trail.difficulty {
        case .easy:
            return "适合初学者，地形平缓，坡度较小"
        case .moderate:
            return "需要一定体力，有中等坡度变化"
        case .hard:
            return "挑战性较高，需要良好体力和经验"
        }
    }
    
    private var suitablePeople: String {
        switch trail.difficulty {
        case .easy:
            return "适合所有年龄段，包括儿童和老年人"
        case .moderate:
            return "适合有基本徒步经验的成年人"
        case .hard:
            return "适合有丰富徒步经验的户外爱好者"
        }
    }
    
    private var equipmentSuggestion: String {
        switch trail.difficulty {
        case .easy:
            return "舒适的运动鞋，轻便背包，水和简单零食"
        case .moderate:
            return "徒步鞋，登山杖，充足的水和食物，简单急救包"
        case .hard:
            return "专业徒步鞋，登山杖，充足的水和食物，急救包，地图设备"
        }
    }
    
    private var importantNotes: String {
        switch trail.difficulty {
        case .easy:
            return "注意天气变化，携带足够的水，保持体力"
        case .moderate:
            return "提前了解路线，注意体力分配，携带必要装备"
        case .hard:
            return "建议结伴而行，充分准备，注意安全，考虑天气条件"
        }
    }
    
    private var difficultyColor: Color {
        switch trail.difficulty {
        case .easy: return .green
        case .moderate: return .orange
        case .hard: return .red
        }
    }
}

// MARK: - 路线安全信息卡片
struct TrailSafetyCard: View {
    let trail: Trail
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("安全信息")
                .font(.title2)
                .fontWeight(.bold)
                .padding(.bottom, 4)
            
            VStack(spacing: 20) {
                // 安全等级
                HStack(alignment: .top, spacing: 16) {
                    Image(systemName: "shield.fill")
                        .font(.title)
                        .foregroundColor(safetyColor)
                        .frame(width: 32, height: 32)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        Text(safetyLevel)
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundColor(safetyColor)
                        
                        Text(safetyDescription)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .lineSpacing(2)
                    }
                    
                    Spacer()
                }
                
                // 紧急联系
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "phone.circle.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.red)
                            .frame(width: 20, height: 20)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("紧急联系")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            
                            VStack(spacing: 10) {
                                HStack(spacing: 12) {
                                    Image(systemName: "phone.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.red)
                                        .frame(width: 16, height: 16)
                                    Text("救援电话: 110")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                
                                HStack(spacing: 12) {
                                    Image(systemName: "phone.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.red)
                                        .frame(width: 16, height: 16)
                                    Text("急救电话: 120")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                
                                HStack(spacing: 12) {
                                    Image(systemName: "phone.fill")
                                        .font(.system(size: 14))
                                        .foregroundColor(.red)
                                        .frame(width: 16, height: 16)
                                    Text("消防电话: 119")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
                
                // 安全提醒
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.orange)
                            .frame(width: 20, height: 20)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("安全提醒")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                SafetyTipRow(icon: "exclamationmark.triangle.fill", text: "徒步前查看天气预报")
                                SafetyTipRow(icon: "person.2.fill", text: "建议结伴而行，不要单独行动")
                                SafetyTipRow(icon: "clock.fill", text: "合理安排时间，避免天黑后徒步")
                                SafetyTipRow(icon: "location.fill", text: "保持手机信号畅通，告知家人行程")
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 24)
            .background(Color(.systemGray6))
            .cornerRadius(16)
        }
    }
    
    private var safetyLevel: String {
        switch trail.difficulty {
        case .easy: return "安全"
        case .moderate: return "中等"
        case .hard: return "需谨慎"
        }
    }
    
    private var safetyColor: Color {
        switch trail.difficulty {
        case .easy: return .green
        case .moderate: return .orange
        case .hard: return .red
        }
    }
    
    private var safetyDescription: String {
        switch trail.difficulty {
        case .easy: return "路线相对安全，适合初学者"
        case .moderate: return "需要注意安全，建议有经验者陪同"
        case .hard: return "路线具有挑战性，需要充分准备"
        }
    }
}

struct SafetyTipRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundColor(.orange)
                .frame(width: 16, height: 16)
            
            Text(text)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineSpacing(1)
        }
    }
}

// MARK: - 路线统计图表组件
struct TrailChartView: View {
    let trail: Trail
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("路线统计")
                .font(.headline)
            
            VStack(spacing: 16) {
                // 海拔变化图
                VStack(alignment: .leading, spacing: 8) {
                    Text("海拔变化")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.green.opacity(0.1))
                            .frame(height: 120)
                        
                        // 简化的海拔变化图
                        Path { path in
                            let width = UIScreen.main.bounds.width - 80
                            let height: CGFloat = 100
                            let startX: CGFloat = 20
                            let startY = height - 20
                            
                            path.move(to: CGPoint(x: startX, y: startY))
                            
                            // 模拟海拔变化曲线
                            let points = [
                                CGPoint(x: startX + width * 0.2, y: startY - 30),
                                CGPoint(x: startX + width * 0.4, y: startY - 60),
                                CGPoint(x: startX + width * 0.6, y: startY - 40),
                                CGPoint(x: startX + width * 0.8, y: startY - 70),
                                CGPoint(x: startX + width, y: startY - 20)
                            ]
                            
                            for point in points {
                                path.addLine(to: point)
                            }
                        }
                        .stroke(Color.green, lineWidth: 3)
                        
                        // 起点和终点标记
                        VStack {
                            HStack {
                                Text("起点")
                                    .font(.caption2)
                                    .foregroundColor(.green)
                                Spacer()
                                Text("终点")
                                    .font(.caption2)
                                    .foregroundColor(.green)
                            }
                            .padding(.horizontal, 20)
                            
                            Spacer()
                            
                            HStack {
                                Text("0m")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("\(trail.elevationGainM)m")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 20)
                        }
                    }
                }
                
                // 距离分布
                HStack(spacing: 20) {
                    ChartItem(title: "总距离", value: "\(String(format: "%.1f", trail.lengthKm))km", icon: "ruler", color: .blue)
                    ChartItem(title: "爬升", value: "\(trail.elevationGainM)m", icon: "arrow.up", color: .orange)
                    ChartItem(title: "预计时长", value: formatDuration(trail.estimatedDurationMin), icon: "clock", color: .green)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(12)
        }
    }
    
    private func formatDuration(_ minutes: Int) -> String {
        let hours = minutes / 60
        let mins = minutes % 60
        if hours > 0 {
            return "\(hours)h\(mins)m"
        } else {
            return "\(mins)m"
        }
    }
}

struct ChartItem: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct TrailDetailView_Previews: PreviewProvider {
    static var previews: some View {
        TrailDetailView(trail: Trail(
            name: "香山红叶观赏路线",
            description: "这是一条经典的香山红叶观赏路线，沿途可以欣赏到美丽的红叶景观。",
            locationText: "北京市海淀区香山公园",
            lengthKm: 3.2,
            elevationGainM: 150,
            estimatedDurationMin: 90,
            difficulty: .easy,
            averageRating: 4.5,
            ratingCount: 128,
            imageURLs: ["trail1_image1", "trail1_image2", "trail1_image3"],
            tags: ["红叶", "适合初学者", "观景台"],
            routeType: .loop,
            tips: ["建议秋季前往观赏红叶", "周末人流量较大，建议错峰出行"],
            bestTimeToVisit: "10月中旬至11月中旬"
        ))
        .environmentObject(DataService())
    }
} 