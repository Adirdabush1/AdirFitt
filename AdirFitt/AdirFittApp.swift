import SwiftUI

@main
struct AdirFittApp: App {
    @StateObject private var foodStore = FoodStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(foodStore)
        }
    }
}
