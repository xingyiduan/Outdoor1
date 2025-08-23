import SwiftUI

struct CommunityView: View {
    @EnvironmentObject var dataService: DataService
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(0..<5) { index in
                    ActivityCardView()
                }
            }
            .padding()
        }
        .navigationTitle("社区")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - 活动卡片
struct ActivityCardView: View {
    @State private var currentImageIndex = 0
    @State private var showingActivityDetail = false
    
    // Mock图片数据 - 徒步活动相关图片
    let mockImages = [
        "mountain.2.fill",      // 山景
        "leaf.fill",            // 红叶
        "camera.fill",          // 相机
        "map.fill",             // 地图
        "figure.walk"           // 徒步者
    ]
    
    // Mock活动数据
    let mockActivity = Activity(
        id: UUID(),
        userId: UUID(),
        trailId: "mock_trail_1",  // 修复：改为String类型
        recordedPath: [
            Coordinate(latitude: 39.9, longitude: 116.3),
            Coordinate(latitude: 39.91, longitude: 116.31)
        ],
        startTime: Date(),
        endTime: Date().addingTimeInterval(3600),
        durationSeconds: 3600,
        distanceKm: 5.23,
        elevationGainM: 1591,
        notes: "今天天气很好，红叶很美！",
        privacyLevel: .public,
        createdAt: Date()
    )
    
    let mockUser = User(
        username: "zhangsan",
        fullName: "张三",
        bio: "热爱徒步的户外爱好者",
        location: "北京"
    )
    
    let mockTrail = Trail(
        id: "1",
        name: "香山红叶观赏路线",
        description: "香山公园内著名的红叶观赏路线，秋季景色绝佳。",
        locationText: "北京市海淀区香山公园",
        lengthKm: 5.23,
        elevationGainM: 1591,
        estimatedDurationMin: 238,
        difficulty: .moderate,
        averageRating: 4.8,
        ratingCount: 156
    )
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // 用户信息
            HStack {
                Circle()
                    .fill(Color.green.opacity(0.3))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Text("张")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.green)
                    )
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("张三")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Text("Jul 23")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button(action: {}) {
                    Text("关注")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.blue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(16)
                }
                
                Button(action: {}) {
                    Image(systemName: "ellipsis")
                        .foregroundColor(.secondary)
                }
            }
            
            // 徒步活动图片轮播
            ZStack(alignment: .topTrailing) {
                // 图片轮播区域
                TabView(selection: $currentImageIndex) {
                    ForEach(0..<mockImages.count, id: \.self) { index in
                        ZStack {
                            // 图片背景 - 使用不同的颜色模拟不同的图片
                            RoundedRectangle(cornerRadius: 12)
                                .fill(getImageBackgroundColor(for: index))
                                .frame(height: 240)
                            
                            // 图片内容 - 使用不同的图标模拟不同的图片
                            VStack(spacing: 8) {
                                Image(systemName: mockImages[index])
                                    .font(.system(size: 50))
                                    .foregroundColor(.white)
                                
                                Text(getImageDescription(for: index))
                                    .font(.caption)
                                    .foregroundColor(.white)
                                    .fontWeight(.medium)
                            }
                        }
                        .tag(index)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .frame(height: 240)
                .onChange(of: currentImageIndex) { _ in
                    // 图片切换时的处理
                }
                
                // 分页指示器
                HStack(spacing: 6) {
                    ForEach(0..<mockImages.count, id: \.self) { index in
                        Circle()
                            .fill(currentImageIndex == index ? Color.white : Color.white.opacity(0.5))
                            .frame(width: 6, height: 6)
                    }
                }
                .padding(.top, 16)
                .padding(.trailing, 16)
                
                // Recap按钮
                Button(action: {}) {
                    HStack(spacing: 4) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 12))
                        Text("Recap")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white)
                    .cornerRadius(16)
                }
                .padding(12)
            }
            
            // 图片计数器
            HStack {
                Text("\(currentImageIndex + 1)/\(mockImages.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
            }
            .padding(.horizontal, 4)
            
            // 路线信息
            VStack(alignment: .leading, spacing: 8) {
                Text("香山红叶观赏路线")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                HStack {
                    Text("香山")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text("红叶观赏区")
                        .font(.subheadline)
                        .foregroundColor(.blue)
                        .underline()
                }
            }
            
            // 徒步统计
            HStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("距离")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("5.23 km")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("爬升")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("1591 m")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("时长")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("3h 58m")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                
                Spacer()
                
                Button(action: {}) {
                    Image(systemName: "chevron.down")
                        .foregroundColor(.secondary)
                }
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(Color(.systemGray6))
            .cornerRadius(8)
            
            // 评分
            HStack {
                HStack(spacing: 2) {
                    ForEach(0..<5) { index in
                        Image(systemName: "star.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.yellow)
                    }
                }
                
                Spacer()
            }
            
            // 互动按钮
            HStack(spacing: 20) {
                Button(action: {}) {
                    HStack(spacing: 4) {
                        Image(systemName: "heart")
                        Text("1 点赞")
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                }
                
                Button(action: {}) {
                    HStack(spacing: 4) {
                        Image(systemName: "message")
                        Text("评论")
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                }
                
                Spacer()
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
        .onTapGesture {
            showingActivityDetail = true
        }
        .sheet(isPresented: $showingActivityDetail) {
            NavigationView {
                ActivityDetailView(
                    activity: mockActivity,
                    user: mockUser,
                    trail: mockTrail
                )
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                .opacity(showingActivityDetail ? 0.5 : 0)
        )
        .scaleEffect(showingActivityDetail ? 0.98 : 1.0)
        .animation(.easeInOut(duration: 0.1), value: showingActivityDetail)
    }
    
    // 获取图片背景颜色
    private func getImageBackgroundColor(for index: Int) -> Color {
        let colors: [Color] = [
            .green.opacity(0.8),      // 山景 - 绿色
            .orange.opacity(0.8),     // 红叶 - 橙色
            .blue.opacity(0.8),       // 相机 - 蓝色
            .purple.opacity(0.8),     // 地图 - 紫色
            .teal.opacity(0.8)        // 徒步者 - 青色
        ]
        return colors[index % colors.count]
    }
    
    // 获取图片描述
    private func getImageDescription(for index: Int) -> String {
        let descriptions = [
            "山景风光",
            "红叶美景",
            "徒步记录",
            "路线地图",
            "徒步体验"
        ]
        return descriptions[index % descriptions.count]
    }
}

struct CommunityView_Previews: PreviewProvider {
    static var previews: some View {
        CommunityView()
            .environmentObject(DataService())
    }
} 