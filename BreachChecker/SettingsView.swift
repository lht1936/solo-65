import SwiftUI

struct SettingsView: View {
    @StateObject private var emailManager = EmailAlertManager.shared
    @StateObject private var monitorManager = MonitorManager.shared
    @State private var showSavedAlert = false
    @State private var testEmailStatus: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("设置")
                .font(.title)
                .fontWeight(.bold)
            
            Form {
                Section(header: Text("邮件告警配置").font(.headline)) {
                    TextField("SMTP 服务器地址", text: $emailManager.smtpHost)
                        .textFieldStyle(.roundedBorder)
                    
                    HStack {
                        TextField("SMTP 端口", text: $emailManager.smtpPort)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 120)
                        
                        Toggle("使用 TLS", isOn: $emailManager.useTLS)
                    }
                    
                    TextField("SMTP 用户名", text: $emailManager.smtpUsername)
                        .textFieldStyle(.roundedBorder)
                    
                    SecureField("SMTP 密码", text: $emailManager.smtpPassword)
                        .textFieldStyle(.roundedBorder)
                    
                    TextField("告警收件邮箱", text: $emailManager.recipientEmail)
                        .textFieldStyle(.roundedBorder)
                    
                    HStack {
                        Button("保存设置") {
                            emailManager.saveSettings()
                            showSavedAlert = true
                        }
                        .buttonStyle(.borderedProminent)
                        
                        Button("测试邮件") {
                            Task {
                                do {
                                    try await emailManager.sendAlert(
                                        subject: "BreachChecker 测试邮件",
                                        body: "这是一封测试邮件，确认您的邮件配置正常工作。"
                                    )
                                    testEmailStatus = "已打开邮件客户端，请发送测试邮件"
                                } catch {
                                    testEmailStatus = "测试失败: \(error.localizedDescription)"
                                }
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                    
                    if let status = testEmailStatus {
                        Text(status)
                            .font(.caption)
                            .foregroundColor(status.contains("失败") ? .red : .green)
                    }
                }
                
                Section(header: Text("监控设置").font(.headline)) {
                    Picker("检查间隔", selection: $monitorManager.checkInterval) {
                        Text("30 分钟").tag(Double(1800))
                        Text("1 小时").tag(Double(3600))
                        Text("6 小时").tag(Double(21600))
                        Text("12 小时").tag(Double(43200))
                        Text("24 小时").tag(Double(86400))
                    }
                    .pickerStyle(.segmented)
                    
                    Text("监控将按照设定的间隔自动检查是否有新的泄露事件")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Section(header: Text("关于").font(.headline)) {
                    HStack {
                        Image(systemName: "info.circle")
                        Text("BreachChecker v1.0")
                        Spacer()
                        Text("使用 HaveIBeenPwned API")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Link("HaveIBeenPwned 官网", destination: URL(string: "https://haveibeenpwned.com")!)
                        .font(.caption)
                }
            }
            .formStyle(.grouped)
            
            Spacer()
        }
        .alert("设置已保存", isPresented: $showSavedAlert) {
            Button("确定", role: .cancel) { }
        } message: {
            Text("邮件告警配置已保存")
        }
    }
}
