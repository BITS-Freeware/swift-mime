# swift-mime

Email messages for Swift: a pure-Swift parser and writer for the Internet Message Format (RFC 5322) and MIME (RFC 2045 to 2047, 2231), with structured headers, address lists, dates, encoded words, multipart trees and attachments. It is forgiving on input, strict on output, and never loses a byte of the original. No dependencies. Works on macOS, iOS and Linux.

License: MIT. See `ROADMAP.md` and `STATUS.md` for development status.

## Example: parse a message

```swift
import MIME

let bytes: [UInt8] = Array("From: alice@example.com\r\nSubject: Hello\r\n\r\nBody".utf8)
let message = try Message.parse(bytes)
for field in message.headers {
    print("\(field.name): \(field.value)")        // raw unfolded value
    print("  structured: \(field.structuredValue)") // typed decode
}
```

## Example: a multipart tree

```swift
import MIME

let message = try Message.parse(bytes)
let part = try BodyParser.parse(message)
if part.mimeType.hasPrefix("multipart/") {
    for sub in part.subparts ?? [] {
        print("sub\(sub.mimeType), \(sub.body.count) bytes")
    }
}
```

## Example: build a message

```swift
import MIME

let builder = MessageBuilder(
    from: "alice@example.com",
    to: "bob@example.com",
    subject: "Hello",
    textBody: "Hi Bob\r\n"
)
let bytes = builder.build()
```

## Example: encoded words and charset decode

```swift
import MIME

let decoded = try EncodedWord.decode("=?UTF-8?Q?Hello?=")
let re = EncodedWord.encode("Grüße", charset: "utf-8")
let bytes = Array("From: a@example.com\r\nContent-Type: text/plain\r\nContent-Transfer-Encoding: base64\r\n\r\nSGVsbG8=".utf8)
let part = try BodyParser.parse(try Message.parse(bytes))
let body = try part.decodedBody()         // "Hello"
```

## API summary

- `Message.parse(_ bytes:)` — parse an RFC 5322 message. Never throws on well-formed input for `.text` fallbacks.
- `BodyParser.parse(_ message:)` / `BodyParser.parse(_ body:headers:)` — walk multipart trees, return a `MIMEPart` tree.
- `HeaderField.structuredValue` — typed view over From/To/Date/Message-ID/References/Received/Subject.
- `MessageBuilder` and `MessageBuilderPart.buildMultipart(...)` — strict-output message writer.
- `EncodedWord.decode` / `EncodedWord.encode` — RFC 2047 encoded words.
- `MIMELimits` — pass limits to `BodyParser.parse` to bound parsing work.
- `TransferEncoding.decode/encode` — base64 and quoted-printable.

## Performance

See `docs/PERF.md`. Quick mode (5 MB) runs in `scripts/check.sh`.
