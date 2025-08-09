import Foundation
import CoreLocation

// MARK: - 用户模型
struct User: Identifiable, Codable {
    let id: UUID
    let username: String
    let fullName: String?
    let bio: String?
    let profilePictureURL: String?
    let location: String?
    
    init(id: UUID = UUID(), username: String, fullName: String? = nil, bio: String? = nil, profilePictureURL: String? = nil, location: String? = nil) {
        self.id = id
        self.username = username
        self.fullName = fullName
        self.bio = bio
        self.profilePictureURL = profilePictureURL
        self.location = location
    }
}

// MARK: - 路线模型
struct Trail: Identifiable, Codable {
    let id: String // 改为String类型，兼容API返回的Int和UUID
    let name: String
    let description: String
    let locationText: String
    let lengthKm: Double
    let elevationGainM: Int
    let estimatedDurationMin: Int
    let difficulty: TrailDifficulty
    let averageRating: Double
    let ratingCount: Int
    let isVerified: Bool
    let createdByUserId: String? // 改为String类型，兼容API返回的Int和UUID
    let imageURLs: [String]?
    let tags: [String]?
    let routeType: RouteType?
    let tips: [String]?
    let bestTimeToVisit: String?
    let weatherInfo: WeatherInfo?
    
    // 自定义编码解码器，处理Int类型的ID
    enum CodingKeys: String, CodingKey {
        case id, name, description, locationText, lengthKm, elevationGainM, estimatedDurationMin, difficulty, averageRating, ratingCount, isVerified, createdByUserId, imageURLs, tags, routeType, tips, bestTimeToVisit, weatherInfo
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // 处理ID字段，支持Int和String类型
        if let intId = try? container.decode(Int.self, forKey: .id) {
            id = String(intId)
        } else {
            id = try container.decode(String.self, forKey: .id)
        }
        
        name = try container.decode(String.self, forKey: .name)
        description = try container.decode(String.self, forKey: .description)
        locationText = try container.decode(String.self, forKey: .locationText)
        lengthKm = try container.decode(Double.self, forKey: .lengthKm)
        elevationGainM = try container.decode(Int.self, forKey: .elevationGainM)
        estimatedDurationMin = try container.decode(Int.self, forKey: .estimatedDurationMin)
        difficulty = try container.decode(TrailDifficulty.self, forKey: .difficulty)
        averageRating = try container.decode(Double.self, forKey: .averageRating)
        ratingCount = try container.decode(Int.self, forKey: .ratingCount)
        isVerified = try container.decode(Bool.self, forKey: .isVerified)
        createdByUserId = try container.decodeIfPresent(String.self, forKey: .createdByUserId)
        imageURLs = try container.decodeIfPresent([String].self, forKey: .imageURLs)
        tags = try container.decodeIfPresent([String].self, forKey: .tags)
        routeType = try container.decodeIfPresent(RouteType.self, forKey: .routeType)
        tips = try container.decodeIfPresent([String].self, forKey: .tips)
        bestTimeToVisit = try container.decodeIfPresent(String.self, forKey: .bestTimeToVisit)
        weatherInfo = try container.decodeIfPresent(WeatherInfo.self, forKey: .weatherInfo)
    }
    
    init(id: String = UUID().uuidString, name: String, description: String, locationText: String, lengthKm: Double, elevationGainM: Int, estimatedDurationMin: Int, difficulty: TrailDifficulty, averageRating: Double = 0.0, ratingCount: Int = 0, isVerified: Bool = false, createdByUserId: String? = nil, imageURLs: [String]? = nil, tags: [String]? = nil, routeType: RouteType? = nil, tips: [String]? = nil, bestTimeToVisit: String? = nil, weatherInfo: WeatherInfo? = nil) {
        self.id = id
        self.name = name
        self.description = description
        self.locationText = locationText
        self.lengthKm = lengthKm
        self.elevationGainM = elevationGainM
        self.estimatedDurationMin = estimatedDurationMin
        self.difficulty = difficulty
        self.averageRating = averageRating
        self.ratingCount = ratingCount
        self.isVerified = isVerified
        self.createdByUserId = createdByUserId
        self.imageURLs = imageURLs
        self.tags = tags
        self.routeType = routeType
        self.tips = tips
        self.bestTimeToVisit = bestTimeToVisit
        self.weatherInfo = weatherInfo
    }
}

// MARK: - 路线类型枚举
enum RouteType: String, CaseIterable, Codable {
    case loop = "loop"
    case outAndBack = "out_and_back"
    case pointToPoint = "point_to_point"
    
    var displayName: String {
        switch self {
        case .loop: return "环形"
        case .outAndBack: return "往返"
        case .pointToPoint: return "点对点"
        }
    }
}

// MARK: - 天气信息模型
struct WeatherInfo: Codable {
    let currentTemperature: Double
    let highTemperature: Double
    let lowTemperature: Double
    let humidity: Int
    let condition: String
    let sunrise: String
    let sunset: String
    let forecast: [DailyForecast]
    let warning: String?
}

struct DailyForecast: Codable {
    let date: String
    let highTemp: Double
    let lowTemp: Double
    let condition: String
    let icon: String
}

// MARK: - 路线难度枚举
enum TrailDifficulty: String, CaseIterable, Codable {
    case easy = "easy"
    case moderate = "moderate"
    case hard = "hard"
    
    var displayName: String {
        switch self {
        case .easy: return "简单"
        case .moderate: return "中等"
        case .hard: return "困难"
        }
    }
    
    var color: String {
        switch self {
        case .easy: return "green"
        case .moderate: return "orange"
        case .hard: return "red"
        }
    }
}

// MARK: - 路线地理数据
struct TrailGeometry: Codable {
    let trailId: UUID
    let routeLine: [Coordinate]
    let startPoint: Coordinate
    let waypoints: [Waypoint]
}

struct Coordinate: Codable {
    let latitude: Double
    let longitude: Double
    
    var clCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct Waypoint: Codable {
    let lat: Double
    let lng: Double
    let name: String
}

// MARK: - 评价模型
struct Review: Identifiable, Codable {
    let id: UUID
    let trailId: UUID
    let userId: UUID
    let rating: Int
    let comment: String?
    let activityDate: Date
    let createdAt: Date
    let user: User?
    let extractedTags: [String]
    
    init(id: UUID = UUID(), trailId: UUID, userId: UUID, rating: Int, comment: String? = nil, activityDate: Date = Date(), createdAt: Date = Date(), user: User? = nil, extractedTags: [String] = []) {
        self.id = id
        self.trailId = trailId
        self.userId = userId
        self.rating = rating
        self.comment = comment
        self.activityDate = activityDate
        self.createdAt = createdAt
        self.user = user
        self.extractedTags = extractedTags
    }
}

// MARK: - 照片模型
struct Photo: Identifiable, Codable {
    let id: UUID
    let trailId: UUID
    let userId: UUID
    let url: String
    let caption: String?
    let uploadedAt: Date
}

// MARK: - 活动记录模型
struct Activity: Identifiable, Codable {
    let id: UUID
    let userId: UUID
    let trailId: UUID?
    let recordedPath: [Coordinate]
    let startTime: Date
    let endTime: Date
    let durationSeconds: Int
    let distanceKm: Double
    let elevationGainM: Int
    let notes: String?
    let privacyLevel: PrivacyLevel
    let createdAt: Date
}

enum PrivacyLevel: String, CaseIterable, Codable {
    case `public` = "public"
    case followersOnly = "followers_only"
    case `private` = "private"
}

// MARK: - 标签模型
struct Tag: Identifiable, Codable {
    let id: Int
    let name: String
    let slug: String
    let category: String
}

// MARK: - 收藏列表模型
struct List: Identifiable, Codable {
    let id: UUID
    let userId: UUID
    let name: String
    let description: String?
    let isPublic: Bool
    let createdAt: Date
} 