import SwiftUI

struct CheckView: View {
    @State private var accountInput: String = ""
    @State private var isChecking: Bool = false
    @State private var checkResult: [Breach] = []
    @State private var errorMessage: String?
    @State private var hasChecked: Bool = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("个人信息泄露检测")
                .font(.title)
                .fontWeight(.bold)
            
            Text("输入邮箱或手机号，检查是否出现在公开数据泄露事件中")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            HStack(spacing: 12) {
                TextField("邮箱地址或手机号", text: $accountInput)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: .infinity)
                    .disabled(isChecking)
                
                Button(action: {
                    Task {
                        await checkAccount()
                    }
                }) {
                    if isChecking {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Text("开始检查")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(accountInput.isEmpty || isChecking)
            }
            
            if let error = errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text(error)
                        .foregroundColor(.orange)
                }
                .padding()
                .background(Color.orange.opacity(0.1))
                .cornerRadius(8)
            }
            
            if hasChecked {
                if checkResult.isEmpty {
                    HStack {
                        Image(systemName: "checkmark.shield.fill")
                            .foregroundColor(.green)
                            .font(.system(size: 24))
                        VStack(alignment: .leading) {
                            Text("安全！")
                                .font(.headline)
                                .foregroundColor(.green)
                            Text("未检测到该账号出现在公开数据泄露事件中")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(8)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Image(systemName: "exclamationmark.shield.fill")
                                .foregroundColor(.red)
                                .font(.system(size: 24))
                            VStack(alignment: .leading) {
                                Text("检测到 \(checkResult.count) 个泄露事件")
                                    .font(.headline)
                                    .foregroundColor(.red)
                                Text("该账号出现在以下数据泄露事件中，请尽快修改密码！")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        ScrollView {
                            VStack(spacing: 12) {
                                ForEach(checkResult) { breach in
                                    BreachCard(breach: breach)
                                }
                            }
                        }
                        .frame(maxHeight: 400)
                    }
                }
            }
            
            Spacer()
            
            HStack {
                Image(systemName: "lock.shield")
                    .foregroundColor(.secondary)
                Text("使用 k-anonymity 技术保护您的隐私，仅发送密码哈希的前 5 位")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    private func checkAccount() async {
        isChecking = true
        errorMessage = nil
        hasChecked = false
        checkResult = []
        
        do {
            checkResult = try await BreachChecker.shared.checkAccount(accountInput)
            hasChecked = true
        } catch {
            errorMessage = "检查失败: \(error.localizedDescription)"
        }
        
        isChecking = false
    }
}

struct BreachCard: View {
    let breach: Breach
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(breach.title)
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                if breach.isVerified {
                    Text("已验证")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.red.opacity(0.2))
                        .foregroundColor(.red)
                        .cornerRadius(4)
                }
            }
            
            HStack(spacing: 16) {
                Label(breach.breachDate, systemImage: "calendar")
                Label("\(formatNumber(breach.pwnCount)) 用户", systemImage: "person.2")
            }
            .font(.caption)
            .foregroundColor(.secondary)
            
            Text("泄露数据: \(breach.dataClasses.joined(separator: ", "))")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(breach.description)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
        }
        .padding(12)
        .background(Color.red.opacity(0.05))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.red.opacity(0.2), lineWidth: 1)
        )
    }
    
    private func formatNumber(_ number: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: number)) ?? "\(number)"
    }
}
