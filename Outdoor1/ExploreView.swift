import SwiftUI

struct ExploreView: View {
    @EnvironmentObject var dataService: DataService
    @State private var searchText = ""
    @State private var selectedDifficulty: TrailDifficulty?
    @State private var showingFilters = false
    
    var filteredTrails: [Trail] {
        var trails = dataService.searchTrails(query: searchText)
        if let difficulty = selectedDifficulty {
            trails = trails.filter { $0.difficulty == difficulty }
        }
        return trails
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // 搜索栏
            SearchBar(text: $searchText)
                .padding(.horizontal)
                .padding(.top, 8)
            
            // 筛选按钮
            FilterButtons(selectedDifficulty: $selectedDifficulty)
                .padding(.horizontal)
                .padding(.top, 8)
            
            // 路线列表
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(filteredTrails) { trail in
                        NavigationLink(destination: TrailDetailView(trail: trail)) {
                            TrailCardView(trail: trail)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal)
                .padding(.top, 16)
            }
        }
        .navigationTitle("发现路线")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingFilters.toggle() }) {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                }
            }
        }
        .sheet(isPresented: $showingFilters) {
            FilterView(selectedDifficulty: $selectedDifficulty)
        }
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

// MARK: - 筛选按钮组件
struct FilterButtons: View {
    @Binding var selectedDifficulty: TrailDifficulty?
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                FilterButton(title: "附近", isSelected: selectedDifficulty == nil) {
                    selectedDifficulty = nil
                }
                
                ForEach(TrailDifficulty.allCases, id: \.self) { difficulty in
                    FilterButton(title: difficulty.displayName, isSelected: selectedDifficulty == difficulty) {
                        selectedDifficulty = difficulty
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}

struct FilterButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.green : Color(.systemGray6))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
        }
    }
}

// MARK: - 路线卡片组件
struct TrailCardView: View {
    let trail: Trail
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 路线图片
            ZStack(alignment: .bottomTrailing) {
                Rectangle()
                    .fill(Color.green.opacity(0.3))
                    .frame(height: 200)
                    .overlay(
                        Image(systemName: "mountain.2")
                            .font(.system(size: 40))
                            .foregroundColor(.green)
                    )
                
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

// MARK: - 筛选视图
struct FilterView: View {
    @Binding var selectedDifficulty: TrailDifficulty?
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("筛选条件")
                .font(.title2)
                .fontWeight(.bold)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("难度等级")
                    .font(.headline)
                
                ForEach(TrailDifficulty.allCases, id: \.self) { difficulty in
                    Button(action: {
                        selectedDifficulty = difficulty
                        presentationMode.wrappedValue.dismiss()
                    }) {
                        HStack {
                            Text(difficulty.displayName)
                            Spacer()
                            if selectedDifficulty == difficulty {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.green)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                    .foregroundColor(.primary)
                }
            }
            
            Spacer()
        }
        .padding()
        .navigationTitle("筛选")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("完成") {
                    presentationMode.wrappedValue.dismiss()
                }
            }
        }
    }
}

struct ExploreView_Previews: PreviewProvider {
    static var previews: some View {
        ExploreView()
            .environmentObject(DataService())
    }
} 