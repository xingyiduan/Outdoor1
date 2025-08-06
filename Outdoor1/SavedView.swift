import SwiftUI

struct SavedView: View {
    @EnvironmentObject var dataService: DataService
    @State private var selectedTab = 0
    
    var body: some View {
        VStack(spacing: 0) {
            // 分段控制器
            Picker("", selection: $selectedTab) {
                Text("收藏路线").tag(0)
                Text("我的列表").tag(1)
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding()
            
            // 内容区域
            TabView(selection: $selectedTab) {
                SavedTrailsView()
                    .tag(0)
                
                SavedListsView()
                    .tag(1)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
        }
        .navigationTitle("收藏")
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

// MARK: - 收藏路线页面
struct SavedTrailsView: View {
    @EnvironmentObject var dataService: DataService
    
    var body: some View {
        ScrollView {
            if dataService.trails.isEmpty {
                EmptyStateView(
                    icon: "bookmark",
                    title: "暂无收藏路线",
                    subtitle: "发现喜欢的路线后，点击收藏按钮将它们保存到这里"
                )
            } else {
                LazyVStack(spacing: 16) {
                    ForEach(dataService.trails) { trail in
                        NavigationLink(destination: TrailDetailView(trail: trail)) {
                            SavedTrailCardView(trail: trail)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding()
            }
        }
    }
}

// MARK: - 收藏列表页面
struct SavedListsView: View {
    @EnvironmentObject var dataService: DataService
    @State private var showingCreateList = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // 创建新列表按钮
                Button(action: { showingCreateList = true }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 20))
                        Text("创建新列表")
                            .fontWeight(.medium)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.green.opacity(0.1))
                    .foregroundColor(.green)
                    .cornerRadius(12)
                }
                .padding(.horizontal)
                
                // 默认列表
                SavedListCardView(
                    title: "我的愿望清单",
                    description: "想要徒步的路线",
                    trailCount: 3,
                    isDefault: true
                )
                
                SavedListCardView(
                    title: "周末好去处",
                    description: "适合周末短途徒步的路线",
                    trailCount: 5,
                    isDefault: false
                )
                
                SavedListCardView(
                    title: "家庭友好",
                    description: "适合全家出游的轻松路线",
                    trailCount: 2,
                    isDefault: false
                )
            }
            .padding()
        }
        .sheet(isPresented: $showingCreateList) {
            NavigationView {
                CreateListView()
            }
        }
    }
}

// MARK: - 收藏路线卡片
struct SavedTrailCardView: View {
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
            
            Button(action: {}) {
                Image(systemName: "bookmark.fill")
                    .foregroundColor(.green)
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

// MARK: - 收藏列表卡片
struct SavedListCardView: View {
    let title: String
    let description: String
    let trailCount: Int
    let isDefault: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(title)
                            .font(.headline)
                            .fontWeight(.medium)
                        
                        if isDefault {
                            Text("默认")
                                .font(.caption)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.green.opacity(0.2))
                                .foregroundColor(.green)
                                .cornerRadius(4)
                        }
                    }
                    
                    Text(description)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button(action: {}) {
                    Image(systemName: "ellipsis")
                        .foregroundColor(.secondary)
                }
            }
            
            // 路线预览图片
            HStack(spacing: 8) {
                ForEach(0..<min(trailCount, 3), id: \.self) { index in
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.green.opacity(0.3))
                        .frame(width: 50, height: 50)
                        .overlay(
                            Image(systemName: "mountain.2")
                                .font(.system(size: 20))
                                .foregroundColor(.green)
                        )
                }
                
                if trailCount > 3 {
                    Text("+\(trailCount - 3)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(width: 50, height: 50)
                        .background(Color(.systemGray6))
                        .cornerRadius(6)
                }
                
                Spacer()
                
                Text("\(trailCount)条路线")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

// MARK: - 空状态视图
struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            VStack(spacing: 8) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.medium)
                
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 创建列表视图
struct CreateListView: View {
    @State private var listName = ""
    @State private var listDescription = ""
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        Form {
            Section(header: Text("列表信息")) {
                TextField("列表名称", text: $listName)
                TextField("描述（可选）", text: $listDescription)
            }
            
            Section(header: Text("隐私设置")) {
                HStack {
                    Text("公开")
                    Spacer()
                    Image(systemName: "checkmark")
                        .foregroundColor(.green)
                }
                
                HStack {
                    Text("仅关注者可见")
                    Spacer()
                }
                .foregroundColor(.secondary)
                
                HStack {
                    Text("仅自己可见")
                    Spacer()
                }
                .foregroundColor(.secondary)
            }
        }
        .navigationTitle("创建列表")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("取消") {
                    presentationMode.wrappedValue.dismiss()
                }
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("创建") {
                    // 创建列表
                    presentationMode.wrappedValue.dismiss()
                }
                .disabled(listName.isEmpty)
            }
        }
    }
}

struct SavedView_Previews: PreviewProvider {
    static var previews: some View {
        SavedView()
            .environmentObject(DataService())
    }
} 