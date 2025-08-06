import SwiftUI

struct CommunityView: View {
    @EnvironmentObject var dataService: DataService
    @State private var selectedTab = 0
    
    var body: some View {
        VStack(spacing: 0) {
            // 分段控制器
            Picker("", selection: $selectedTab) {
                Text("动态").tag(0)
                Text("热门").tag(1)
                Text("附近").tag(2)
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding()
            
            // 内容区域
            TabView(selection: $selectedTab) {
                FeedView()
                    .tag(0)
                
                PopularView()
                    .tag(1)
                
                NearbyView()
                    .tag(2)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
        }
        .navigationTitle("社区")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {}) {
                    Image(systemName: "plus.circle")
                }
            }
        }
    }
}

// MARK: - 动态页面
struct FeedView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(0..<5) { index in
                    ActivityCardView()
                }
            }
            .padding()
        }
    }
}

// MARK: - 热门页面
struct PopularView: View {
    @EnvironmentObject var dataService: DataService
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(dataService.trails.sorted { $0.averageRating > $1.averageRating }) { trail in
                    NavigationLink(destination: TrailDetailView(trail: trail)) {
                        PopularTrailCardView(trail: trail)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding()
        }
    }
}

// MARK: - 附近页面
struct NearbyView: View {
    @EnvironmentObject var dataService: DataService
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(dataService.trails) { trail in
                    NavigationLink(destination: TrailDetailView(trail: trail)) {
                        NearbyTrailCardView(trail: trail)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding()
        }
    }
}

// MARK: - 活动卡片
struct ActivityCardView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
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
                    
                    Text("2小时前")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button(action: {}) {
                    Image(systemName: "ellipsis")
                        .foregroundColor(.secondary)
                }
            }
            
            // 活动内容
            Text("刚刚完成了香山红叶观赏路线，风景真的很美！推荐大家去体验。")
                .font(.body)
            
            // 活动图片
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.green.opacity(0.3))
                .frame(height: 200)
                .overlay(
                    Image(systemName: "mountain.2")
                        .font(.system(size: 40))
                        .foregroundColor(.green)
                )
            
            // 互动按钮
            HStack(spacing: 20) {
                Button(action: {}) {
                    HStack(spacing: 4) {
                        Image(systemName: "heart")
                        Text("点赞")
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
                
                Button(action: {}) {
                    HStack(spacing: 4) {
                        Image(systemName: "square.and.arrow.up")
                        Text("分享")
                    }
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                }
                
                Spacer()
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

// MARK: - 热门路线卡片
struct PopularTrailCardView: View {
    let trail: Trail
    
    var body: some View {
        HStack(spacing: 12) {
            // 路线图片
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.green.opacity(0.3))
                .frame(width: 80, height: 80)
                .overlay(
                    Image(systemName: "mountain.2")
                        .font(.system(size: 30))
                        .foregroundColor(.green)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(trail.name)
                    .font(.headline)
                    .fontWeight(.medium)
                
                Text(trail.locationText)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack {
                    HStack(spacing: 2) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.yellow)
                        Text(String(format: "%.1f", trail.averageRating))
                            .font(.caption)
                    }
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text(trail.difficulty.displayName)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(difficultyColor.opacity(0.2))
                        .foregroundColor(difficultyColor)
                        .cornerRadius(4)
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text(String(format: "%.1f公里", trail.lengthKm))
                        .font(.caption)
                }
            }
            
            Spacer()
            
            VStack {
                Text("🔥")
                    .font(.title2)
                Text("热门")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
    
    private var difficultyColor: Color {
        switch trail.difficulty {
        case .easy: return .green
        case .moderate: return .orange
        case .hard: return .red
        }
    }
}

// MARK: - 附近路线卡片
struct NearbyTrailCardView: View {
    let trail: Trail
    
    var body: some View {
        HStack(spacing: 12) {
            // 路线图片
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.blue.opacity(0.3))
                .frame(width: 80, height: 80)
                .overlay(
                    Image(systemName: "location")
                        .font(.system(size: 30))
                        .foregroundColor(.blue)
                )
            
            VStack(alignment: .leading, spacing: 4) {
                Text(trail.name)
                    .font(.headline)
                    .fontWeight(.medium)
                
                Text(trail.locationText)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack {
                    Text("距离: 2.5公里")
                        .font(.caption)
                        .foregroundColor(.blue)
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text(trail.difficulty.displayName)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(difficultyColor.opacity(0.2))
                        .foregroundColor(difficultyColor)
                        .cornerRadius(4)
                }
            }
            
            Spacer()
            
            VStack {
                Image(systemName: "location.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
                Text("附近")
                    .font(.caption)
                    .foregroundColor(.blue)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
    
    private var difficultyColor: Color {
        switch trail.difficulty {
        case .easy: return .green
        case .moderate: return .orange
        case .hard: return .red
        }
    }
}

struct CommunityView_Previews: PreviewProvider {
    static var previews: some View {
        CommunityView()
            .environmentObject(DataService())
    }
} 