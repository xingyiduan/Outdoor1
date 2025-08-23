import SwiftUI

struct ReviewsView: View {
    let trail: Trail
    @EnvironmentObject var dataService: DataService
    @State private var searchText = ""
    @Environment(\.presentationMode) var presentationMode
    
    var filteredReviews: [Review] {
        let reviews = dataService.getReviews(for: trail.id)
        guard !searchText.isEmpty else { return reviews }
        return reviews.filter { review in
            review.comment?.localizedCaseInsensitiveContains(searchText) == true ||
            review.user?.fullName?.localizedCaseInsensitiveContains(searchText) == true
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // 搜索栏
            SearchBar(text: $searchText)
                .padding(.horizontal)
                .padding(.top, 8)
            
            // 评价统计
            ReviewsSummaryView(trail: trail, dataService: dataService)
                .padding(.horizontal)
                .padding(.top, 16)
            
            // 评价列表
            ScrollView {
                if dataService.isReviewsLoading {
                    // 加载状态
                    VStack(spacing: 16) {
                        ProgressView("正在加载评价...")
                            .padding()
                        
                        Text("正在从服务器获取最新评价数据")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.top, 50)
                } else if filteredReviews.isEmpty {
                    // 空状态
                    VStack(spacing: 16) {
                        Image(systemName: "message")
                            .font(.system(size: 50))
                            .foregroundColor(.secondary)
                        
                        Text("暂无评价")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text("成为第一个评价这条路线的人吧！")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.top, 50)
                } else {
                    // 评价列表
                    LazyVStack(spacing: 16) {
                        ForEach(filteredReviews) { review in
                            ReviewDetailView(review: review)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 16)
                }
            }
        }
        .navigationTitle("路线评价")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("关闭") {
                    presentationMode.wrappedValue.dismiss()
                }
            }
        }
        .onAppear {
            // 页面加载时获取路线的评价数据
            Task {
                await dataService.fetchTrailReviews(trailId: trail.id)
            }
        }
    }
}

// MARK: - 评价统计组件
struct ReviewsSummaryView: View {
    let trail: Trail
    let dataService: DataService
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(format: "%.1f", trail.averageRating))
                        .font(.title)
                        .fontWeight(.bold)
                    
                    HStack(spacing: 2) {
                        ForEach(0..<5) { index in
                            Image(systemName: index < Int(trail.averageRating) ? "star.fill" : "star")
                                .font(.system(size: 16))
                                .foregroundColor(.yellow)
                        }
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(trail.ratingCount)条评价")
                        .font(.headline)
                    
                    Text("基于真实用户评价")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // 评分分布
            RatingDistributionView(trail: trail, dataService: dataService)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct RatingDistributionView: View {
    let trail: Trail
    let dataService: DataService
    
    var body: some View {
        VStack(spacing: 8) {
            ForEach((1...5).reversed(), id: \.self) { rating in
                HStack {
                    Text("\(rating)")
                        .font(.caption)
                        .frame(width: 20)
                    
                    Rectangle()
                        .fill(Color.yellow.opacity(0.3))
                        .frame(height: 8)
                        .overlay(
                            Rectangle()
                                .fill(Color.yellow)
                                .frame(width: getRatingWidth(for: rating))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        )
                        .cornerRadius(4)
                    
                    Text("\(getRatingCount(for: rating))")
                        .font(.caption)
                        .frame(width: 30)
                }
            }
        }
    }
    
    private func getRatingCount(for rating: Int) -> Int {
        let reviews = dataService.getReviews(for: trail.id)
        return reviews.filter { $0.rating == rating }.count
    }
    
    private func getRatingWidth(for rating: Int) -> CGFloat {
        let reviews = dataService.getReviews(for: trail.id)
        let totalReviews = reviews.count
        guard totalReviews > 0 else { return 0 }
        
        let ratingCount = getRatingCount(for: rating)
        return CGFloat(ratingCount) / CGFloat(totalReviews) * 200 // 假设最大宽度为200
    }
}

// MARK: - 详细评价组件
struct ReviewDetailView: View {
    let review: Review
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 用户信息和评分
            HStack {
                Circle()
                    .fill(Color.green.opacity(0.3))
                    .frame(width: 40, height: 40)
                    .overlay(
                        Text(String(review.user?.fullName?.prefix(1) ?? "U"))
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.green)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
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
                        
                        Text(formatDate(review.createdAt))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // 活动标签
                Text("徒步")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.1))
                    .foregroundColor(.green)
                    .cornerRadius(8)
            }
            
            // 评价内容
            if let comment = review.comment {
                Text(comment)
                    .font(.body)
                    .foregroundColor(.primary)
            }
            
            // 评价标签
            if !review.extractedTags.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("评价标签")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 6) {
                        ForEach(review.extractedTags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption2)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.blue)
                                .cornerRadius(8)
                        }
                    }
                }
            }
            
            // 查看用户活动按钮
            Button("查看\(review.user?.fullName ?? "用户")的活动") {
                // 这里可以跳转到用户活动页面
            }
            .font(.subheadline)
            .foregroundColor(.green)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}

struct ReviewsView_Previews: PreviewProvider {
    static var previews: some View {
        ReviewsView(trail: Trail(
            name: "香山红叶观赏路线",
            description: "这是一条经典的香山红叶观赏路线",
            locationText: "北京市海淀区香山公园",
            lengthKm: 3.2,
            elevationGainM: 150,
            estimatedDurationMin: 90,
            difficulty: .easy,
            averageRating: 4.5,
            ratingCount: 128,
            imageURLs: ["trail1_image1", "trail1_image2"],
            tags: ["红叶", "适合初学者"],
            routeType: .loop,
            tips: ["建议秋季前往"],
            bestTimeToVisit: "10-11月"
        ))
        .environmentObject(DataService())
    }
} 