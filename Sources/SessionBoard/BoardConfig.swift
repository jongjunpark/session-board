// 앱과 훅 스크립트가 함께 읽는 설정 — ~/.claude/session-board/config.json
import AppKit

@MainActor
final class BoardConfig: ObservableObject {
    static let shared = BoardConfig()
    static let bgWarnChoices = [5, 10, 15, 20, 30, 60] // 분

    private let path = boardDir + "/config.json"

    // 떠 있는 창의 화면 모드
    enum Appearance: String, CaseIterable {
        case auto, light, dark

        var label: String {
            switch self {
            case .auto: return "자동"
            case .light: return "라이트"
            case .dark: return "다크"
            }
        }

        var nsAppearance: NSAppearance? {
            switch self {
            case .auto: return nil // 시스템 화면 모드와 유리 효과에 맡긴다
            case .light: return NSAppearance(named: .aqua)
            case .dark: return NSAppearance(named: .darkAqua)
            }
        }
    }

    // 백그라운드 작업이 오래 돌면 확인 필요로 올리고 알릴지
    @Published var bgWarnEnabled = true { didSet { save() } }
    // 그 기준 시간이자 "기다리기"로 미루는 시간 (분)
    @Published var bgWarnMinutes = 15 { didSet { save() } }
    @Published var appearance = Appearance.auto { didSet { save() } }

    private var loading = false

    private init() {
        loading = true
        defer { loading = false }
        guard let data = FileManager.default.contents(atPath: path),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        bgWarnEnabled = json["bgWarnEnabled"] as? Bool ?? true
        if let minutes = json["bgWarnMinutes"] as? Int, Self.bgWarnChoices.contains(minutes) {
            bgWarnMinutes = minutes
        }
        if let raw = json["appearance"] as? String, let saved = Appearance(rawValue: raw) { appearance = saved }
    }

    // 스크립트가 읽을 수 있게 파일에 쓴다 (처음 실행 때도 기본값으로 만들어 둔다)
    func save() {
        guard !loading else { return }
        let json: [String: Any] = ["bgWarnEnabled": bgWarnEnabled, "bgWarnMinutes": bgWarnMinutes, "appearance": appearance.rawValue]
        guard let data = try? JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted, .sortedKeys]) else { return }
        try? FileManager.default.createDirectory(atPath: boardDir, withIntermediateDirectories: true)
        try? data.write(to: URL(fileURLWithPath: path), options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: path) // 나만 읽게
    }

    static func label(_ minutes: Int) -> String {
        minutes >= 60 ? "\(minutes / 60)시간" : "\(minutes)분"
    }
}
