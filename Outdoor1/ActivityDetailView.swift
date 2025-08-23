import SwiftUI
import MapKit

struct ActivityDetailView: View {
    let activity: Activity
    let user: User
    let trail: Trail?
    
    @State private var selectedImageIndex = 0
    @State private var region: MKCoordinateRegion
    @State private var showingMap = false
    
    // Mock图片数据
    let mockPhotos = [
        "https://example.com/photo1.jpg",
        "https://example.com/photo2.jpg",
        "https://example.com/photo3.jpg"
    ]
    
    // Mock评价数据
    let mockReviews = [
        Review(
            id: UUID(),
            trailId: "mock_trail_1",  // 修复：改为String类型
            userId: UUID(),
            rating: 5,
            comment: "景色非常美，路线规划得很好，强烈推荐！",
            activityDate: Date(),
            createdAt: Date(),
            user: User(username: "user1", fullName: "李四"),
            extractedTags: ["风景优美", "路线清晰"]
        ),
        Review(
            id: UUID(),
            trailId: "mock_trail_2",  // 修复：改为String类型
            userId: UUID(),
            rating: 4,
            comment: "整体不错，就是有些路段比较陡峭，需要注意安全。",
            activityDate: Date(),
            createdAt: Date(),
            user: User(username: "user2", fullName: "王五"),
            extractedTags: ["有挑战性", "安全提醒"]
        )
    ]
    
    init(activity: Activity, user: User, trail: Trail? = nil) {
        self.activity = activity
        self.user = user
        self.trail = trail
        
        // 初始化地图区域
        if let firstCoordinate = activity.recordedPath.first {
            self._region = State(initialValue: MKCoordinateRegion(
                center: CLLocationCoordinate2D(
                    latitude: firstCoordinate.latitude,
                    longitude: firstCoordinate.longitude
                ),
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            ))
        } else {
            self._region = State(initialValue: MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 39.9, longitude: 116.3),
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            ))
        }
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // 用户信息
                userHeaderSection
                
                // 活动图片轮播
                imageCarouselSection
                
                // 活动统计
                activityStatsSection
                
                // 路线信息
                trailInfoSection
                
                // 路线轨迹地图
                routeMapSection
                
                // 用户评价
                reviewsSection
                
                // 相关照片
                photosSection
                
                // 活动笔记
                if let notes = activity.notes, !notes.isEmpty {
                    notesSection
                }
            }
            .padding()
        }
        .navigationTitle("活动详情")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showingMap) {
            NavigationView {
                Map(coordinateRegion: $region, annotationItems: createMapAnnotations()) { annotation in
                    MapMarker(coordinate: annotation.coordinate, tint: .red)
                }
                .navigationTitle("路线轨迹")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("完成") {
                            showingMap = false
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - 用户信息头部
    private var userHeaderSection: some View {
        HStack {
            Circle()
                .fill(Color.green.opacity(0.3))
                .frame(width: 50, height: 50)
                .overlay(
                    Text(String(user.fullName?.prefix(1) ?? user.username.prefix(1)))
                        .font(.title2)
                        .fontWeight(.semibold)
                        .foregroundColor(.green)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(user.fullName ?? user.username)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text(formatDate(activity.startTime))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                if let location = user.location {
                    Text(location)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Button("关注") {}
                .font(.subheadline)
                .foregroundColor(.blue)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(20)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    // MARK: - 活动图片轮播
    private var imageCarouselSection: some View {
        VStack(spacing: 0) {
            TabView(selection: $selectedImageIndex) {
                ForEach(0..<mockPhotos.count, id: \.self) { index in
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(getImageBackgroundColor(for: index))
                            .frame(height: 250)
                        
                        VStack(spacing: 8) {
                            Image(systemName: getImageIcon(for: index))
                                .font(.system(size: 50))
                                .foregroundColor(.white)
                            
                            Text(getImageDescription(for: index))
                                .font(.title3)
                                .foregroundColor(.white)
                                .fontWeight(.medium)
                        }
                    }
                    .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            .frame(height: 250)
            
            // 分页指示器
            HStack(spacing: 6) {
                ForEach(0..<mockPhotos.count, id: \.self) { index in
                    Circle()
                        .fill(selectedImageIndex == index ? Color.blue : Color.gray.opacity(0.3))
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.top, 12)
        }
    }
    
    // MARK: - 活动统计
    private var activityStatsSection: some View {
        VStack(spacing: 16) {
            Text("活动统计")
                .font(.headline)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 20) {
                StatItemView(icon: "ruler", title: "距离", value: String(format: "%.2f km", activity.distanceKm))
                StatItemView(icon: "mountain.2", title: "爬升", value: "\(activity.elevationGainM) m")
                StatItemView(icon: "clock", title: "时长", value: formatDuration(activity.durationSeconds))
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    // MARK: - 路线信息
    private var trailInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let trail = trail {
                Text(trail.name)
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text(trail.description)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .lineLimit(3)
                
                HStack {
                    Image(systemName: "location.fill")
                        .foregroundColor(.blue)
                    Text(trail.locationText)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                
                // 路线评分
                HStack {
                    HStack(spacing: 2) {
                        ForEach(0..<5) { index in
                            Image(systemName: index < Int(trail.averageRating) ? "star.fill" : "star")
                                .foregroundColor(.yellow)
                                .font(.caption)
                        }
                    }
                    
                    Text("(\(trail.ratingCount)条评价)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                }
            } else {
                Text("自由探索路线")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("这是一次自由探索的徒步活动，没有固定的路线规划。")
                    .font(.body)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    // MARK: - 路线轨迹地图
    private var routeMapSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("路线轨迹")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Button("查看大图") {
                    showingMap = true
                }
                .font(.subheadline)
                .foregroundColor(.blue)
            }
            
            if !activity.recordedPath.isEmpty {
                Map(coordinateRegion: $region, annotationItems: createMapAnnotations()) { annotation in
                    MapMarker(coordinate: annotation.coordinate, tint: .red)
                }
                .frame(height: 200)
                .cornerRadius(12)
                .onTapGesture {
                    showingMap = true
                }
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: 200)
                    .overlay(
                        VStack(spacing: 8) {
                            Image(systemName: "map")
                                .font(.largeTitle)
                                .foregroundColor(.gray)
                            
                            Text("暂无轨迹数据")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    )
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    // MARK: - 用户评价
    private var reviewsSection: some View {
        VStack(spacing: 16) {
            HStack {
                Text("用户评价")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("(\(mockReviews.count)条)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if !mockReviews.isEmpty {
                ForEach(mockReviews.prefix(3)) { review in
                    ReviewRowView(review: review)
                }
                
                if mockReviews.count > 3 {
                    Button("查看全部评价") {
                        // 跳转到评价列表页面
                    }
                    .font(.subheadline)
                    .foregroundColor(.blue)
                }
            } else {
                Text("暂无评价")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    // MARK: - 相关照片
    private var photosSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("相关照片")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                ForEach(0..<min(mockPhotos.count, 6), id: \.self) { index in
                    ZStack {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(getImageBackgroundColor(for: index))
                            .frame(height: 100)
                        
                        Image(systemName: getImageIcon(for: index))
                            .font(.title2)
                            .foregroundColor(.white)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    // MARK: - 活动笔记
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("活动笔记")
                .font(.headline)
                .fontWeight(.semibold)
            
            Text(activity.notes ?? "")
                .font(.body)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    // MARK: - 辅助方法
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
    
    private func formatDuration(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
    
    private func getImageBackgroundColor(for index: Int) -> Color {
        let colors: [Color] = [
            .green.opacity(0.8),
            .orange.opacity(0.8),
            .blue.opacity(0.8)
        ]
        return colors[index % colors.count]
    }
    
    private func getImageIcon(for index: Int) -> String {
        let icons = ["mountain.2.fill", "leaf.fill", "camera.fill"]
        return icons[index % icons.count]
    }
    
    private func getImageDescription(for index: Int) -> String {
        let descriptions = ["山景风光", "红叶美景", "徒步记录"]
        return descriptions[index % descriptions.count]
    }
    
    private func createMapAnnotations() -> [CustomMapAnnotation] {
        var annotations: [CustomMapAnnotation] = []
        
        if let startCoordinate = activity.recordedPath.first {
            annotations.append(CustomMapAnnotation(
                id: "start",
                coordinate: CLLocationCoordinate2D(
                    latitude: startCoordinate.latitude,
                    longitude: startCoordinate.longitude
                )
            ))
        }
        
        if let endCoordinate = activity.recordedPath.last {
            annotations.append(CustomMapAnnotation(
                id: "end",
                coordinate: CLLocationCoordinate2D(
                    latitude: endCoordinate.latitude,
                    longitude: endCoordinate.longitude
                )
            ))
        }
        
        return annotations
    }
}

// MARK: - 统计项视图
struct StatItemView: View {
    let icon: String
    let title: String
    let value: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
            
            VStack(spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 地图标注
struct CustomMapAnnotation: Identifiable {
    let id: String
    let coordinate: CLLocationCoordinate2D
} 
