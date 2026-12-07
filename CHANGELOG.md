# Changelog

## 0.1.0 (2026-12-06)

Initial release.

- RFC 5322 parser with structured headers (From/To/Date/Message-ID/References/Received/Subject/charset/content-type).
- RFC 2047 encoded words (decode and encode).
- RFC 2231 parameter decoding.
- MIME multipart parser (`BodyParser.parse`) with `message/rfc822` nesting, transfer-encoding decode, and `fullyDecoded()`.
- `MessageBuilder` for strict-output message writing; recursive multipart builder.
- 124 tests across grammar, round-trip, robustness, RFC examples.
- Benchmark executable (`swift run Benchmark`) and `docs/PERF.md`.
