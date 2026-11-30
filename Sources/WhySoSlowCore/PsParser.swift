import Foundation
/// Parses `ps -axo pid=,ppid=,pcpu=,rss=,comm=`. rss is in KiB; comm is the rest of the line.
public func parsePs(_ output: String) -> [ProcessSample] {
    output.split(separator: "\n").compactMap { line in
        let parts = line.split(separator: " ", maxSplits: 4, omittingEmptySubsequences: true)
        guard parts.count == 5,
              let pid = Int32(parts[0]), let ppid = Int32(parts[1]),
              let cpu = Double(parts[2]), let rss = UInt64(parts[3]) else { return nil }
        return ProcessSample(pid: pid, ppid: ppid, cpuPercent: cpu, rssBytes: rss * 1024,
                             path: String(parts[4]).trimmingCharacters(in: .whitespaces))
    }
}

/// The last path component, which is how `ps` and Activity Monitor name a process.
func executableName(_ path: String) -> String {
    path.split(separator: "/").last.map(String.init) ?? path
}
