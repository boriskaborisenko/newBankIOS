import SwiftUI

struct RootTabView: View {
    var body: some View {
        NavigationStack {
            HomeView()
        }
        .tint(Color.brandAccent)
    }
}
