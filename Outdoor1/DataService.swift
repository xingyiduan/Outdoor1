import Foundation
import CoreLocation

// MARK: - 数据服务
class DataService: ObservableObject {
    @Published var trails: [Trail] = []
    @Published var reviews: [Review] = []
    @Published var users: [User] = []
    @Published var currentUser: User?
    
    init() {
        loadMockData()
    }
    
    // MARK: - Mock数据加载
    private func loadMockData() {
        // 创建Mock用户
        let mockUsers = [
            User(username: "hiker123", fullName: "张三", location: "北京"),
            User(username: "trailmaster", fullName: "李四", location: "上海"),
            User(username: "outdoorlover", fullName: "王五", location: "深圳"),
            User(username: "mountain_goat", fullName: "赵六", location: "成都")
        ]
        users = mockUsers
        currentUser = mockUsers[0]
        
        // 创建Mock路线
        trails = [
            Trail(
                name: "香山红叶观赏路线",
                description: "这是一条经典的香山红叶观赏路线，沿途可以欣赏到美丽的红叶景观。路线相对平缓，适合初学者。",
                locationText: "北京市海淀区香山公园",
                lengthKm: 3.2,
                elevationGainM: 150,
                estimatedDurationMin: 90,
                difficulty: .easy,
                averageRating: 4.5,
                ratingCount: 128,
                isVerified: true,
                imageURLs: ["trail1_image1", "trail1_image2"],
                tags: ["红叶", "适合初学者", "观景台"]
            ),
            Trail(
                name: "八达岭长城徒步",
                description: "沿着八达岭长城徒步，感受历史的厚重。路线有一定难度，但风景绝佳。",
                locationText: "北京市延庆区八达岭长城",
                lengthKm: 5.8,
                elevationGainM: 320,
                estimatedDurationMin: 180,
                difficulty: .moderate,
                averageRating: 4.7,
                ratingCount: 256,
                isVerified: true,
                imageURLs: ["trail2_image1", "trail2_image2"],
                tags: ["长城", "历史", "中等难度"]
            ),
            Trail(
                name: "慕田峪长城探险",
                description: "慕田峪长城是明长城中保存最好的一段，徒步路线较为陡峭，适合有经验的徒步者。",
                locationText: "北京市怀柔区慕田峪长城",
                lengthKm: 7.5,
                elevationGainM: 450,
                estimatedDurationMin: 240,
                difficulty: .hard,
                averageRating: 4.8,
                ratingCount: 89,
                isVerified: true,
                imageURLs: ["trail3_image1", "trail3_image2"],
                tags: ["长城", "高难度", "风景绝佳"]
            ),
            Trail(
                name: "颐和园环湖路线",
                description: "环绕颐和园昆明湖的轻松徒步路线，适合家庭出游和休闲徒步。",
                locationText: "北京市海淀区颐和园",
                lengthKm: 2.1,
                elevationGainM: 30,
                estimatedDurationMin: 60,
                difficulty: .easy,
                averageRating: 4.3,
                ratingCount: 342,
                isVerified: true,
                imageURLs: ["trail4_image1", "trail4_image2"],
                tags: ["湖泊", "家庭友好", "休闲"]
            ),
            Trail(
                name: "西山森林公园徒步",
                description: "西山森林公园内的一条中等难度徒步路线，沿途有多个观景点。",
                locationText: "北京市海淀区西山森林公园",
                lengthKm: 4.2,
                elevationGainM: 280,
                estimatedDurationMin: 150,
                difficulty: .moderate,
                averageRating: 4.6,
                ratingCount: 167,
                isVerified: true,
                imageURLs: ["trail5_image1", "trail5_image2"],
                tags: ["森林", "观景", "中等难度"]
            )
        ]
        
        // 创建Mock评价
        reviews = [
            Review(trailId: trails[0].id, userId: users[0].id, rating: 5, comment: "红叶很美，路线很适合初学者！", user: users[0]),
            Review(trailId: trails[0].id, userId: users[1].id, rating: 4, comment: "风景不错，就是人有点多。", user: users[1]),
            Review(trailId: trails[1].id, userId: users[2].id, rating: 5, comment: "长城徒步很有意义，体力消耗适中。", user: users[2]),
            Review(trailId: trails[2].id, userId: users[3].id, rating: 5, comment: "难度确实不小，但风景绝对值得！", user: users[3])
        ]
    }
    
    // MARK: - 数据查询方法
    func getTrails() -> [Trail] {
        return trails
    }
    
    func getTrail(by id: UUID) -> Trail? {
        return trails.first { $0.id == id }
    }
    
    func getReviews(for trailId: UUID) -> [Review] {
        return reviews.filter { $0.trailId == trailId }
    }
    
    func searchTrails(query: String) -> [Trail] {
        guard !query.isEmpty else { return trails }
        return trails.filter { trail in
            trail.name.localizedCaseInsensitiveContains(query) ||
            trail.locationText.localizedCaseInsensitiveContains(query) ||
            trail.tags.contains { $0.localizedCaseInsensitiveContains(query) }
        }
    }
    
    func filterTrails(by difficulty: TrailDifficulty? = nil, maxLength: Double? = nil) -> [Trail] {
        var filteredTrails = trails
        
        if let difficulty = difficulty {
            filteredTrails = filteredTrails.filter { $0.difficulty == difficulty }
        }
        
        if let maxLength = maxLength {
            filteredTrails = filteredTrails.filter { $0.lengthKm <= maxLength }
        }
        
        return filteredTrails
    }
    
    // MARK: - 数据更新方法
    func addReview(_ review: Review) {
        reviews.append(review)
        
        // 更新路线的平均评分
        if let trailIndex = trails.firstIndex(where: { $0.id == review.trailId }) {
            let trailReviews = getReviews(for: review.trailId)
            let newAverageRating = Double(trailReviews.map { $0.rating }.reduce(0, +)) / Double(trailReviews.count)
            trails[trailIndex] = Trail(
                id: trails[trailIndex].id,
                name: trails[trailIndex].name,
                description: trails[trailIndex].description,
                locationText: trails[trailIndex].locationText,
                lengthKm: trails[trailIndex].lengthKm,
                elevationGainM: trails[trailIndex].elevationGainM,
                estimatedDurationMin: trails[trailIndex].estimatedDurationMin,
                difficulty: trails[trailIndex].difficulty,
                averageRating: newAverageRating,
                ratingCount: trailReviews.count,
                isVerified: trails[trailIndex].isVerified,
                createdByUserId: trails[trailIndex].createdByUserId,
                imageURLs: trails[trailIndex].imageURLs,
                tags: trails[trailIndex].tags
            )
        }
    }
} 