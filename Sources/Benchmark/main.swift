import Foundation
import MIME
#if !os(Linux)
import Darwin
#endif

// Benchmark: parse N messages totalling ~100 MB, headers-only and full.
// In quick mode, N is small enough to run in CI (~a few seconds).

let args = CommandLine.arguments
let quick = args.contains("--quick")
let targetBytes: Int
let targetMessages: Int
if quick {
  targetBytes = 5_000_000
  targetMessages = 100
} else {
  targetBytes = 100_000_000
  targetMessages = 1600
}

func fillerBody(_ n: Int, seed: Int) -> [UInt8] {
  var out = [UInt8]()
  out.reserveCapacity(n)
  var v = UInt32(seed) ^ 0x51ED1234
  while out.count < n {
    v = v &* 1103515245 &+ 12345
    let ch = [UInt8](String(v % 256 > 32 ? "lorem ipsum dolor sit amet consectetur adipiscing elit sed do" : "lorem").utf8)
    out.append(contentsOf: ch)
    if out.count > n { out.removeLast(out.count - n) }
  }
  return out
}

func genMessage(seed: Int, size: Int) -> [UInt8] {
  let rand = SeededRandom(seed: UInt64(seed))
  let body = fillerBody(max(0, size - 256), seed: seed)
  let builder = MessageBuilder(
    from: "alice\(seed)@example.com",
    to: "bob\(seed)@example.com",
    subject: "Message \(seed) with some filler subject text",
    messageId: "msg-\(seed)@example.com",
    date: Date(timeIntervalSince1970: TimeInterval(seed % 1_000_000)),
    clock: BenchClock(),
    random: rand,
    textBody: String(decoding: body, as: UTF8.self)
  )
  return builder.build()
}

final class BenchClock: Clock {
  func now() -> Date { Date(timeIntervalSince1970: 1_700_000_000) }
}

final class SeededRandom: RandomSource {
  var state: UInt64
  init(seed: UInt64) { state = seed }
  func randomToken(_ length: Int) -> String {
    var out = ""
    for _ in 0..<length {
      state = state &* 6364136223846793005 &+ 1442695040888963407
      let n = state % 36
      let ni = Int(n)
      if ni < 10 { out.append(Character(Unicode.Scalar(48 + ni)!)) } else { out.append(Character(Unicode.Scalar(97 + (ni - 10))!)) }
    }
    return out
  }
}

// Generate messages
print("Generating messages...")
var messages: [[UInt8]] = []
var total = 0
var seed = 1
while total < targetBytes && messages.count < targetMessages {
  // grow to fill remaining bytes across remaining slots
  let remaining = targetBytes - total
  let remainingSlots = targetMessages - messages.count
  let size = min(60_000, remaining / remainingSlots + 1024)
  let m = genMessage(seed: seed, size: size)
  total += m.count
  messages.append(m)
  seed += 1
}
print("Generated \(messages.count) messages totalling \(total) bytes")

// Headers-only
let headersStart = Date()
for m in messages {
  _ = try Message.parse(m)
}
let headersTime = Date().timeIntervalSince(headersStart)

// Full parse
let fullStart = Date()
for m in messages {
  let msg = try Message.parse(m)
  _ = try BodyParser.parse(msg)
}
let fullTime = Date().timeIntervalSince(fullStart)

let peak = peakMemoryBytes()
print("messages=\(messages.count) bytes=\(total)")
print("headers_only_seconds=\(String(format: "%.3f", headersTime))")
print("full_seconds=\(String(format: "%.3f", fullTime))")
print("peak_memory_bytes=\(peak)")

func peakMemoryBytes() -> UInt64 {
  #if os(Linux)
  if let raw = try? String(contentsOfFile: "/proc/self/status", encoding: .utf8) {
    for line in raw.split(separator: "\n") {
      if line.hasPrefix("VmRSS:") {
        let parts = line.split(whereSeparator: { $0 == " " || $0 == "\t" })
        if parts.count >= 2, let kb = UInt64(parts[1]) {
          return kb * 1024
        }
      }
    }
  }
  return 0
  #else
  var ru = rusage()
  getrusage(RUSAGE_SELF, &ru)
  #if os(Linux)
  return UInt64(ru.ru_maxrss) * 1024
  #else
  return UInt64(ru.ru_maxrss)
  #endif
  #endif
}
