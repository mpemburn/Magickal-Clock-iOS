import SwiftUI

struct SplashScreenView: View {
    let isLoadingComplete: Bool

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            Image("MagickalClockSplash")
                .resizable()
                .scaledToFit()
                .ignoresSafeArea()
        }
        .opacity(isLoadingComplete ? 0 : 1)
    }
}
