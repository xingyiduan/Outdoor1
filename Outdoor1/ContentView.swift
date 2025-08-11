//
//  ContentView.swift
//  Outdoor1
//
//  Created by xingyiduan on 2025/8/6.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var dataService = DataService()
    
    var body: some View {
        NavigationView {
            TabView {
                // 探索页面
                ExploreView()
                    .tabItem {
                        Image(systemName: "magnifyingglass")
                        Text("探索")
                    }
                
                // 社区页面
                CommunityView()
                    .tabItem {
                        Image(systemName: "person.2")
                        Text("社区")
                    }
                
                // 导航页面
                TrailNavigationView()
                    .tabItem {
                        Image(systemName: "location")
                        Text("导航")
                    }
                
                // 收藏页面
                SavedView()
                    .tabItem {
                        Image(systemName: "heart")
                        Text("收藏")
                    }
                
                // 个人页面
                ProfileView()
                    .tabItem {
                        Image(systemName: "person.circle")
                        Text("个人")
                    }
            }
            .accentColor(.green)
            .background(Color(.systemBackground))
            .onAppear {
                // 确保TabView有正确的背景色
                UITabBar.appearance().backgroundColor = UIColor.systemBackground
                UITabBar.appearance().isTranslucent = false
            }
        }
        .environmentObject(dataService)
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
