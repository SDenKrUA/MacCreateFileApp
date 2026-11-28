import Foundation

@main
struct ShellTests {
    @MainActor
    static func main() async {
        let success = await Shell.run("/usr/bin/printf", arguments: ["%s", "Привіт, Finder"])
        precondition(success.isSuccess && success.output == "Привіт, Finder", "Preserve UTF-8 output and arguments")

        let failure = await Shell.run("/bin/sh", arguments: ["-c", "printf 'stdout'; printf 'stderr' >&2; exit 7"])
        precondition(failure.terminationStatus == 7, "Preserve the command's exit status")
        precondition(failure.output.contains("stdout") && failure.output.contains("stderr"), "Capture both output streams")

        let missing = await Shell.run("/does-not-exist/mac-create-file-test", arguments: [])
        precondition(!missing.isSuccess && !missing.output.isEmpty, "Report launch failures")

        let largeOutput = await Shell.run("/usr/bin/head", arguments: ["-c", "262144", "/dev/zero"])
        precondition(largeOutput.isSuccess && largeOutput.output.utf8.count == 262144, "Drain output larger than a pipe buffer")

        let probe = MainActorProbe()
        let marker = Task { @MainActor in probe.responded = true }
        let delayed = await Shell.run("/bin/sleep", arguments: ["0.2"])
        precondition(delayed.isSuccess && probe.responded, "Keep the main actor responsive during a command")
        await marker.value

        print("Shell tests passed: UTF-8, exit status, stderr, launch failure, large output, main actor responsiveness.")
    }
}

@MainActor
private final class MainActorProbe {
    var responded = false
}
