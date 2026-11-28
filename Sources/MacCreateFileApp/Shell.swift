import Foundation

enum Shell {
    struct Result: Sendable {
        let terminationStatus: Int32
        let output: String

        var isSuccess: Bool { terminationStatus == 0 }
    }

    static func run(_ executable: String, arguments: [String]) async -> Result {
        await Task.detached(priority: .userInitiated) {
            let process = Process()
            let pipe = Pipe()
            process.executableURL = URL(fileURLWithPath: executable)
            process.arguments = arguments
            process.standardOutput = pipe
            process.standardError = pipe

            do {
                try process.run()
                // Drain the pipe before waiting so a full output buffer cannot stall the child.
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                let output = String(decoding: data, as: UTF8.self)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                return Result(terminationStatus: process.terminationStatus, output: output)
            } catch {
                return Result(terminationStatus: -1, output: error.localizedDescription)
            }
        }.value
    }
}
