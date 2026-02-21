import SwiftUI
import LocalAuthentication

struct LockScreenView: View {
    @EnvironmentObject private var vm: AppViewModel

    var body: some View {
        ZStack {
            GradientBackground()

            VStack(spacing: 30) {
                Image(systemName: "lock.circle.fill")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 80, height: 80)
                    .foregroundStyle(LinearGradient(colors: [.cyan, .mint], startPoint: .top, endPoint: .bottom))
                    .shadow(color: .cyan.opacity(0.3), radius: 10)

                VStack(spacing: 12) {
                    Text("Budget Pro")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundColor(.primary)

                    Text("Unlock to manage your finances")
                        .font(.system(size: 14))
                        .foregroundColor(.secondary)
                }

                Button {
                    Task { await vm.authenticate() }
                } label: {
                    HStack {
                        Image(systemName: "faceid")
                        Text("Unlock with Face ID")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 14)
                    .background(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing), in: Capsule())
                    .shadow(color: .cyan.opacity(0.3), radius: 8, y: 4)
                }
            }
        }
        .onAppear {
            if vm.isLocked {
                Task { await vm.authenticate() }
            }
        }
    }
}
