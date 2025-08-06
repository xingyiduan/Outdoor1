import SwiftUI

struct TrailDetailView: View {
    let trail: Trail
    @EnvironmentObject var dataService: DataService
    @State private var showingReviews = false
    @State private var showingMap = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // 路线图片
                ZStack(alignment: .bottomTrailing) {
                    Rectangle()
                        .fill(Color.green.opacity(0.3))
                        .frame(height: 250)
                        .overlay(
                            Image(systemName: "mountain.2")
                                .font(.system(size: 60))
                                .foregroundColor(.green)
                        )
                    
                    // 播放按钮
                    Button(action: {}) {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.white)
                            .background(Color.black.opacity(0.3))
                            .clipShape(Circle())
                    }
                    .padding(16)
                }
                
                VStack(alignment: .leading, spacing: 16) {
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
                    
                    // 路线描述
                    VStack(alignment: .leading, spacing: 8) {
                        Text("路线介绍")
                            .font(.headline)
                        
                        Text(trail.description)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    
                    // 标签
                    if !trail.tags.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("特色标签")
                                .font(.headline)
                            
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                                ForEach(trail.tags, id: \.self) { tag in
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
                    ReviewsPreviewView(trail: trail, dataService: dataService)
                    
                    // 操作按钮
                    ActionButtonsView(trail: trail, showingReviews: $showingReviews, showingMap: $showingMap)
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
    }
    
    private var difficultyColor: Color {
        switch trail.difficulty {
        case .easy: return .green
        case .moderate: return .orange
        case .hard: return .red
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
            StatItem(title: "路线类型", value: "环形", icon: "arrow.clockwise")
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
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("用户评价")
                    .font(.headline)
                
                Spacer()
                
                Button("查看全部") {
                    // 这里会触发显示评价页面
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
            ratingCount: 128
        ))
        .environmentObject(DataService())
    }
} 