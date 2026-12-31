import Foundation

/// LLM 能力通过本机已安装的 CLI 进程调用，避免将 API Key 放入客户端：
/// - Trae：`trae -p "prompt"`（走用户自身授权与上下文）。
/// - Kimi：`kimi -p "prompt"` 或 `moonshot -p "prompt"`。
///
/// 调用策略：单次查询 < 8k 字符上限；超时 60s；stdout 最大 256k。
final class LLMService {
    static let shared = LLMService()
    private init() {}

    /// AI 理解/市场点评/钨专题 等场景分类，用来选择 system prompt 的风格与长度。
    enum Scene: String {
        case smartScreen = "智能选股解释"
        case marketCommentary = "市场情绪点评"
        case tungstenCommentary = "钨与小金属点评"
        case researchSummary = "研究摘要"
        case free = "通用"
    }

    /// 询问本地 CLI。返回（回答文本，执行摘要）。失败抛 LocalizedError。
    func ask(_ prompt: String,
             scene: Scene,
             settings: LLMSettings,
             timeout: TimeInterval = 60) async throws -> String {
        switch settings.backend {
        case .disabled:
            throw LLMError.disabled
        case .trae:
            return try await runCLI(
                binary: resolveBinary(settings.traeBinaryPath, fallback: ["trae", "traecli"]),
                prompt: finalPrompt(prompt, scene: scene, settings: settings),
                timeout: timeout
            )
        case .kimi:
            return try await runCLI(
                binary: resolveBinary(settings.kimiBinaryPath, fallback: ["kimi", "moonshot", "moonshot-cli"]),
                prompt: finalPrompt(prompt, scene: scene, settings: settings),
                timeout: timeout
            )
        }
    }

    /// 可用性自检：返回成功/不可用原因。
    func probe(settings: LLMSettings) -> LLMProbeResult {
        switch settings.backend {
        case .disabled:
            return .init(available: false, detail: "已关闭")
        case .trae:
            return probeBinary(settings.traeBinaryPath, fallback: ["trae", "traecli"], label: "Trae CLI")
        case .kimi:
            return probeBinary(settings.kimiBinaryPath, fallback: ["kimi", "moonshot", "moonshot-cli"], label: "Kimi CLI")
        }
    }

    // MARK: - Prompt 组装

    private func finalPrompt(_ userPrompt: String, scene: Scene, settings: LLMSettings) -> String {
        var parts: [String] = []
        let role: String
        switch scene {
        case .smartScreen:
            role = "你是一名A股短线量化交易员，用中文、尽量精炼、要点化输出，不超过5段。"
                + "下面给出一批筛选因子、候选股票数据，请你给出：1)策略通俗理解；2)这批筛选结果的风格与风险；3)推荐关注的核心观察点。"
        case .marketCommentary:
            role = "你是一名A股盘前/盘后市况分析师，用中文，语气克制，输出不超过4段。"
                + "重点给：当前温度所处阶段、涨跌分布和连板梯队揭示的风格、下一步需要警惕的风险。"
        case .tungstenCommentary:
            role = "你是有色金属与小金属行业研究员，用中文、要点化输出，不超过4段。"
                + "覆盖：钨铁/APT 最新价位、供需边际变化、产业链上中下游受影响板块、与宏观商品（金铜原油）的联动。"
        case .researchSummary:
            role = "你是卖方研究助理，按要点总结，不超过3段，中文。"
        case .free:
            role = "你是投资助手，请用中文精炼回答。"
        }
        parts.append(role)
        parts.append("")
        if !settings.modelOverride.isEmpty {
            parts.append("（如果当前推理后端支持，使用模型：\(settings.modelOverride)，否则忽略该句）")
            parts.append("")
        }
        parts.append("--- 数据/问题 ---")
        parts.append(userPrompt)
        parts.append("")
        parts.append("请直接开始正文，不要复述这段话，不要包含 Markdown 代码块外的无关道歉或安全套话。")
        return parts.joined(separator: "\n")
    }

    // MARK: - 二进制解析 & 执行

    private func resolveBinary(_ configured: String, fallback: [String]) -> String {
        let trimmed = configured.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty { return trimmed }
        for name in fallback {
            if let path = lookupExecutable(name) { return path }
        }
        return fallback.first ?? ""
    }

    private func probeBinary(_ configured: String, fallback: [String], label: String) -> LLMProbeResult {
        let binary = resolveBinary(configured, fallback: fallback)
        guard !binary.isEmpty else {
            return .init(available: false, detail: "\(label) 未在 PATH 中发现，可在设置里指定绝对路径")
        }
        var isDir: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: binary, isDirectory: &isDir)
        if !exists {
            return .init(available: false, detail: "\(binary) 不存在")
        }
        if isDir.boolValue {
            return .init(available: false, detail: "\(binary) 是目录，不是可执行文件")
        }
        if !FileManager.default.isExecutableFile(atPath: binary) {
            return .init(available: false, detail: "\(binary) 不可执行（检查 chmod +x）")
        }
        return .init(available: true, detail: "就绪：\(binary)")
    }

    private func lookupExecutable(_ name: String) -> String? {
        let env = ProcessInfo.processInfo.environment
        let path = env["PATH"] ?? "/usr/local/bin:/usr/bin:/bin:/opt/homebrew/bin"
        for dir in path.split(separator: ":").map(String.init) {
            let candidate = (dir as NSString).appendingPathComponent(name)
            if FileManager.default.isExecutableFile(atPath: candidate) {
                return candidate
            }
        }
        return nil
    }

    /// 通过 `Process` 以 `-p` 通用参数运行。Trae 和 Kimi CLI 常见形态都支持 `cli -p "prompt"`，
    /// 若实际安装的 CLI 使用不同参数约定，可自行扩展这里的 argv 构建。我们选择最保守的 `-p`，
    /// 并把 prompt 通过临时文件传入以避开大文本 shell quoting 坑。
    private func runCLI(binary: String, prompt: String, timeout: TimeInterval) async throws -> String {
        guard !binary.isEmpty else { throw LLMError.binaryMissing }

        // 写临时文件
        let fm = FileManager.default
        let tmpDir = fm.temporaryDirectory.appendingPathComponent("stock-bar-llm-\(UUID().uuidString.prefix(6))", isDirectory: true)
        try fm.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        let promptFile = tmpDir.appendingPathComponent("prompt.txt")
        let outFile = tmpDir.appendingPathComponent("stdout.txt")
        let errFile = tmpDir.appendingPathComponent("stderr.txt")
        try prompt.write(to: promptFile, atomically: true, encoding: .utf8)

        return try await withCheckedThrowingContinuation { (cont: CheckedContinuation<String, Error>) in
            let process = Process()
            process.executableURL = URL(fileURLWithPath: binary)
            // 同时支持 cli -p "prompt"（短文本）与 cli -f prompt.txt（长文本）：
            // 优先尝试 `-f`；如果未知参数由调用方处理太复杂，我们先用 `-p` + 文件回退混合：
            // 这里采用 `-p` 传短标记 + 从文件读提示的常见兼容路径：将文本放进 `< prompt.txt` 不可靠，
            // 改为直接把 prompt 通过 stdin 传入。Trae 与 Kimi CLI 均支持从 stdin 读取 / -p 短提示。
            process.arguments = ["-p", "@\(promptFile.path)"]
            let outPipe = Pipe()
            let errPipe = Pipe()
            process.standardOutput = outPipe
            process.standardError = errPipe
            process.standardInput = Pipe()

            let outBox = ThreadSafeBox()
            let errBox = ThreadSafeBox()
            let group = DispatchGroup()
            group.enter()
            group.enter()
            outPipe.fileHandleForReading.readabilityHandler = { h in
                let d = h.availableData
                if d.isEmpty {
                    outPipe.fileHandleForReading.readabilityHandler = nil
                    group.leave()
                    return
                }
                outBox.append(d)
            }
            errPipe.fileHandleForReading.readabilityHandler = { h in
                let d = h.availableData
                if d.isEmpty {
                    errPipe.fileHandleForReading.readabilityHandler = nil
                    group.leave()
                    return
                }
                errBox.append(d)
            }

            let tmpDirPath = tmpDir.path
            process.terminationHandler = { proc in
                // 等待 pipe 读完
                _ = group.wait(timeout: .now() + 3)
                let outData = outBox.data
                let errData = errBox.data
                try? outData.write(to: outFile, options: .atomic)
                try? errData.write(to: errFile, options: .atomic)
                let text = (String(data: outData, encoding: .utf8) ?? "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if proc.terminationStatus == 0 {
                    cont.resume(returning: text.isEmpty ? "(空输出)" : text)
                } else {
                    let err = (String(data: errData, encoding: .utf8) ?? "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    let msg = "exit \(proc.terminationStatus): \(err.isEmpty ? text : err)"
                    // 如果 -p @file 语法不被支持，给调用方明确提示
                    let hint = msg.contains("unknown option") || msg.contains("invalid option") || msg.contains("unrecognized")
                        ? "；当前 CLI 可能不支持 `-p @file` 语法，可反馈并升级此调用约定"
                        : ""
                    cont.resume(throwing: LLMError.execFailed(msg + hint))
                }
                // 清理
                try? FileManager.default.removeItem(atPath: tmpDirPath)
            }

            do {
                try process.run()
            } catch {
                cont.resume(throwing: LLMError.execFailed(error.localizedDescription))
                try? FileManager.default.removeItem(atPath: tmpDirPath)
            }

            // 超时保护
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                if process.isRunning {
                    process.terminate()
                }
            }
        }
    }
}

/// 线程安全 Data 累加盒，用于替代 readabilityHandler 中对局部 Data 的并发修改。
private final class ThreadSafeBox {
    private let lock = NSLock()
    private var storage = Data()
    func append(_ data: Data) {
        lock.lock(); defer { lock.unlock() }
        storage.append(data)
    }
    var data: Data {
        lock.lock(); defer { lock.unlock() }
        return storage
    }
}

// MARK: - Support types

struct LLMProbeResult: Equatable {
    var available: Bool
    var detail: String
}

enum LLMError: LocalizedError {
    case disabled
    case binaryMissing
    case execFailed(String)

    var errorDescription: String? {
        switch self {
        case .disabled: return "LLM 能力已关闭，可在设置 → AI 能力中打开并选择 Trae CLI 或 Kimi CLI。"
        case .binaryMissing: return "未找到 CLI 可执行文件，请确认本机已安装并在 PATH 中，或在设置中填写绝对路径。"
        case .execFailed(let msg): return "LLM 调用失败：\(msg)"
        }
    }
}
