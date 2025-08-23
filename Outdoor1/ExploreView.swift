import SwiftUI

struct ExploreView: View {
    @EnvironmentObject var dataService: DataService
    @State private var searchText = ""
    @State private var selectedFilters: Set<TrailFilter> = [.nearby]
    
    var filteredTrails: [Trail] {
        return dataService.searchAndFilterTrails(query: searchText, filters: selectedFilters)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // 搜索栏
            SearchBar(text: $searchText)
                .padding(.horizontal)
                .padding(.top, 8)
            
            // 筛选器
            FilterBar(selectedFilters: $selectedFilters)
                .padding(.horizontal)
                .padding(.top, 12)
            
            // 路线列表
            if dataService.isLoading {
                VStack {
                    ProgressView("正在加载附近路线...")
                        .padding()
                    Spacer()
                }
            } else if let errorMessage = dataService.errorMessage {
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 40))
                        .foregroundColor(.orange)
                        .padding()
                    
                    Text("加载失败")
                        .font(.headline)
                        .padding(.bottom, 4)
                    
                    Text(errorMessage)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    Button("重试") {
                        Task {
                            await dataService.fetchNearbyTrails()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top)
                    
                    Spacer()
                }
            } else if filteredTrails.isEmpty {
                VStack {
                    Image(systemName: "mountain.2")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                        .padding()
                    
                    Text("暂无路线")
                        .font(.headline)
                        .padding(.bottom, 4)
                    
                    Text("附近暂时没有可用的徒步路线")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(filteredTrails) { trail in
                            NavigationLink(destination: TrailDetailView(trail: trail)) {
                                TrailCardView(trail: trail)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .scaleEffect(1.0)
                            .animation(.easeInOut(duration: 0.1), value: true)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 16)
                }
            }
        }
        .navigationTitle("发现路线")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            // 已移除测试API按钮
        }
        .onAppear {
            // 页面加载时自动获取附近路线，不依赖筛选器选择
            Task {
                await dataService.fetchNearbyTrails()
            }
        }
        .onChange(of: selectedFilters) { newFilters in
            // 当筛选器变化时，如果选中了"附近"，重新获取数据
            if newFilters.contains(.nearby) {
                Task {
                    await dataService.fetchNearbyTrails()
                }
            }
        }
    }
}

// MARK: - 筛选器枚举
enum TrailFilter: String, CaseIterable {
    case nearby = "nearby"
    case familyFriendly = "family_friendly"
    case dogFriendly = "dog_friendly"
    case lakeside = "lakeside"
    case park = "park"
    case mountain = "mountain"
    case forest = "forest"
    case waterfall = "waterfall"
    
    var displayName: String {
        switch self {
        case .nearby: return "附近"
        case .familyFriendly: return "亲子友好"
        case .dogFriendly: return "狗狗友好"
        case .lakeside: return "湖边"
        case .park: return "公园"
        case .mountain: return "山地"
        case .forest: return "森林"
        case .waterfall: return "瀑布"
        }
    }
    
    var icon: String {
        switch self {
        case .nearby: return "location.circle.fill"
        case .familyFriendly: return "person.2.fill"
        case .dogFriendly: return "pawprint.fill"
        case .lakeside: return "drop.fill"
        case .park: return "leaf.fill"
        case .mountain: return "mountain.2.fill"
        case .forest: return "tree.fill"
        case .waterfall: return "water.waves"
        }
    }
    
    var color: Color {
        switch self {
        case .nearby: return .blue
        case .familyFriendly: return .green
        case .dogFriendly: return .orange
        case .lakeside: return .cyan
        case .park: return .mint
        case .mountain: return .brown
        case .forest: return .green
        case .waterfall: return .blue
        }
    }
}

// MARK: - 筛选器组件
struct FilterBar: View {
    @Binding var selectedFilters: Set<TrailFilter>
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(TrailFilter.allCases, id: \.self) { filter in
                    FilterButton(
                        filter: filter,
                        isSelected: selectedFilters.contains(filter)
                    ) {
                        if selectedFilters.contains(filter) {
                            selectedFilters.remove(filter)
                        } else {
                            selectedFilters.insert(filter)
                        }
                    }
                }
            }
            .padding(.horizontal, 4)
        }
    }
}

// MARK: - 筛选按钮组件
struct FilterButton: View {
    let filter: TrailFilter
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: filter.icon)
                    .font(.system(size: 14, weight: .medium))
                
                Text(filter.displayName)
                    .font(.system(size: 14, weight: .medium))
            }
            .foregroundColor(isSelected ? .white : filter.color)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(isSelected ? filter.color : filter.color.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(filter.color, lineWidth: isSelected ? 0 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - 搜索栏组件
struct SearchBar: View {
    @Binding var text: String
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.gray)
            
            TextField("搜索路线", text: $text)
                .textFieldStyle(PlainTextFieldStyle())
            
            if !text.isEmpty {
                Button(action: { text = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
}

// MARK: - 路线卡片组件
struct TrailCardView: View {
    let trail: Trail
    @State private var isPressed = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 路线图片
            ZStack(alignment: .bottomTrailing) {
                if let imageURLs = trail.imageURLs, !imageURLs.isEmpty {
                    // 显示实际图片
                    AsyncImage(url: URL(string: imageURLs[0])) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Rectangle()
                            .fill(Color.green.opacity(0.3))
                            .overlay(
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .green))
                            )
                    }
                    .frame(height: 200)
                    .clipped()
                } else {
                    // 显示占位符
                    Rectangle()
                        .fill(Color.green.opacity(0.3))
                        .frame(height: 200)
                        .overlay(
                            Image(systemName: "mountain.2")
                                .font(.system(size: 40))
                                .foregroundColor(.green)
                        )
                }
                
                // 地图图标
                Image(systemName: "map")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(8)
                    .background(Color.green)
                    .clipShape(Circle())
                    .padding(12)
            }
            
            // 路线信息
            VStack(alignment: .leading, spacing: 8) {
                Text(trail.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Text(trail.locationText)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack {
                    // 评分
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.yellow)
                        Text(String(format: "%.1f", trail.averageRating))
                            .font(.caption)
                    }
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    // 难度
                    Text(trail.difficulty.displayName)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(difficultyColor.opacity(0.2))
                        .foregroundColor(difficultyColor)
                        .cornerRadius(4)
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    // 路线类型
                    if let routeType = trail.routeType {
                        Text(routeType.displayName)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.2))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                    }
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    // 距离
                    Text(String(format: "%.1f公里", trail.lengthKm))
                        .font(.caption)
                }
                
                HStack {
                    // 时长
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                        Text(formatDuration(trail.estimatedDurationMin))
                            .font(.caption)
                    }
                    
                    Spacer()
                    
                    // 下载按钮
                    Button(action: {}) {
                        Image(systemName: "arrow.down.circle")
                            .font(.system(size: 20))
                            .foregroundColor(.green)
                    }
                }
            }
            .padding(16)
        }
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        .scaleEffect(isPressed ? 0.98 : 1.0)
        .opacity(isPressed ? 0.9 : 1.0)
        .animation(.easeInOut(duration: 0.1), value: isPressed)
    }
    
    private var difficultyColor: Color {
        switch trail.difficulty {
        case .easy: return .green
        case .moderate: return .orange
        case .hard: return .red
        }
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

struct ExploreView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ExploreView()
                .environmentObject(DataService())
        }
    }
} 