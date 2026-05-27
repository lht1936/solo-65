import Foundation
import SwiftUI

@MainActor
class MonitorManager: ObservableObject {
    static let shared = MonitorManager()
    
    @Published var monitoredAccounts: [String] = []
    @Published var isMonitoring: Bool = false
    @Published var checkInterval: Double = 3600
    @Published var lastCheckDate: Date?
    @Published var monitorLogs: [String] = []
    
    private var monitorTask: Task<Void, Never>?
    private var knownBreaches: [String: Set<String>] = [:]
    
    private init() {
        loadMonitoredAccounts()
    }
    
    func addAccount(_ account: String) {
        let trimmed = account.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !monitoredAccounts.contains(trimmed) else { return }
        monitoredAccounts.append(trimmed)
        knownBreaches[trimmed] = []
        saveMonitoredAccounts()
        addLog("已添加监控账号: \(trimmed)")
    }
    
    func removeAccount(_ account: String) {
        monitoredAccounts.removeAll { $0 == account }
        knownBreaches.removeValue(forKey: account)
        saveMonitoredAccounts()
        addLog("已移除监控账号: \(account)")
    }
    
    func startMonitoring() {
        guard !isMonitoring, !monitoredAccounts.isEmpty else { return }
        isMonitoring = true
        addLog("监控已启动，检查间隔：\(Int(checkInterval / 60)) 分钟")
        
        monitorTask = Task {
            while !Task.isCancelled {
                await checkAllAccounts()
                try? await Task.sleep(nanoseconds: UInt64(checkInterval * 1_000_000_000))
            }
        }
    }
    
    func stopMonitoring() {
        isMonitoring = false
        monitorTask?.cancel()
        monitorTask = nil
        addLog("监控已停止")
    }
    
    func checkAllAccounts() async {
        addLog("开始检查监控账号...")
        lastCheckDate = Date()
        
        for account in monitoredAccounts {
            do {
                let breaches = try await BreachChecker.shared.checkAccount(account)
                let newBreaches = breaches.filter { breach in
                    !(knownBreaches[account]?.contains(breach.name) ?? false)
                }
                
                if !newBreaches.isEmpty {
                    addLog("⚠️ 账号 \(account) 发现 \(newBreaches.count) 个新的泄露事件！")
                    for breach in newBreaches {
                        knownBreaches[account]?.insert(breach.name)
                        addLog("  - \(breach.title) (\(breach.breachDate))")
                    }
                    
                    await EmailAlertManager.shared.sendBreachAlert(breaches: newBreaches, for: account)
                } else {
                    addLog("✓ 账号 \(account) 无新泄露")
                }
            } catch {
                addLog("❌ 检查账号 \(account) 失败: \(error.localizedDescription)")
            }
        }
        
        addLog("检查完成")
    }
    
    private func addLog(_ message: String) {
        let timestamp = DateFormatter.localizedString(from: Date(), dateStyle: .short, timeStyle: .medium)
        monitorLogs.insert("[\(timestamp)] \(message)", at: 0)
        if monitorLogs.count > 100 {
            monitorLogs.removeLast()
        }
    }
    
    private func saveMonitoredAccounts() {
        UserDefaults.standard.set(monitoredAccounts, forKey: "monitoredAccounts")
    }
    
    private func loadMonitoredAccounts() {
        monitoredAccounts = UserDefaults.standard.stringArray(forKey: "monitoredAccounts") ?? []
        for account in monitoredAccounts {
            knownBreaches[account] = []
        }
    }
}
