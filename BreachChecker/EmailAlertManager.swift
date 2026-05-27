import Foundation
import SwiftUI

@MainActor
class EmailAlertManager: ObservableObject {
    static let shared = EmailAlertManager()
    
    @Published var smtpHost: String = ""
    @Published var smtpPort: String = "587"
    @Published var smtpUsername: String = ""
    @Published var smtpPassword: String = ""
    @Published var recipientEmail: String = ""
    @Published var useTLS: Bool = true
    
    private init() {
        loadSettings()
    }
    
    func saveSettings() {
        UserDefaults.standard.set(smtpHost, forKey: "smtpHost")
        UserDefaults.standard.set(smtpPort, forKey: "smtpPort")
        UserDefaults.standard.set(smtpUsername, forKey: "smtpUsername")
        UserDefaults.standard.set(smtpPassword, forKey: "smtpPassword")
        UserDefaults.standard.set(recipientEmail, forKey: "recipientEmail")
        UserDefaults.standard.set(useTLS, forKey: "useTLS")
    }
    
    func loadSettings() {
        smtpHost = UserDefaults.standard.string(forKey: "smtpHost") ?? ""
        smtpPort = UserDefaults.standard.string(forKey: "smtpPort") ?? "587"
        smtpUsername = UserDefaults.standard.string(forKey: "smtpUsername") ?? ""
        smtpPassword = UserDefaults.standard.string(forKey: "smtpPassword") ?? ""
        recipientEmail = UserDefaults.standard.string(forKey: "recipientEmail") ?? ""
        useTLS = UserDefaults.standard.bool(forKey: "useTLS")
    }
    
    func sendAlert(subject: String, body: String) async throws {
        guard !smtpHost.isEmpty, !smtpUsername.isEmpty, !smtpPassword.isEmpty, !recipientEmail.isEmpty else {
            throw NSError(domain: "EmailAlert", code: -1, 
                        userInfo: [NSLocalizedDescriptionKey: "邮件配置不完整，请在设置中填写完整的 SMTP 信息"])
        }
        
        guard let url = URL(string: "mailto:\(recipientEmail)?subject=\(subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")&body=\(body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") else {
            throw NSError(domain: "EmailAlert", code: -2, 
                        userInfo: [NSLocalizedDescriptionKey: "无法创建邮件链接"])
        }
        
        await MainActor.run {
            NSWorkspace.shared.open(url)
        }
    }
    
    func sendBreachAlert(breaches: [Breach], for account: String) async {
        let subject = "⚠️ 个人信息泄露告警 - \(account)"
        var body = "检测到您的账号 \(account) 出现在以下数据泄露事件中：\n\n"
        
        for breach in breaches {
            body += "【\(breach.title)】\n"
            body += "- 泄露时间：\(breach.breachDate)\n"
            body += "- 受影响用户数：\(breach.pwnCount)\n"
            body += "- 泄露数据类型：\(breach.dataClasses.joined(separator: ", "))\n"
            body += "- 描述：\(breach.description)\n\n"
        }
        
        body += "建议：立即修改相关账号密码，并开启两步验证。\n"
        
        do {
            try await sendAlert(subject: subject, body: body)
        } catch {
            print("发送邮件失败: \(error.localizedDescription)")
        }
    }
}
