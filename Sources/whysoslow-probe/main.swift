import Foundation
import WhySoSlowCore

// Prints one snapshot and what WhySoSlow would say about it.
let snapshot = await SnapshotCollector().snapshot()
var diagnoser = Diagnoser()
diagnoser.add(snapshot)

let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
encoder.dateEncodingStrategy = .iso8601
print(String(decoding: try encoder.encode(snapshot), as: UTF8.self))
print("\n--- findings ---")
for f in diagnoser.findings() { print("[\(f.severity)] \(f.headline) \(f.detail)") }
if diagnoser.findings().isEmpty { print("(none)") }
if let f = diagnoser.frontmost() { print("In front: \(f.appName) — \(f.verdict)") }
