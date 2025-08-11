import Foundation
import CoreLocation
import SwiftUI

// MARK: - 数据服务
class DataService: ObservableObject {
    @Published var trails: [Trail] = []
    @Published var reviews: [Review] = []
    @Published var users: [User] = []
    @Published var currentUser: User?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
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
        
        guard let location = getCurrentLocation() else {
            // 如果没有位置权限，使用默认坐标（上海）
            await fetchNearbyTrailsWithDefaultLocation()
            return
        }
        
        do {
            let nearbyTrails = try await fetchNearbyTrailsFromAPI(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )
            
            // 如果API返回了数据，替换本地数据
            if !nearbyTrails.isEmpty {
                trails = nearbyTrails
            }
        } catch {
            errorMessage = error.localizedDescription
            print("获取附近路线失败: \(error)")
        }
        
        isLoading = false
    }
    
    @MainActor
    private func fetchNearbyTrailsWithDefaultLocation() async {
        // 使用默认坐标（上海）
        let defaultLatitude = 31.2397
        let defaultLongitude = 121.4998
        
        do {
            let nearbyTrails = try await fetchNearbyTrailsFromAPI(
                latitude: defaultLatitude,
                longitude: defaultLongitude
            )
            
            // 如果API返回了数据，替换本地数据
            if !nearbyTrails.isEmpty {
                trails = nearbyTrails
            }
        } catch {
            errorMessage = error.localizedDescription
            print("获取附近路线失败: \(error)")
        }
        
        isLoading = false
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
            Review(trailId: UUID(uuidString: trails[0].id) ?? UUID(), userId: users[0].id, rating: 5, comment: "红叶很美，路线很适合初学者！风景如画，空气清新。", user: users[0], extractedTags: ["红叶", "初学者友好", "风景优美", "空气清新"]),
            Review(trailId: UUID(uuidString: trails[0].id) ?? UUID(), userId: users[1].id, rating: 4, comment: "风景不错，就是人有点多。建议错峰出行。", user: users[1], extractedTags: ["风景优美", "人流量大", "建议错峰"]),
            Review(trailId: UUID(uuidString: trails[1].id) ?? UUID(), userId: users[2].id, rating: 5, comment: "长城徒步很有意义，体力消耗适中。历史文化底蕴深厚。", user: users[2], extractedTags: ["历史文化", "体力适中", "有意义"]),
            Review(trailId: UUID(uuidString: trails[2].id) ?? UUID(), userId: users[3].id, rating: 5, comment: "难度确实不小，但风景绝对值得！挑战性很强。", user: users[3], extractedTags: ["高难度", "风景绝佳", "挑战性强"])
        ]
    }
    
    // MARK: - 测试API响应格式
    func testAPIResponse() async {
        print("开始测试API响应格式...")
        print("测试URL: http://116.62.32.193:8080/api/trails/nearby?latitude=31.2397&longitude=121.4998&radius=50&limit=20")
        
        do {
            let testTrails = try await fetchNearbyTrailsFromAPI(
                latitude: 31.2397,
                longitude: 121.4998,
                radius: 50,
                limit: 20
            )
            print("✅ API测试成功，获取到 \(testTrails.count) 条路线")
            
            // 打印第一条路线的详细信息以验证数据解析
            if let firstTrail = testTrails.first {
                print("📋 第一条路线信息:")
                print("  ID: \(firstTrail.id)")
                print("  名称: \(firstTrail.name)")
                print("  描述: \(firstTrail.description)")
                print("  位置: \(firstTrail.locationText)")
                print("  长度: \(firstTrail.lengthKm) km")
                print("  海拔: \(firstTrail.elevationGainM) m")
                print("  难度: \(firstTrail.difficulty.rawValue)")
                print("  评分: \(firstTrail.averageRating)")
                print("  评价数: \(firstTrail.ratingCount)")
                print("  已验证: \(firstTrail.isVerified)")
                print("  图片URLs: \(firstTrail.imageURLs?.count ?? 0) 张")
                print("  标签: \(firstTrail.tags?.joined(separator: ", ") ?? "无")")
                print("  路线类型: \(firstTrail.routeType?.displayName ?? "未指定")")
                print("  贴士: \(firstTrail.tips?.joined(separator: ", ") ?? "无")")
                print("  最佳时间: \(firstTrail.bestTimeToVisit ?? "未指定")")
            }
            
            // 验证数据完整性
            print("\n🔍 数据完整性检查:")
            var validCount = 0
            var invalidCount = 0
            
            for (index, trail) in testTrails.enumerated() {
                if trail.name.isEmpty || trail.description.isEmpty || trail.locationText.isEmpty {
                    print("  ❌ 路线 \(index + 1): 缺少必要信息")
                    invalidCount += 1
                } else {
                    validCount += 1
                }
            }
            
            print("  ✅ 有效路线: \(validCount)")
            print("  ❌ 无效路线: \(invalidCount)")
            print("  📊 总路线数: \(testTrails.count)")
            
        } catch {
            print("❌ API测试失败: \(error)")
            if let networkError = error as? NetworkError {
                print("网络错误类型: \(networkError)")
                print("错误描述: \(networkError.localizedDescription)")
            }
        }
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
            imageURLs: imageURLs,
            tags: tags,
            routeType: routeType,
            tips: tips,
            bestTimeToVisit: bestTimeToVisit,
            weatherInfo: weatherInfo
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
        return reviews.filter { $0.trailId.uuidString == trailId }
    }
    
    func getReviews(for trailId: UUID) -> [Review] {
        return reviews.filter { $0.trailId == trailId }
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
        if let trailIndex = trails.firstIndex(where: { $0.id == review.trailId.uuidString }) {
            let trailReviews = getReviews(for: review.trailId.uuidString)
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