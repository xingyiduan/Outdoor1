import SwiftUI
import MapKit

struct MapDetailView: View {
    let trail: Trail
    @EnvironmentObject var dataService: DataService
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 39.9042, longitude: 116.4074), // 默认北京坐标
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    @State private var showingElevationProfile = false
    @State private var trackPoints: [GPXTrackPoint] = []
    @State private var isLoadingGPX = false
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        VStack(spacing: 0) {
            // 地图视图
            ZStack {
                Map(coordinateRegion: $region, showsUserLocation: false, userTrackingMode: .none, annotationItems: [trail]) { trail in
                    MapAnnotation(coordinate: getTrailCenter()) {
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
                
                // 轨迹线覆盖层 - 使用GeometryReader来正确定位
                if trackPoints.count > 1 {
                    GeometryReader { geometry in
                        Path { path in
                            // 优化：只处理有效的坐标点
                            let validPoints = trackPoints.filter { coordinate in
                                coordinate.latitude != 0 && coordinate.longitude != 0
                            }
                            
                            let points = validPoints.map { coordinate in
                                // 将地理坐标转换为屏幕坐标
                                let latRatio = (coordinate.latitude - region.center.latitude) / region.span.latitudeDelta
                                let lngRatio = (coordinate.longitude - region.center.longitude) / region.span.longitudeDelta
                                
                                let x = geometry.size.width * 0.5 + lngRatio * geometry.size.width * 0.5
                                let y = geometry.size.height * 0.5 - latRatio * geometry.size.height * 0.5
                                
                                return CGPoint(x: x, y: y)
                            }
                            
                            // 绘制轨迹线
                            if let firstPoint = points.first {
                                path.move(to: firstPoint)
                                for point in points.dropFirst() {
                                    path.addLine(to: point)
                                }
                            }
                        }
                        .stroke(Color.green, lineWidth: 4)
                        .opacity(0.8)
                        .animation(.easeInOut(duration: 0.3), value: trackPoints.count)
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
                            Image(systemName: "square.3.layers.3d")
                                .font(.system(size: 16))
                                .foregroundColor(.white)
                                .padding(8)
                                .background(Color.black.opacity(0.6))
                                .clipShape(Circle())
                        }
                        
                        // 3D按钮
                        Button(action: {}) {
                            Text("3D")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.black.opacity(0.6))
                                .cornerRadius(8)
                        }
                    }
                    .padding()
                    
                    Spacer()
                    
                    // 自定义按钮
                    HStack {
                        Button(action: {}) {
                            HStack {
                                Image(systemName: "pencil")
                                Text("自定义")
                            }
                            .font(.caption)
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.6))
                            .cornerRadius(8)
                        }
                        
                        Spacer()
                    }
                    .padding()
                }
            )
            
            // 路线信息卡片
            TrailInfoCard(trail: trail)
            
            // 海拔图
            ElevationProfileView(trail: trail)
            
            // 操作按钮
            MapActionButtonsView(trail: trail)
        }
        .navigationTitle("地图详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("关闭") {
                    presentationMode.wrappedValue.dismiss()
                }
            }
        }
        .onAppear {
            // 页面加载时获取GPX数据并更新地图区域
            // 使用DispatchQueue.main.async避免在视图更新期间修改状态
            DispatchQueue.main.async {
                loadGPXData()
            }
        }
    }
}

// MARK: - 路线信息卡片
struct TrailInfoCard: View {
    let trail: Trail
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(trail.name)
                    .font(.headline)
                    .fontWeight(.medium)
                
                HStack {
                    Text(String(format: "%.2f公里", trail.lengthKm))
                    Text("•")
                    Text("\(trail.elevationGainM)米爬升")
                    Text("•")
                    Text(formatDuration(trail.estimatedDurationMin))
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
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        .padding(.horizontal)
        .padding(.top, 8)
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

// MARK: - 海拔图组件
struct ElevationProfileView: View {
    let trail: Trail
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("海拔图")
                .font(.headline)
                .padding(.horizontal)
            
            // 简化的海拔图
            ZStack {
                Rectangle()
                    .fill(Color.green.opacity(0.2))
                    .frame(height: 100)
                
                // 海拔曲线
                Path { path in
                    let width = UIScreen.main.bounds.width - 32
                    let height: CGFloat = 80
                    let points = generateElevationPoints()
                    
                    path.move(to: CGPoint(x: 0, y: height - points[0] * height))
                    
                    for i in 1..<points.count {
                        let x = CGFloat(i) / CGFloat(points.count - 1) * width
                        let y = height - points[i] * height
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
                .stroke(Color.green, lineWidth: 2)
                
                // 距离标记
                HStack {
                    Text("0公里")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(String(format: "%.1f公里", trail.lengthKm))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)
                
                // 海拔标记
                VStack {
                    Text("\(trail.elevationGainM)米")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text("0米")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.leading)
            }
            .padding(.horizontal)
        }
    }
    
    private func generateElevationPoints() -> [Double] {
        // 生成模拟的海拔数据点
        let count = 20
        var points: [Double] = []
        
        for i in 0..<count {
            let progress = Double(i) / Double(count - 1)
            let elevation = sin(progress * .pi) * 0.8 + 0.2
            points.append(elevation)
        }
        
        return points
    }
}

// MARK: - 地图操作按钮组件
struct MapActionButtonsView: View {
    let trail: Trail
    
    var body: some View {
        HStack(spacing: 12) {
            Button(action: {}) {
                HStack {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.system(size: 20))
                    Text("下载")
                        .fontWeight(.medium)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.green)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            
            Button(action: {}) {
                HStack {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 20))
                    Text("开始")
                        .fontWeight(.medium)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color(.systemGray6))
                .foregroundColor(.primary)
                .cornerRadius(12)
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 16)
    }
}

// MARK: - 扩展Trail以支持MapKit
extension Trail {
    var coordinate: CLLocationCoordinate2D {
        // 如果有GPX轨迹数据，使用轨迹的中心点
        if let trackPoints = gpxTrackPoints, !trackPoints.isEmpty {
            let avgLat = trackPoints.map { $0.latitude }.reduce(0, +) / Double(trackPoints.count)
            let avgLng = trackPoints.map { $0.longitude }.reduce(0, +) / Double(trackPoints.count)
            return CLLocationCoordinate2D(latitude: avgLat, longitude: avgLng)
        }
        // 否则返回默认的北京坐标
        return CLLocationCoordinate2D(latitude: 39.9042, longitude: 116.4074)
    }
}

// MARK: - 地图视图扩展
extension MapDetailView {
    /// 获取路线的中心点坐标
    private func getTrailCenter() -> CLLocationCoordinate2D {
        return trail.coordinate
    }
    
    /// 加载GPX轨迹数据
    private func loadGPXData() {
        guard !isLoadingGPX else { return }
        isLoadingGPX = true
        
        print("🗺️ MapDetailView: 开始加载路线 \(trail.id) 的GPX数据")
        
        Task {
            // 获取GPX轨迹信息
            if let gpxInfo = await dataService.fetchTrailGPXInfo(trailId: trail.id) {
                print("🗺️ MapDetailView: 获取到GPX信息: \(gpxInfo.fileName)")
                
                // 下载并解析GPX文件
                if let points = await dataService.downloadAndParseGPX(downloadUrl: gpxInfo.downloadUrl) {
                    print("🗺️ MapDetailView: 解析到 \(points.count) 个轨迹点")
                    
                    await MainActor.run {
                        self.trackPoints = points
                        print("🗺️ MapDetailView: 轨迹点已更新，数量: \(points.count)")
                        
                        // 延迟更新地图区域，避免在视图更新期间修改状态
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            self.region = calculateMapRegion()
                            print("🗺️ MapDetailView: 地图区域已更新")
                        }
                    }
                } else {
                    print("❌ MapDetailView: 下载或解析GPX文件失败")
                }
            } else {
                print("❌ MapDetailView: 获取GPX信息失败")
            }
            
            await MainActor.run {
                self.isLoadingGPX = false
            }
        }
    }
    
    /// 计算地图显示区域
    private func calculateMapRegion() -> MKCoordinateRegion {
        if trackPoints.count > 1 {
            let lats = trackPoints.map { $0.latitude }
            let lngs = trackPoints.map { $0.longitude }
            
            let centerLat = (lats.max()! + lats.min()!) / 2
            let centerLng = (lngs.max()! + lngs.min()!) / 2
            let center = CLLocationCoordinate2D(latitude: centerLat, longitude: centerLng)
            
            let latDelta = (lats.max()! - lats.min()!) * 1.2 // 增加20%边距
            let lngDelta = (lngs.max()! - lngs.min()!) * 1.2
            
            let span = MKCoordinateSpan(
                latitudeDelta: max(latDelta, 0.01), // 最小0.01度
                longitudeDelta: max(lngDelta, 0.01)
            )
            
            return MKCoordinateRegion(center: center, span: span)
        }
        
        // 默认区域
        return MKCoordinateRegion(
            center: trail.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )
    }
}

struct MapDetailView_Previews: PreviewProvider {
    static var previews: some View {
        MapDetailView(trail: Trail(
            name: "香山红叶观赏路线",
            description: "这是一条经典的香山红叶观赏路线",
            locationText: "北京市海淀区香山公园",
            lengthKm: 3.2,
            elevationGainM: 150,
            estimatedDurationMin: 90,
            difficulty: .easy,
            averageRating: 4.5,
            ratingCount: 128
        ))
        .environmentObject(DataService())
    }
}
