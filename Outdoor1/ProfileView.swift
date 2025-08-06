import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var dataService: DataService
    @State private var showingSettings = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // 用户信息头部
                UserProfileHeader(user: dataService.currentUser)
                
                // 关注统计
                FollowStatsView()
                
                // 路线日记
                TrailJournalView()
                
                // 活动统计
                ActivityStatsView()
                
                // 设置选项
                SettingsOptionsView(showingSettings: $showingSettings)
            }
            .padding()
        }
        .navigationTitle("个人主页")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingSettings.toggle() }) {
                    Image(systemName: "gearshape")
                }
            }
        }
    }
}

// MARK: - 用户信息头部
struct UserProfileHeader: View {
    let user: User?
    
    var body: some View {
        VStack(spacing: 16) {
            // 头像
            Circle()
                .fill(Color.green.opacity(0.3))
                .frame(width: 80, height: 80)
                .overlay(
                    Image(systemName: "person.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.green)
                )
            
            // 用户信息
            VStack(spacing: 4) {
                Text(user?.fullName ?? "用户")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text(user?.location ?? "未知位置")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(16)
    }
}

// MARK: - 关注统计
struct FollowStatsView: View {
    var body: some View {
        HStack(spacing: 40) {
            VStack(spacing: 4) {
                Text("关注者")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("--")
                    .font(.headline)
                    .fontWeight(.medium)
            }
            
            VStack(spacing: 4) {
                Text("关注中")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("--")
                    .font(.headline)
                    .fontWeight(.medium)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - 路线日记
struct TrailJournalView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("构建你的路线日记")
                .font(.headline)
                .fontWeight(.medium)
            
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.green.opacity(0.1))
                    .frame(height: 120)
                
                HStack(spacing: 16) {
                    // 第一张图片
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.green.opacity(0.3))
                        .frame(width: 80, height: 80)
                        .overlay(
                            Image(systemName: "mountain.2")
                                .font(.system(size: 30))
                                .foregroundColor(.green)
                        )
                    
                    // 第二张图片（重叠效果）
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.blue.opacity(0.3))
                        .frame(width: 80, height: 80)
                        .overlay(
                            Image(systemName: "person.walking")
                                .font(.system(size: 30))
                                .foregroundColor(.blue)
                        )
                        .offset(x: -20, y: 10)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("开始导航后，你可以查看")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Text("月度、年度或全时段的个人趋势")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
                .padding()
            }
        }
    }
}

// MARK: - 活动统计
struct ActivityStatsView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("活动统计")
                .font(.headline)
                .fontWeight(.medium)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
                StatCard(title: "总徒步距离", value: "0公里", icon: "figure.walk", color: .green)
                StatCard(title: "总徒步时长", value: "0小时", icon: "clock", color: .blue)
                StatCard(title: "总爬升高度", value: "0米", icon: "arrow.up", color: .orange)
                StatCard(title: "完成路线", value: "0条", icon: "checkmark.circle", color: .purple)
            }
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(color)
                
                Spacer()
            }
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - 设置选项
struct SettingsOptionsView: View {
    @Binding var showingSettings: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            SettingsRow(title: "账户设置", icon: "person.circle", action: {})
            SettingsRow(title: "隐私设置", icon: "lock", action: {})
            SettingsRow(title: "通知设置", icon: "bell", action: {})
            SettingsRow(title: "帮助与反馈", icon: "questionmark.circle", action: {})
            SettingsRow(title: "关于我们", icon: "info.circle", action: {})
        }
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

struct SettingsRow: View {
    let title: String
    let icon: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(.green)
                    .frame(width: 24)
                
                Text(title)
                    .font(.body)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct ProfileView_Previews: PreviewProvider {
    static var previews: some View {
        ProfileView()
            .environmentObject(DataService())
    }
} 