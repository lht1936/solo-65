import SwiftUI

struct MonitorView: View {
    @StateObject private var monitorManager = MonitorManager.shared
    @State private var newAccount: String = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("泄露事件监控")
                .font(.title)
                .fontWeight(.bold)
            
            Text("监控账号，当检测到新的泄露事件时自动发送邮件告警")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            HStack(spacing: 12) {
                TextField("添加邮箱或手机号", text: $newAccount)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: .infinity)
                
                Button(action: {
                    monitorManager.addAccount(newAccount)
                    newAccount = ""
                }) {
                    Image(systemName: "plus.circle.fill")
                    Text("添加")
                }
                .buttonStyle(.borderedProminent)
                .disabled(newAccount.isEmpty)
            }
            
            HStack(spacing: 12) {
                Button(action: {
                    if monitorManager.isMonitoring {
                        monitorManager.stopMonitoring()
                    } else {
                        monitorManager.startMonitoring()
                    }
                }) {
                    if monitorManager.isMonitoring {
                        Image(systemName: "stop.fill")
                        Text("停止监控")
                    } else {
                        Image(systemName: "play.fill")
                        Text("开始监控")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(monitorManager.isMonitoring ? .red : .green)
                .disabled(monitorManager.monitoredAccounts.isEmpty)
                
                Button(action: {
                    Task {
                        await monitorManager.checkAllAccounts()
                    }
                }) {
                    Image(systemName: "arrow.clockwise")
                    Text("立即检查")
                }
                .buttonStyle(.bordered)
                .disabled(monitorManager.monitoredAccounts.isEmpty || monitorManager.isMonitoring)
                
                Spacer()
                
                if let lastCheck = monitorManager.lastCheckDate {
                    Text("上次检查: \(formatDate(lastCheck))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("监控账号 (\(monitorManager.monitoredAccounts.count))")
                    .font(.headline)
                
                if monitorManager.monitoredAccounts.isEmpty {
                    Text("暂无监控账号，请添加需要监控的邮箱或手机号")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 20)
                } else {
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(monitorManager.monitoredAccounts, id: \.self) { account in
                                HStack {
                                    Image(systemName: monitorManager.isMonitoring ? "eye.fill" : "eye")
                                        .foregroundColor(monitorManager.isMonitoring ? .green : .secondary)
                                    Text(account)
                                    Spacer()
                                    Button(action: {
                                        monitorManager.removeAccount(account)
                                    }) {
                                        Image(systemName: "trash")
                                            .foregroundColor(.red)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(8)
                                .background(Color.gray.opacity(0.05))
                                .cornerRadius(6)
                            }
                        }
                    }
                    .frame(maxHeight: 150)
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("监控日志")
                    .font(.headline)
                
                if monitorManager.monitorLogs.isEmpty {
                    Text("暂无日志")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 20)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(monitorManager.monitorLogs, id: \.self) { log in
                                Text(log)
                                    .font(.caption)
                                    .foregroundColor(log.contains("⚠️") ? .red : log.contains("✓") ? .green : log.contains("❌") ? .orange : .secondary)
                            }
                        }
                    }
                    .frame(maxHeight: 200)
                    .padding(8)
                    .background(Color.black.opacity(0.02))
                    .cornerRadius(8)
                }
            }
            
            Spacer()
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }
}
