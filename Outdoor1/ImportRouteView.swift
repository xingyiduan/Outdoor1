import SwiftUI
import MapKit

struct ImportRouteView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var dataService: DataService
    @State private var noteURL = ""
    @State private var isAnalyzing = false
    @State private var analyzedNote: XiaohongshuNote?
    @State private var showingRoutePreview = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // 标题和说明
                VStack(spacing: 12) {
                    Image(systemName: "link.badge.plus")
                        .font(.system(size: 48))
                        .foregroundColor(.green)
                    
                    Text("导入路线")
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text("粘贴小红书笔记链接，我们将自动提取地点信息并为您规划最佳步行路线")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                // 输入框
                VStack(alignment: .leading, spacing: 8) {
                    Text("小红书笔记链接")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    TextField("https://www.xiaohongshu.com/...", text: $noteURL)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
                .padding(.horizontal)
                
                // 分析按钮
                Button(action: analyzeNote) {
                    HStack {
                        if isAnalyzing {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .scaleEffect(0.8)
                        } else {
                            Image(systemName: "magnifyingglass")
                        }
                        Text(isAnalyzing ? "分析中..." : "开始分析")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(noteURL.isEmpty ? Color.gray : Color.green)
                    .cornerRadius(12)
                }
                .disabled(noteURL.isEmpty || isAnalyzing)
                .padding(.horizontal)
                
                // 错误信息
                if let errorMessage = errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                        .padding(.horizontal)
                }
                
                // 分析结果预览
                if let note = analyzedNote {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("分析结果")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        ScrollView {
                            VStack(spacing: 12) {
                                // 笔记标题
                                HStack {
                                    Image(systemName: "doc.text")
                                        .foregroundColor(.blue)
                                    Text(note.title)
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                    Spacer()
                                }
                                .padding(.horizontal)
                                
                                // 地点列表
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("发现的地点")
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                        .padding(.horizontal)
                                    
                                    ForEach(note.places) { place in
                                        PlaceRowView(place: place)
                                    }
                                }
                                
                                // 标签
                                if !note.tags.isEmpty {
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("相关标签")
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                            .padding(.horizontal)
                                        
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 8) {
                                                ForEach(note.tags, id: \.self) { tag in
                                                    Text(tag)
                                                        .font(.caption)
                                                        .padding(.horizontal, 12)
                                                        .padding(.vertical, 6)
                                                        .background(Color.green.opacity(0.2))
                                                        .foregroundColor(.green)
                                                        .cornerRadius(16)
                                                }
                                            }
                                            .padding(.horizontal)
                                        }
                                    }
                                }
                            }
                        }
                        .frame(maxHeight: 300)
                        
                        // 生成路线按钮
                        Button(action: {
                            showingRoutePreview = true
                        }) {
                            HStack {
                                Image(systemName: "map")
                                Text("生成步行路线")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.blue)
                            .cornerRadius(12)
                        }
                        .padding(.horizontal)
                    }
                    .background(Color(.systemGray6))
                    .cornerRadius(16)
                    .padding(.horizontal)
                }
                
                Spacer()
            }
            .padding(.top)
            .navigationTitle("导入路线")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $showingRoutePreview) {
            if let note = analyzedNote {
                RoutePreviewView(note: note)
                    .environmentObject(dataService)
            }
        }
    }
    
    private func analyzeNote() {
        guard !noteURL.isEmpty else { return }
        
        isAnalyzing = true
        errorMessage = nil
        
        // 模拟分析过程
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            do {
                let note = try parseXiaohongshuNote(from: noteURL)
                analyzedNote = note
            } catch {
                errorMessage = "分析失败：\(error.localizedDescription)"
            }
            isAnalyzing = false
        }
    }
    
    private func parseXiaohongshuNote(from url: String) throws -> XiaohongshuNote {
        // 这里应该实现真正的小红书笔记解析逻辑
        // 目前使用模拟数据
        let mockPlaces = [
            Place(
                name: "西湖",
                description: "杭州著名景点",
                coordinate: CLLocationCoordinate2D(latitude: 30.2599, longitude: 120.1303),
                address: "浙江省杭州市西湖区",
                category: .attraction,
                tags: ["景点", "湖泊", "文化"]
            ),
            Place(
                name: "雷峰塔",
                description: "西湖十景之一",
                coordinate: CLLocationCoordinate2D(latitude: 30.2333, longitude: 120.1494),
                address: "浙江省杭州市西湖区",
                category: .attraction,
                tags: ["古塔", "历史", "文化"]
            ),
            Place(
                name: "断桥残雪",
                description: "西湖十景之一",
                coordinate: CLLocationCoordinate2D(latitude: 30.2589, longitude: 120.1494),
                address: "浙江省杭州市西湖区",
                category: .attraction,
                tags: ["桥梁", "雪景", "浪漫"]
            )
        ]
        
        return XiaohongshuNote(
            title: "杭州西湖一日游攻略",
            content: "美丽的西湖，值得一游！",
            places: mockPlaces,
            tags: ["杭州", "西湖", "旅游", "攻略"],
            images: []
        )
    }
}

struct PlaceRowView: View {
    let place: Place
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: place.category.iconName)
                .font(.title2)
                .foregroundColor(.green)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(place.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if let description = place.description {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if let address = place.address {
                    Text(address)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(place.category.displayName)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.2))
                    .foregroundColor(.blue)
                    .cornerRadius(8)
                
                if !place.tags.isEmpty {
                    Text(place.tags.prefix(2).joined(separator: ", "))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
        .cornerRadius(8)
        .padding(.horizontal)
    }
}

struct ImportRouteView_Previews: PreviewProvider {
    static var previews: some View {
        ImportRouteView()
            .environmentObject(DataService())
    }
}
