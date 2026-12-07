import AppKit
import DictatorSetup
import HarnessCore

struct AISetupSnippets: Equatable {
    let executable: String
    let claudeCode: String
    let mcpServers: String
    let doctor: String

    init(executable: String) {
        self.executable = executable
        claudeCode = DictatorGuide.claudeCommand(executable: executable)
        mcpServers = DictatorGuide.mcpServersJSON(executable: executable)
        doctor = DictatorBundle.doctorCommand(executable: executable)
    }

    static var current: AISetupSnippets {
        return AISetupSnippets(executable: DictatorBundle.executable(appBundle: Bundle.main.bundleURL, executableDirectory: Bundle.main.executableURL?.deletingLastPathComponent()))
    }

    var guide: String {
        return DictatorGuide.text(executable: executable)
    }
}
