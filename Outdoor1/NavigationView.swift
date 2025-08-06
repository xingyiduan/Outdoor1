import SwiftUI
import MapKit

struct TrailNavigationView: View {
    @EnvironmentObject var dataService: DataService
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 39.9042, longitude: 116.4074),
        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
    )
    @State private var isRecording = false
    @State private var selectedTrail: Trail?
    @State private var showingTrailSelector = false
    
    var body: some View {
        VStack(spacing: 0) {
            // 地图视图
            Map(coordinateRegion: $region, showsUserLocation: true, annotationItems: selectedTrail != nil ? [selectedTrail!] : []) { trail in
                MapAnnotation(coordinate: region.center) {
                    VStack {
                        Image(systemName: "mountain.2.fill")
                            .font(.title2)
                            .foregroundColor(.green)
                            .background(
                                Circle()
                                    .fill(.white)
                                    .frame(width: 30, height: 30)
                            )
                        Text(trail.name)
                            .font(.caption)
                            .background(Color.white.opacity(0.8))
                            .cornerRadius(4)
                    }
                }
            }
            .overlay(
                VStack {
                    HStack {
                        // 位置按钮
                        Button(action: {}) {
                            Image(systemName: "location.fill")
                                .font(.system(size: 16))
                                .foregroundColor(.white)
                                .padding(8)
                                .background(Color.blue)
                                .clipShape(Circle())
                        }
                        
                        Spacer()
                        
                        // 图层按钮
                        Button(action: {}) {
                            Image(systemName: "layers")
                                .font(.system(size: 16))
                                .foregroundColor(.white)
                                .padding(8)
                                .background(Color.black.opacity(0.6))
                                .clipShape(Circle())
                        }
                    }
                    .padding()
                    
                    Spacer()
                    
                    // 路线选择按钮
                    if selectedTrail == nil {
                        Button(action: { showingTrailSelector = true }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("选择路线")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color.green)
                            .cornerRadius(25)
                        }
                        .padding(.bottom, 20)
                    }
                }
            )
            
            // 导航控制面板
            if selectedTrail != nil {
                NavigationControlPanel(
                    trail: selectedTrail!,
                    isRecording: $isRecording,
                    onStart: { startNavigation() },
                    onStop: { stopNavigation() }
                )
            }
        }
        .navigationTitle("导航")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingTrailSelector = true }) {
                    Image(systemName: "list.bullet")
                }
            }
        }
        .sheet(isPresented: $showingTrailSelector) {
            TrailSelectorView(selectedTrail: $selectedTrail)
                .environmentObject(dataService)
        }
    }
    
    private func startNavigation() {
        isRecording = true
        // 开始记录导航
    }
    
    private func stopNavigation() {
        isRecording = false
        // 停止记录导航
    }
}

// MARK: - 导航控制面板
struct NavigationControlPanel: View {
    let trail: Trail
    @Binding var isRecording: Bool
    let onStart: () -> Void
    let onStop: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            // 路线信息
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(trail.name)
                        .font(.headline)
                        .fontWeight(.medium)
                    
                    HStack {
                        Text(String(format: "%.1f公里", trail.lengthKm))
                        Text("•")
                        Text(formatDuration(trail.estimatedDurationMin))
                        Text("•")
                        Text(trail.difficulty.displayName)
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button("清除") {
                    // 清除路线
                }
                .font(.caption)
                .foregroundColor(.red)
            }
            
            // 导航按钮
            Button(action: {
                if isRecording {
                    onStop()
                } else {
                    onStart()
                }
            }) {
                HStack {
                    Image(systemName: isRecording ? "stop.circle.fill" : "play.circle.fill")
                        .font(.system(size: 24))
                    Text(isRecording ? "停止导航" : "开始导航")
                        .fontWeight(.medium)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(isRecording ? Color.red : Color.green)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        .padding(.horizontal)
        .padding(.bottom, 16)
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

// MARK: - 路线选择器
struct TrailSelectorView: View {
    @Binding var selectedTrail: Trail?
    @EnvironmentObject var dataService: DataService
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        VStack {
            HStack {
                Text("选择路线")
                    .font(.headline)
                    .fontWeight(.medium)
                
                Spacer()
                
                Button("取消") {
                    presentationMode.wrappedValue.dismiss()
                }
            }
            .padding()
            
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(dataService.trails) { trail in
                        Button(action: {
                            selectedTrail = trail
                            presentationMode.wrappedValue.dismiss()
                        }) {
                            HStack(spacing: 12) {
                                // 路线图片
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.green.opacity(0.3))
                                    .frame(width: 60, height: 60)
                                    .overlay(
                                        Image(systemName: "mountain.2")
                                            .font(.system(size: 24))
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
                                
                                if selectedTrail?.id == trail.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(.green)
                                }
                            }
                            .padding()
                            .background(Color(.systemBackground))
                            .cornerRadius(12)
                            .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding()
            }
        }
    }
    
    private var difficultyColor: Color {
        switch selectedTrail?.difficulty {
        case .easy: return .green
        case .moderate: return .orange
        case .hard: return .red
        default: return .gray
        }
    }
}

struct TrailNavigationView_Previews: PreviewProvider {
    static var previews: some View {
        TrailNavigationView()
            .environmentObject(DataService())
    }
}