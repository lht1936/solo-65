import Foundation
import CryptoKit

struct Breach: Identifiable, Codable, Equatable {
    let id = UUID()
    let name: String
    let title: String
    let domain: String
    let breachDate: String
    let addedDate: String
    let modifiedDate: String
    let pwnCount: Int
    let description: String
    let logoPath: String
    let dataClasses: [String]
    let isVerified: Bool
    let isFabricated: Bool
    let isSensitive: Bool
    let isRetired: Bool
    let isSpamList: Bool
    
    enum CodingKeys: String, CodingKey {
        case name, title, domain, breachDate, addedDate, modifiedDate
        case pwnCount, description, logoPath, dataClasses
        case isVerified, isFabricated, isSensitive, isRetired, isSpamList
    }
}

struct BreachChecker {
    static let shared = BreachChecker()
    private let baseURL = "https://haveibeenpwned.com/api/v3"
    private let userAgent = "BreachChecker-macOS/1.0"
    
    private let session: URLSession
    
    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        config.httpMaximumConnectionsPerHost = 10
        config.tlsMinimumSupportedProtocolVersion = .TLSv12
        self.session = URLSession(configuration: config)
    }
    
    func checkAccount(_ account: String) async throws -> [Breach] {
        let hash = sha1Hash(string: account.lowercased())
        let prefix = String(hash.prefix(5))
        let suffix = String(hash.dropFirst(5))
        
        guard let url = URL(string: "\(baseURL)/breachedaccount/range/\(prefix)") else {
            throw NSError(domain: "BreachChecker", code: -1, userInfo: [NSLocalizedDescriptionKey: "无效的 URL"])
        }
        
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        
        do {
            let (data, response) = try await session.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw NSError(domain: "BreachChecker", code: -2, userInfo: [NSLocalizedDescriptionKey: "无效的服务器响应"])
            }
            
            if httpResponse.statusCode == 404 {
                return []
            }
            
            guard httpResponse.statusCode == 200 else {
                throw NSError(domain: "BreachChecker", code: httpResponse.statusCode, 
                            userInfo: [NSLocalizedDescriptionKey: "服务器错误: HTTP \(httpResponse.statusCode)"])
            }
            
            return try await parseRangeResponse(data: data, suffix: suffix.uppercased())
        } catch {
            if let urlError = error as? URLError {
                switch urlError.code {
                case .secureConnectionFailed:
                    throw NSError(domain: "BreachChecker", code: -100, 
                                userInfo: [NSLocalizedDescriptionKey: "TLS 安全连接失败，请检查网络连接或稍后重试"])
                case .cannotConnectToHost:
                    throw NSError(domain: "BreachChecker", code: -101, 
                                userInfo: [NSLocalizedDescriptionKey: "无法连接到服务器，请检查网络连接"])
                case .timedOut:
                    throw NSError(domain: "BreachChecker", code: -102, 
                                userInfo: [NSLocalizedDescriptionKey: "连接超时，请稍后重试"])
                case .notConnectedToInternet:
                    throw NSError(domain: "BreachChecker", code: -103, 
                                userInfo: [NSLocalizedDescriptionKey: "没有网络连接"])
                default:
                    throw NSError(domain: "BreachChecker", code: urlError.code.rawValue, 
                                userInfo: [NSLocalizedDescriptionKey: "网络错误: \(urlError.localizedDescription)"])
                }
            }
            throw error
        }
    }
    
    func getBreachDetails(name: String) async throws -> Breach {
        guard let url = URL(string: "\(baseURL)/breach/\(name)") else {
            throw NSError(domain: "BreachChecker", code: -1, userInfo: [NSLocalizedDescriptionKey: "无效的 URL"])
        }
        
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw NSError(domain: "BreachChecker", code: -2, userInfo: [NSLocalizedDescriptionKey: "获取泄露详情失败"])
        }
        
        return try JSONDecoder().decode(Breach.self, from: data)
    }
    
    private func parseRangeResponse(data: Data, suffix: String) async throws -> [Breach] {
        guard let text = String(data: data, encoding: .utf8) else {
            throw NSError(domain: "BreachChecker", code: -3, userInfo: [NSLocalizedDescriptionKey: "无效的服务器响应数据"])
        }
        
        var breaches: [Breach] = []
        let lines = text.components(separatedBy: .newlines)
        
        for line in lines {
            let parts = line.components(separatedBy: ":")
            guard parts.count == 2 else { continue }
            
            let lineSuffix = parts[0].trimmingCharacters(in: .whitespaces)
            if lineSuffix == suffix {
                let names = parts[1].components(separatedBy: ",")
                for name in names {
                    let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmedName.isEmpty {
                        do {
                            let breach = try await getBreachDetails(name: trimmedName)
                            breaches.append(breach)
                        } catch {
                            print("Warning: Could not fetch details for breach \(trimmedName): \(error)")
                        }
                    }
                }
            }
        }
        
        return breaches
    }
    
    private func sha1Hash(string: String) -> String {
        let data = Data(string.utf8)
        let hash = Insecure.SHA1.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }
}
