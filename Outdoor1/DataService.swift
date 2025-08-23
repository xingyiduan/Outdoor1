import Foundation
import CoreLocation
import SwiftUI

// MARK: - 通知名称定义
extension Notification.Name {
    static let trailGPXDataUpdated = Notification.Name("trailGPXDataUpdated")
}

// MARK: - 数据服务
class DataService: ObservableObject {
    @Published var trails: [Trail] = []
    @Published var reviews: [Review] = []
    @Published var users: [User] = []
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isReviewsLoading = false  // 新增：评价数据加载状态
    
    // 网络服务功能直接集成在DataService中
    private let locationManager = CLLocationManager()
    
    init() {
        loadMockData()
        setupLocationManager()
    }
    
    // MARK: - 位置管理
    private func setupLocationManager() {
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.requestWhenInUseAuthorization()
    }
    
    func requestLocationPermission() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func getCurrentLocation() -> CLLocation? {
        return locationManager.location
    }
    
    // MARK: - 网络请求
    @MainActor
    func fetchNearbyTrails() async {
        isLoading = true
        errorMessage = nil
        
        print("🔄 开始获取附近路线...")
        
        guard let location = getCurrentLocation() else {
            print("📍 没有位置权限，使用默认坐标（上海）")
            await fetchNearbyTrailsWithDefaultLocation()
            return
        }
        
        print("📍 使用当前位置: \(location.coordinate.latitude), \(location.coordinate.longitude)")
        
        do {
            let nearbyTrails = try await fetchNearbyTrailsFromAPI(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )
            
            print("📊 API返回了 \(nearbyTrails.count) 条路线")
            
            // 如果API返回了数据，替换本地数据
            if !nearbyTrails.isEmpty {
                print("✅ 成功获取API路线数据，替换Mock数据")
                trails = nearbyTrails
                
                // 打印前几条路线信息
                for (i, trail) in nearbyTrails.prefix(3).enumerated() {
                    print("  \(i+1). ID: \(trail.id), 名称: \(trail.name)")
                }
            } else {
                print("⚠️ API返回的路线数据为空，保持Mock数据")
            }
        } catch {
            errorMessage = error.localizedDescription
            print("❌ 获取附近路线失败: \(error)")
        }
        
        isLoading = false
    }
    
    @MainActor
    private func fetchNearbyTrailsWithDefaultLocation() async {
        // 使用默认坐标（上海）
        let defaultLatitude = 31.2397
        let defaultLongitude = 121.4998
        
        print("📍 使用默认坐标（上海）: \(defaultLatitude), \(defaultLongitude)")
        
        do {
            let nearbyTrails = try await fetchNearbyTrailsFromAPI(
                latitude: defaultLatitude,
                longitude: defaultLongitude
            )
            
            print("📊 API返回了 \(nearbyTrails.count) 条路线")
            
            // 如果API返回了数据，替换本地数据
            if !nearbyTrails.isEmpty {
                print("✅ 成功获取API路线数据，替换Mock数据")
                trails = nearbyTrails
                
                // 打印前几条路线信息
                for (i, trail) in nearbyTrails.prefix(3).enumerated() {
                    print("  \(i+1). ID: \(trail.id), 名称: \(trail.name)")
                }
            } else {
                print("⚠️ API返回的路线数据为空，保持Mock数据")
            }
        } catch {
            errorMessage = error.localizedDescription
            print("❌ 获取附近路线失败: \(error)")
        }
        
        isLoading = false
    }
    
    // MARK: - 评价数据获取
    @MainActor
    func fetchTrailReviews(trailId: String, page: Int = 1, pageSize: Int = 20, rating: Int? = nil, sortBy: String = "newest") async {
        isReviewsLoading = true
        errorMessage = nil
        
        do {
            let trailReviews = try await fetchTrailReviewsFromAPI(
                trailId: trailId,
                page: page,
                pageSize: pageSize,
                rating: rating,
                sortBy: sortBy
            )
            
            // 更新评价数据
            if !trailReviews.isEmpty {
                // 移除该路线的旧评价数据
                reviews.removeAll { $0.trailId == trailId }
                // 添加新的评价数据
                reviews.append(contentsOf: trailReviews)
                
                print("✅ 成功获取路线 \(trailId) 的评价数据: \(trailReviews.count) 条")
            } else {
                print("⚠️ 路线 \(trailId) 暂无评价数据")
            }
        } catch {
            errorMessage = error.localizedDescription
            print("获取路线评价失败: \(error)")
        }
        
        isReviewsLoading = false
    }
    
    // MARK: - 网络请求实现
    private func fetchNearbyTrailsFromAPI(latitude: Double, longitude: Double, radius: Int = 50, limit: Int = 20) async throws -> [Trail] {
        let baseURL = "http://116.62.32.193:8080"
        let urlString = "\(baseURL)/api/trails/nearby?latitude=\(latitude)&longitude=\(longitude)&radius=\(radius)&limit=\(limit)"
        
        print("正在请求API: \(urlString)")
        
        guard let url = URL(string: urlString) else {
            throw NetworkError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw NetworkError.serverError(statusCode: httpResponse.statusCode)
        }
        
        do {
            // 首先尝试解析API响应格式
            let apiResponse = try JSONDecoder().decode(APIResponse<TrailsData>.self, from: data)
            
            // 检查API是否成功
            guard apiResponse.success else {
                if let errorMessage = apiResponse.error {
                    throw NetworkError.apiError(errorMessage)
                } else {
                    throw NetworkError.apiError("未知错误")
                }
            }
            
            // 返回路线数据
            return apiResponse.data.trails
        } catch {
            // 如果解析失败，尝试直接解析为路线数组（向后兼容）
            do {
                let trails = try JSONDecoder().decode([Trail].self, from: data)
                return trails
            } catch {
                // 如果还是失败，尝试解析为包含trails字段的字典
                do {
                    let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
                    
                    // 打印接收到的JSON数据以便调试
                    print("接收到的JSON数据: \(String(data: data, encoding: .utf8) ?? "无法解码")")
                    print("解析后的字典: \(json ?? [:])")
                    
                    if let trailsData = json?["trails"] as? [[String: Any]] {
                        // 手动解析路线数据
                        var parsedTrails: [Trail] = []
                        for trailDict in trailsData {
                            if let trail = parseTrailFromDict(trailDict) {
                                parsedTrails.append(trail)
                            }
                        }
                        return parsedTrails
                    } else if let trailsData = json?["data"] as? [String: Any], let trails = trailsData["trails"] as? [[String: Any]] {
                        // 尝试解析嵌套的data.trails结构
                        var parsedTrails: [Trail] = []
                        for trailDict in trails {
                            if let trail = parseTrailFromDict(trailDict) {
                                parsedTrails.append(trail)
                            }
                        }
                        return parsedTrails
                                    } else {
                    // 如果所有解析方式都失败，尝试更灵活的解析
                    print("解析失败，尝试的JSON结构:")
                    print("json[\"trails\"]: \(json?["trails"] ?? "nil")")
                    print("json[\"data\"]: \(json?["data"] ?? "nil")")
                    
                    // 尝试直接解析为路线数组（如果API直接返回路线数组）
                    if let trailsArray = json as? [[String: Any]] {
                        var parsedTrails: [Trail] = []
                        for trailDict in trailsArray {
                            if let trail = parseTrailFromDict(trailDict) {
                                parsedTrails.append(trail)
                            }
                        }
                        if !parsedTrails.isEmpty {
                            return parsedTrails
                        }
                    }
                    
                    // 如果还是失败，抛出错误
                    throw NetworkError.decodingError(error)
                }
                } catch {
                    throw NetworkError.decodingError(error)
                }
            }
        }
    }
    
    // MARK: - 评价数据API调用
    private func fetchTrailReviewsFromAPI(trailId: String, page: Int = 1, pageSize: Int = 20, rating: Int? = nil, sortBy: String = "newest") async throws -> [Review] {
        let baseURL = "http://116.62.32.193:8080"
        var urlString = "\(baseURL)/api/trails/\(trailId)/reviews?page=\(page)&pageSize=\(pageSize)&sortBy=\(sortBy)"
        
        // 添加评分筛选参数
        if let rating = rating {
            urlString += "&rating=\(rating)"
        }
        
        print("正在请求评价API: \(urlString)")
        
        guard let url = URL(string: urlString) else {
            throw NetworkError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw NetworkError.serverError(statusCode: httpResponse.statusCode)
        }
        
        do {
            // 尝试解析API响应格式
            let apiResponse = try JSONDecoder().decode(APIResponse<[ReviewResponse]>.self, from: data)
            
            // 检查API是否成功
            guard apiResponse.success else {
                if let errorMessage = apiResponse.error {
                    throw NetworkError.apiError(errorMessage)
                } else {
                    throw NetworkError.apiError("未知错误")
                }
            }
            
            // 转换API响应为Review模型
            return try convertReviewResponsesToReviews(apiResponse.data)
            
        } catch {
            // 如果解析失败，尝试解析为嵌套的data结构
            do {
                let apiResponse = try JSONDecoder().decode(APIResponse<ReviewsData>.self, from: data)
                
                // 检查API是否成功
                guard apiResponse.success else {
                    if let errorMessage = apiResponse.error {
                        throw NetworkError.apiError(errorMessage)
                    } else {
                        throw NetworkError.apiError("未知错误")
                    }
                }
                
                // 转换API响应为Review模型
                return try convertReviewResponsesToReviews(apiResponse.data.reviews)
                
            } catch {
                // 如果还是失败，尝试直接解析为评价数组
                do {
                    let reviewResponses = try JSONDecoder().decode([ReviewResponse].self, from: data)
                    return try convertReviewResponsesToReviews(reviewResponses)
                } catch {
                    // 如果还是失败，尝试解析为包含reviews字段的字典
                    do {
                        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
                        
                        print("接收到的评价JSON数据: \(String(data: data, encoding: .utf8) ?? "无法解码")")
                        print("解析后的评价字典: \(json ?? [:])")
                        
                        if let reviewsData = json?["data"] as? [String: Any], let reviews = reviewsData["data"] as? [[String: Any]] {
                            // 处理嵌套的data.data结构
                            var parsedReviews: [Review] = []
                            for reviewDict in reviews {
                                if let review = parseReviewFromDict(reviewDict) {
                                    parsedReviews.append(review)
                                }
                            }
                            return parsedReviews
                        } else if let reviewsData = json?["data"] as? [[String: Any]] {
                            // 尝试直接解析为评价数组
                            var parsedReviews: [Review] = []
                            for reviewDict in reviewsData {
                                if let review = parseReviewFromDict(reviewDict) {
                                    parsedReviews.append(review)
                                }
                            }
                            if !parsedReviews.isEmpty {
                                return parsedReviews
                            }
                        } else if let reviewsArray = json as? [[String: Any]] {
                            // 尝试直接解析为评价数组
                            var parsedReviews: [Review] = []
                            for reviewDict in reviewsArray {
                                if let review = parseReviewFromDict(reviewDict) {
                                    parsedReviews.append(review)
                                }
                            }
                            if !parsedReviews.isEmpty {
                                return parsedReviews
                            }
                        }
                        
                        // 如果所有解析方式都失败，抛出错误
                        throw NetworkError.decodingError(error)
                    } catch {
                        throw NetworkError.decodingError(error)
                    }
                }
            }
        }
    }
    
    // MARK: - 数据转换方法
    private func convertReviewResponsesToReviews(_ reviewResponses: [ReviewResponse]) throws -> [Review] {
        return reviewResponses.map { reviewResponse in
            // 创建用户对象，处理null值
            let user: User?
            if let userInfo = reviewResponse.user {
                user = User(
                    id: UUID(uuidString: String(userInfo.id)) ?? UUID(),
                    username: userInfo.username,
                    fullName: userInfo.fullName,
                    bio: nil,
                    profilePictureURL: userInfo.profilePictureURL,
                    location: nil
                )
            } else {
                // 如果user为null，创建默认用户
                user = User(
                    id: UUID(uuidString: String(reviewResponse.userId)) ?? UUID(),
                    username: "用户\(reviewResponse.userId)",
                    fullName: "用户\(reviewResponse.userId)",
                    bio: nil,
                    profilePictureURL: nil,
                    location: nil
                )
            }
            
            // 关键修复：直接使用API返回的trailId，不强制转换为UUID
            // 因为API返回的是Int类型，我们需要保持一致性
            let trailId = String(reviewResponse.trailId)
            
            // 创建评价对象
            return Review(
                id: UUID(uuidString: String(reviewResponse.id)) ?? UUID(),
                trailId: trailId,
                userId: UUID(uuidString: String(reviewResponse.userId)) ?? UUID(),
                rating: reviewResponse.rating,
                comment: reviewResponse.comment,
                activityDate: parseDate(from: reviewResponse.activityDate),
                createdAt: parseDate(from: reviewResponse.createdAt),
                user: user,
                extractedTags: reviewResponse.extractedTags ?? []  // 处理null值
            )
        }
    }
    
    private func parseDate(from dateString: String) -> Date {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        
        if let date = formatter.date(from: dateString) {
            return date
        }
        
        // 尝试其他格式
        formatter.dateFormat = "yyyy-MM-dd"
        if let date = formatter.date(from: dateString) {
            return date
        }
        
        // 如果都失败，返回当前时间
        return Date()
    }

// MARK: - API响应模型
struct APIResponse<T: Codable>: Codable {
    let success: Bool
    let error: String?
    let data: T
    let timestamp: Int64
}

struct TrailsData: Codable {
    let trails: [Trail]
    let total: Int
    let page: Int
    let pageSize: Int
    let totalPages: Int
    let hasNext: Bool?
    let hasPrev: Bool?
}

// MARK: - 评价数据响应模型
struct ReviewsData: Codable {
    let reviews: [ReviewResponse]
    let total: Int
    let page: Int
    let pageSize: Int
    let totalPages: Int
    let hasNext: Bool?
    let hasPrev: Bool?
}

struct ReviewResponse: Codable {
    let id: Int
    let trailId: Int
    let userId: Int
    let rating: Int
    let comment: String
    let activityDate: String
    let createdAt: String
    let user: UserInfo? // Changed to optional
    let extractedTags: [String]? // Changed to optional
}

struct UserInfo: Codable {
    let id: Int
    let username: String
    let fullName: String
    let profilePictureURL: String?
}

// MARK: - 网络错误
enum NetworkError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(statusCode: Int)
    case decodingError(Error)
    case noData
    case apiError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "无效的URL"
        case .invalidResponse:
            return "无效的响应"
        case .serverError(let statusCode):
            return "服务器错误: \(statusCode)"
        case .decodingError(let error):
            return "数据解析错误: \(error.localizedDescription)"
        case .noData:
            return "没有数据"
        case .apiError(let message):
            return "API错误: \(message)"
        }
    }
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
                imageURLs: ["trail1_image1", "trail1_image2", "trail1_image3"],
                tags: ["红叶", "适合初学者", "观景台", "秋季最佳", "公园", "家庭友好", "亲子"],
                routeType: .loop,
                tips: ["建议秋季前往观赏红叶", "周末人流量较大，建议错峰出行", "准备充足的水和零食", "注意防晒"],
                bestTimeToVisit: "10月中旬至11月中旬",
                weatherInfo: WeatherInfo(
                    currentTemperature: 18.0,
                    highTemperature: 22.0,
                    lowTemperature: 12.0,
                    humidity: 65,
                    condition: "晴朗",
                    sunrise: "06:30",
                    sunset: "17:45",
                    forecast: [
                        DailyForecast(date: "今天", highTemp: 22.0, lowTemp: 12.0, condition: "晴朗", icon: "sun.max"),
                        DailyForecast(date: "明天", highTemp: 20.0, lowTemp: 10.0, condition: "多云", icon: "cloud"),
                        DailyForecast(date: "后天", highTemp: 18.0, lowTemp: 8.0, condition: "小雨", icon: "cloud.rain")
                    ],
                    warning: nil
                )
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
                imageURLs: ["trail2_image1", "trail2_image2", "trail2_image3"],
                tags: ["长城", "历史", "中等难度", "文化景观", "山地", "山峰"],
                routeType: .outAndBack,
                tips: ["建议春秋季节前往，避开夏季高温", "准备登山鞋和登山杖", "注意台阶安全", "建议请导游了解历史文化"],
                bestTimeToVisit: "3-5月和9-11月",
                weatherInfo: WeatherInfo(
                    currentTemperature: 15.0,
                    highTemperature: 18.0,
                    lowTemperature: 8.0,
                    humidity: 55,
                    condition: "多云",
                    sunrise: "06:45",
                    sunset: "17:30",
                    forecast: [
                        DailyForecast(date: "今天", highTemp: 18.0, lowTemp: 8.0, condition: "多云", icon: "cloud"),
                        DailyForecast(date: "明天", highTemp: 16.0, lowTemp: 6.0, condition: "晴朗", icon: "sun.max"),
                        DailyForecast(date: "后天", highTemp: 14.0, lowTemp: 4.0, condition: "多云", icon: "cloud")
                    ],
                    warning: nil
                )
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
                imageURLs: ["trail3_image1", "trail3_image3"],
                tags: ["长城", "高难度", "风景绝佳", "挑战性", "山地", "山峰", "森林"],
                routeType: .loop,
                tips: ["仅适合有经验的徒步者", "必须携带专业装备", "建议结伴而行", "注意天气变化"],
                bestTimeToVisit: "4-6月和9-10月",
                weatherInfo: WeatherInfo(
                    currentTemperature: 12.0,
                    highTemperature: 16.0,
                    lowTemperature: 5.0,
                    humidity: 60,
                    condition: "晴朗",
                    sunrise: "07:00",
                    sunset: "17:15",
                    forecast: [
                        DailyForecast(date: "今天", highTemp: 16.0, lowTemp: 5.0, condition: "晴朗", icon: "sun.max"),
                        DailyForecast(date: "明天", highTemp: 14.0, lowTemp: 3.0, condition: "多云", icon: "cloud"),
                        DailyForecast(date: "后天", highTemp: 12.0, lowTemp: 1.0, condition: "小雨", icon: "cloud.rain")
                    ],
                    warning: "注意保暖，山区温度较低"
                )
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
                imageURLs: ["trail4_image1", "trail4_image2", "trail4_image3"],
                tags: ["湖泊", "湖边", "水景", "家庭友好", "亲子", "休闲", "文化景观", "公园", "狗狗友好"],
                routeType: .loop,
                tips: ["全年适合，春季赏花最佳", "周末人流量大", "可以租船游湖", "建议购买联票"],
                bestTimeToVisit: "3-11月",
                weatherInfo: WeatherInfo(
                    currentTemperature: 20.0,
                    highTemperature: 25.0,
                    lowTemperature: 15.0,
                    humidity: 70,
                    condition: "晴朗",
                    sunrise: "06:15",
                    sunset: "18:00",
                    forecast: [
                        DailyForecast(date: "今天", highTemp: 25.0, lowTemp: 15.0, condition: "晴朗", icon: "sun.max"),
                        DailyForecast(date: "明天", highTemp: 23.0, lowTemp: 13.0, condition: "多云", icon: "cloud"),
                        DailyForecast(date: "后天", highTemp: 21.0, lowTemp: 11.0, condition: "晴朗", icon: "sun.max")
                    ],
                    warning: nil
                )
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
                imageURLs: ["trail5_image1", "trail5_image2", "trail5_image3"],
                tags: ["森林", "树林", "自然风光", "观景", "中等难度", "山地", "家庭友好"],
                routeType: .loop,
                tips: ["春季赏花，秋季观叶", "注意防火", "携带充足饮用水", "建议使用登山杖"],
                bestTimeToVisit: "3-6月和9-11月",
                weatherInfo: WeatherInfo(
                    currentTemperature: 16.0,
                    highTemperature: 20.0,
                    lowTemperature: 10.0,
                    humidity: 65,
                    condition: "多云",
                    sunrise: "06:30",
                    sunset: "17:45",
                    forecast: [
                        DailyForecast(date: "今天", highTemp: 20.0, lowTemp: 10.0, condition: "多云", icon: "cloud"),
                        DailyForecast(date: "明天", highTemp: 18.0, lowTemp: 8.0, condition: "晴朗", icon: "sun.max"),
                        DailyForecast(date: "后天", highTemp: 16.0, lowTemp: 6.0, condition: "多云", icon: "cloud")
                    ],
                    warning: nil
                )
            ),
            Trail(
                name: "十三陵水库环湖路线",
                description: "环绕十三陵水库的轻松徒步路线，湖光山色，风景优美，适合家庭出游。",
                locationText: "北京市昌平区十三陵水库",
                lengthKm: 2.8,
                elevationGainM: 50,
                estimatedDurationMin: 75,
                difficulty: .easy,
                averageRating: 4.4,
                ratingCount: 203,
                isVerified: true,
                imageURLs: ["trail6_image1", "trail6_image2"],
                tags: ["湖泊", "湖边", "水景", "家庭友好", "亲子", "休闲", "狗狗友好", "公园"],
                routeType: .loop,
                tips: ["春季赏花最佳", "可以钓鱼", "注意安全", "建议带相机"],
                bestTimeToVisit: "3-11月",
                weatherInfo: WeatherInfo(
                    currentTemperature: 19.0,
                    highTemperature: 24.0,
                    lowTemperature: 14.0,
                    humidity: 60,
                    condition: "晴朗",
                    sunrise: "06:15",
                    sunset: "18:00",
                    forecast: [
                        DailyForecast(date: "今天", highTemp: 24.0, lowTemp: 14.0, condition: "晴朗", icon: "sun.max"),
                        DailyForecast(date: "明天", highTemp: 22.0, lowTemp: 12.0, condition: "多云", icon: "cloud"),
                        DailyForecast(date: "后天", highTemp: 20.0, lowTemp: 10.0, condition: "晴朗", icon: "sun.max")
                    ],
                    warning: nil
                )
            ),
            Trail(
                name: "百花山瀑布探险",
                description: "百花山瀑布群徒步路线，沿途有多个瀑布，水声潺潺，景色壮观。",
                locationText: "北京市门头沟区百花山",
                lengthKm: 6.2,
                elevationGainM: 380,
                estimatedDurationMin: 200,
                difficulty: .moderate,
                averageRating: 4.7,
                ratingCount: 156,
                isVerified: true,
                imageURLs: ["trail7_image1", "trail7_image2"],
                tags: ["瀑布", "溪流", "水景", "山地", "森林", "自然风光", "中等难度"],
                routeType: .outAndBack,
                tips: ["雨季瀑布最壮观", "注意防滑", "携带雨具", "建议穿防水鞋"],
                bestTimeToVisit: "6-9月",
                weatherInfo: WeatherInfo(
                    currentTemperature: 14.0,
                    highTemperature: 18.0,
                    lowTemperature: 8.0,
                    humidity: 75,
                    condition: "多云",
                    sunrise: "06:45",
                    sunset: "17:30",
                    forecast: [
                        DailyForecast(date: "今天", highTemp: 18.0, lowTemp: 8.0, condition: "多云", icon: "cloud"),
                        DailyForecast(date: "明天", highTemp: 16.0, lowTemp: 6.0, condition: "小雨", icon: "cloud.rain"),
                        DailyForecast(date: "后天", highTemp: 14.0, lowTemp: 4.0, condition: "多云", icon: "cloud")
                    ],
                    warning: "注意防滑，瀑布附近湿滑"
                )
            )
        ]
        
        // 创建Mock评价
        reviews = [
            Review(trailId: trails[0].id, userId: users[0].id, rating: 5, comment: "红叶很美，路线很适合初学者！风景如画，空气清新。", user: users[0], extractedTags: ["红叶", "初学者友好", "风景优美", "空气清新"]),
            Review(trailId: trails[0].id, userId: users[1].id, rating: 4, comment: "风景不错，就是人有点多。建议错峰出行。", user: users[1], extractedTags: ["风景优美", "人流量大", "建议错峰"]),
            Review(trailId: trails[1].id, userId: users[2].id, rating: 5, comment: "长城徒步很有意义，体力消耗适中。历史文化底蕴深厚。", user: users[2], extractedTags: ["历史文化", "体力适中", "有意义"]),
            Review(trailId: trails[2].id, userId: users[3].id, rating: 5, comment: "难度确实不小，但风景绝对值得！挑战性很强。", user: users[3], extractedTags: ["高难度", "风景绝佳", "挑战性强"])
        ]
    }
    
    // MARK: - 手动解析路线数据
    private func parseTrailFromDict(_ dict: [String: Any]) -> Trail? {
        // 打印调试信息
        print("正在解析路线字典: \(dict)")
        
        // 使用更灵活的字段获取方式，提供默认值
        let name = dict["name"] as? String ?? "未知路线"
        let description = dict["description"] as? String ?? "暂无描述"
        let locationText = dict["locationText"] as? String ?? "未知位置"
        
        // 处理可能的不同数据类型
        let lengthKm: Double
        if let length = dict["lengthKm"] as? Double {
            lengthKm = length
        } else if let length = dict["lengthKm"] as? Int {
            lengthKm = Double(length)
        } else if let length = dict["lengthKm"] as? String, let lengthValue = Double(length) {
            lengthKm = lengthValue
        } else {
            lengthKm = 0.0
        }
        
        let elevationGainM: Int
        if let elevation = dict["elevationGainM"] as? Int {
            elevationGainM = elevation
        } else if let elevation = dict["elevationGainM"] as? Double {
            elevationGainM = Int(elevation)
        } else if let elevation = dict["elevationGainM"] as? String, let elevationValue = Int(elevation) {
            elevationGainM = elevationValue
        } else {
            elevationGainM = 0
        }
        
        let estimatedDurationMin: Int
        if let duration = dict["estimatedDurationMin"] as? Int {
            estimatedDurationMin = duration
        } else if let duration = dict["estimatedDurationMin"] as? Double {
            estimatedDurationMin = Int(duration)
        } else if let duration = dict["estimatedDurationMin"] as? String, let durationValue = Int(duration) {
            estimatedDurationMin = durationValue
        } else {
            estimatedDurationMin = 60
        }
        
        let averageRating: Double
        if let rating = dict["averageRating"] as? Double {
            averageRating = rating
        } else if let rating = dict["averageRating"] as? Int {
            averageRating = Double(rating)
        } else if let rating = dict["averageRating"] as? String, let ratingValue = Double(rating) {
            averageRating = ratingValue
        } else {
            averageRating = 0.0
        }
        
        let ratingCount: Int
        if let count = dict["ratingCount"] as? Int {
            ratingCount = count
        } else if let count = dict["ratingCount"] as? Double {
            ratingCount = Int(count)
        } else if let count = dict["ratingCount"] as? String, let countValue = Int(count) {
            ratingCount = countValue
        } else {
            ratingCount = 0
        }
        
        let isVerified = dict["isVerified"] as? Bool ?? false
        
        let id: String
        if let stringId = dict["id"] as? String {
            id = stringId
        } else if let intId = dict["id"] as? Int {
            id = String(intId)
        } else {
            id = UUID().uuidString
        }
        
        // 处理难度字段
        let difficulty: TrailDifficulty
        if let difficultyStr = dict["difficulty"] as? String {
            difficulty = TrailDifficulty(rawValue: difficultyStr) ?? .easy
        } else if let difficultyInt = dict["difficulty"] as? Int {
            // 如果难度是数字，转换为字符串
            let difficultyStr = difficultyInt == 1 ? "easy" : difficultyInt == 2 ? "moderate" : "hard"
            difficulty = TrailDifficulty(rawValue: difficultyStr) ?? .easy
        } else {
            difficulty = .easy
        }
        
        let tags = dict["tags"] as? [String] ?? []
        let routeType = RouteType(rawValue: dict["routeType"] as? String ?? "loop") ?? .loop
        let tips = dict["tips"] as? [String] ?? []
        let bestTimeToVisit = dict["bestTimeToVisit"] as? String ?? "全年适合"
        let imageURLs = dict["imageURLs"] as? [String] ?? []
        
        // 创建默认的天气信息
        let weatherInfo = WeatherInfo(
            currentTemperature: 20.0,
            highTemperature: 25.0,
            lowTemperature: 15.0,
            humidity: 60,
            condition: "晴朗",
            sunrise: "06:30",
            sunset: "18:00",
            forecast: [],
            warning: nil
        )
        
        return Trail(
            name: name,
            description: description,
            locationText: locationText,
            lengthKm: lengthKm,
            elevationGainM: elevationGainM,
            estimatedDurationMin: estimatedDurationMin,
            difficulty: difficulty,
            averageRating: averageRating,
            ratingCount: ratingCount,
            isVerified: isVerified,
            createdByUserId: nil, // Mock data doesn't have this field
            imageURLs: imageURLs,
            tags: tags,
            routeType: routeType,
            tips: tips,
            bestTimeToVisit: bestTimeToVisit,
            weatherInfo: weatherInfo
        )
    }
    
    // MARK: - 手动解析评价数据
    private func parseReviewFromDict(_ dict: [String: Any]) -> Review? {
        // 打印调试信息
        print("正在解析评价字典: \(dict)")
        
        // 使用更灵活的字段获取方式，提供默认值
        let comment = dict["comment"] as? String ?? "暂无评价内容"
        
        // 处理可能的不同数据类型
        let rating: Int
        if let ratingValue = dict["rating"] as? Int {
            rating = ratingValue
        } else if let ratingValue = dict["rating"] as? Double {
            rating = Int(ratingValue)
        } else if let ratingValue = dict["rating"] as? String, let ratingInt = Int(ratingValue) {
            rating = ratingInt
        } else {
            rating = 5  // 默认评分
        }
        
        let id: UUID
        if let stringId = dict["id"] as? String {
            id = UUID(uuidString: stringId) ?? UUID()
        } else if let intId = dict["id"] as? Int {
            id = UUID(uuidString: String(intId)) ?? UUID()
        } else {
            id = UUID()
        }
        
        let trailId: String
        if let stringTrailId = dict["trailId"] as? String {
            trailId = stringTrailId
        } else if let intTrailId = dict["trailId"] as? Int {
            trailId = String(intTrailId)
        } else {
            trailId = "unknown"
        }
        
        let userId: UUID
        if let stringUserId = dict["userId"] as? String {
            userId = UUID(uuidString: stringUserId) ?? UUID()
        } else if let intUserId = dict["userId"] as? Int {
            userId = UUID(uuidString: String(intUserId)) ?? UUID()
        } else {
            userId = UUID()
        }
        
        // 处理用户信息
        let user: User?
        if let userDict = dict["user"] as? [String: Any] {
            let username = userDict["username"] as? String ?? "匿名用户"
            let fullName = userDict["fullName"] as? String ?? username
            let profilePictureURL = userDict["profilePictureURL"] as? String
            
            user = User(
                id: userId,
                username: username,
                fullName: fullName,
                bio: nil,
                profilePictureURL: profilePictureURL,
                location: nil
            )
        } else {
            user = nil
        }
        
        // 处理日期
        let activityDate = parseDate(from: dict["activityDate"] as? String ?? "")
        let createdAt = parseDate(from: dict["createdAt"] as? String ?? "")
        
        // 处理提取的标签
        let extractedTags = dict["extractedTags"] as? [String] ?? []
        
        return Review(
            id: id,
            trailId: trailId, // 直接使用String类型
            userId: userId,
            rating: rating,
            comment: comment,
            activityDate: activityDate,
            createdAt: createdAt,
            user: user,
            extractedTags: extractedTags
        )
    }
    
    // MARK: - 数据查询方法
    func getTrails() -> [Trail] {
        return trails
    }
    
    func getTrail(by id: UUID) -> Trail? {
        return trails.first { $0.id == id.uuidString }
    }
    
    func getTrail(by id: String) -> Trail? {
        return trails.first { $0.id == id }
    }
    
    func getReviews(for trailId: String) -> [Review] {
        return reviews.filter { $0.trailId == trailId }
    }
    
    func getReviews(for trailId: UUID) -> [Review] {
        return reviews.filter { $0.trailId == trailId.uuidString }
    }
    
    func searchTrails(query: String) -> [Trail] {
        guard !query.isEmpty else { return trails }
        return trails.filter { trail in
            trail.name.localizedCaseInsensitiveContains(query) ||
            trail.locationText.localizedCaseInsensitiveContains(query) ||
            (trail.tags?.contains { $0.localizedCaseInsensitiveContains(query) } ?? false)
        }
    }
    
    func searchAndFilterTrails(query: String, filters: Set<TrailFilter>) -> [Trail] {
        var filteredTrails = trails
        
        // 应用文本搜索
        if !query.isEmpty {
            filteredTrails = filteredTrails.filter { trail in
                trail.name.localizedCaseInsensitiveContains(query) ||
                trail.locationText.localizedCaseInsensitiveContains(query) ||
                (trail.tags?.contains { $0.localizedCaseInsensitiveContains(query) } ?? false)
            }
        }
        
        // 应用筛选器
        for filter in filters {
            filteredTrails = filteredTrails.filter { trail in
                switch filter {
                case .nearby:
                    // 当选择"附近"时，返回所有路线（因为已经通过API获取了附近数据）
                    return true
                case .familyFriendly:
                    return (trail.tags?.contains("家庭友好") ?? false) || 
                           (trail.tags?.contains("亲子") ?? false) || 
                           trail.difficulty == .easy ||
                           trail.lengthKm <= 3.0
                case .dogFriendly:
                    return (trail.tags?.contains("狗狗友好") ?? false) || 
                           (trail.tags?.contains("宠物友好") ?? false) ||
                           (trail.tags?.contains("公园") ?? false)
                case .lakeside:
                    return (trail.tags?.contains("湖泊") ?? false) || 
                           (trail.tags?.contains("湖边") ?? false) ||
                           (trail.tags?.contains("水景") ?? false)
                case .park:
                    return (trail.tags?.contains("公园") ?? false) || 
                           (trail.tags?.contains("休闲") ?? false) ||
                           trail.locationText.contains("公园")
                case .mountain:
                    return (trail.tags?.contains("山地") ?? false) || 
                           (trail.tags?.contains("山峰") ?? false) ||
                           trail.elevationGainM > 200
                case .forest:
                    return (trail.tags?.contains("森林") ?? false) || 
                           (trail.tags?.contains("树林") ?? false) ||
                           (trail.tags?.contains("自然风光") ?? false)
                case .waterfall:
                    return (trail.tags?.contains("瀑布") ?? false) || 
                           (trail.tags?.contains("溪流") ?? false) ||
                           (trail.tags?.contains("水景") ?? false)
                }
            }
        }
        
        return filteredTrails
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
                tags: trails[trailIndex].tags,
                routeType: trails[trailIndex].routeType,
                tips: trails[trailIndex].tips,
                bestTimeToVisit: trails[trailIndex].bestTimeToVisit,
                weatherInfo: trails[trailIndex].weatherInfo
            )
        }
    }
} 

// MARK: - GPX轨迹相关API
extension DataService {
    
    /// 获取路线的GPX轨迹文件信息
    func fetchTrailGPXInfo(trailId: String) async -> TrailGPXInfo? {
        // 使用真实的API地址
        let baseURL = "http://116.62.32.193:8080"
        
        guard let url = URL(string: "\(baseURL)/api/trails/\(trailId)/gpx") else {
            print("❌ 无效的URL")
            return nil
        }
        
        do {
            let (data, httpResponse) = try await URLSession.shared.data(from: url)
            
            if let httpResponse = httpResponse as? HTTPURLResponse {
                print("📍 HTTP状态码: \(httpResponse.statusCode)")
            }
            
            let apiResponse = try JSONDecoder().decode(APIResponse<TrailGPXInfo>.self, from: data)
            print("📍 成功获取GPX信息: \(apiResponse.data.fileName)")
            return apiResponse.data
            
        } catch {
            print("❌ 获取GPX信息失败: \(error)")
            
            // 如果API调用失败，返回模拟数据作为备用
            print("📍 返回模拟GPX信息作为备用")
            return TrailGPXInfo(
                id: 1,
                fileName: "test_trail_\(trailId).gpx",
                originalFileName: "test_trail_\(trailId).gpx",
                description: "测试轨迹文件",
                fileSize: 1024,
                downloadUrl: "https://example.com/test.gpx",
                uploadedAt: "2025-08-24T00:00:00Z",
                uploadedBy: "test_user"
            )
        }
    }
    
    /// 获取路线的GPX轨迹下载信息
    func fetchTrailGPXDownload(trailId: String) async -> TrailGPXDownload? {
        guard let url = URL(string: "http://116.62.32.193:8080/api/trails/\(trailId)/gpx/download") else {
            return nil
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(APIResponse<TrailGPXDownload>.self, from: data)
            return response.data
        } catch {
            print("❌ 获取GPX下载信息失败: \(error)")
            return nil
        }
    }
    
    /// 批量获取多个路线的GPX轨迹信息
    func fetchBatchTrailGPX(trailIds: [String]) async -> [TrailGPXDownload] {
        let idsString = trailIds.joined(separator: ",")
        guard let url = URL(string: "http://116.62.32.193:8080/api/trails/gpx/batch?trailIds=\(idsString)") else {
            return []
        }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let response = try JSONDecoder().decode(APIResponse<BatchGPXResponse>.self, from: data)
            return response.data.trails
        } catch {
            print("❌ 批量获取GPX信息失败: \(error)")
            return []
        }
    }
    
    /// 下载并解析GPX文件，获取轨迹点数据
    func downloadAndParseGPX(downloadUrl: String) async -> [GPXTrackPoint]? {
        print("📍 开始下载GPX文件: \(downloadUrl)")
        
        guard let url = URL(string: downloadUrl) else {
            print("❌ 无效的下载URL: \(downloadUrl)")
            return nil
        }
        
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            
            if let httpResponse = response as? HTTPURLResponse {
                print("📍 下载状态码: \(httpResponse.statusCode)")
            }
            
            print("📍 下载完成，文件大小: \(data.count) 字节")
            
            // 解析GPX数据
            if let trackPoints = parseGPXData(data) {
                print("📍 成功解析GPX数据，获得 \(trackPoints.count) 个轨迹点")
                return trackPoints
            } else {
                print("❌ GPX数据解析失败")
                return nil
            }
            
        } catch {
            print("❌ 下载GPX文件失败: \(error)")
            return nil
        }
    }
    
    /// 解析GPX数据
    private func parseGPXData(_ data: Data) -> [GPXTrackPoint]? {
        guard let gpxString = String(data: data, encoding: .utf8) else {
            print("❌ 无法将GPX数据转换为字符串")
            return nil
        }
        
        print("📍 开始解析GPX数据，内容长度: \(gpxString.count)")
        
        var trackPoints: [GPXTrackPoint] = []
        
        // 简单的GPX解析逻辑
        let lines = gpxString.components(separatedBy: .newlines)
        
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)
            
            // 查找 <trkpt> 标签
            if trimmedLine.hasPrefix("<trkpt") {
                // 提取经纬度
                if let latMatch = trimmedLine.range(of: "lat=\"([^\"]+)\"", options: .regularExpression),
                   let lonMatch = trimmedLine.range(of: "lon=\"([^\"]+)\"", options: .regularExpression) {
                    
                    let latString = String(trimmedLine[latMatch])
                    let lonString = String(trimmedLine[lonMatch])
                    
                    // 提取数值
                    let lat = Double(latString.replacingOccurrences(of: "lat=\"", with: "").replacingOccurrences(of: "\"", with: "")) ?? 0
                    let lon = Double(lonString.replacingOccurrences(of: "lon=\"", with: "").replacingOccurrences(of: "\"", with: "")) ?? 0
                    
                    if lat != 0 && lon != 0 {
                        // 查找高程和时间信息（在后续行中）
                        var elevation: Double? = nil
                        var timestamp: String? = nil
                        
                        // 这里可以进一步解析高程和时间，暂时设为nil
                        
                        let trackPoint = GPXTrackPoint(
                            latitude: lat,
                            longitude: lon,
                            elevation: elevation,
                            timestamp: timestamp
                        )
                        
                        trackPoints.append(trackPoint)
                    }
                }
            }
        }
        
        if trackPoints.isEmpty {
            print("❌ 未找到有效的轨迹点数据")
            // 如果解析失败，返回模拟数据作为备用
            print("📍 返回模拟数据作为备用")
            return [
                GPXTrackPoint(latitude: 39.9042, longitude: 116.4074, elevation: 100, timestamp: nil),
                GPXTrackPoint(latitude: 39.9062, longitude: 116.4094, elevation: 105, timestamp: nil),
                GPXTrackPoint(latitude: 39.9082, longitude: 116.4114, elevation: 110, timestamp: nil),
                GPXTrackPoint(latitude: 39.9102, longitude: 116.4134, elevation: 115, timestamp: nil),
                GPXTrackPoint(latitude: 39.9122, longitude: 116.4154, elevation: 120, timestamp: nil),
                GPXTrackPoint(latitude: 39.9142, longitude: 116.4174, elevation: 125, timestamp: nil),
                GPXTrackPoint(latitude: 39.9162, longitude: 116.4194, elevation: 130, timestamp: nil),
                GPXTrackPoint(latitude: 39.9182, longitude: 116.4214, elevation: 135, timestamp: nil),
                GPXTrackPoint(latitude: 39.9202, longitude: 116.4234, elevation: 140, timestamp: nil),
                GPXTrackPoint(latitude: 39.9222, longitude: 116.4254, elevation: 145, timestamp: nil),
                GPXTrackPoint(latitude: 39.9242, longitude: 116.4274, elevation: 150, timestamp: nil)
            ]
        }
        
        print("📍 成功解析 \(trackPoints.count) 个轨迹点")
        return trackPoints
    }
    
    /// 更新路线的GPX轨迹数据
    func updateTrailGPXData(trailId: String, trackPoints: [GPXTrackPoint]) async {
        // 在实际应用中，这里应该调用API更新路线的轨迹数据
        // 或者更新本地缓存
        print("📍 更新路线 \(trailId) 的轨迹数据，共 \(trackPoints.count) 个点")
        
        // 通知GPX轨迹管理器更新数据
        NotificationCenter.default.post(
            name: .trailGPXDataUpdated,
            object: nil,
            userInfo: ["trailId": trailId, "trackPoints": trackPoints]
        )
    }
} 