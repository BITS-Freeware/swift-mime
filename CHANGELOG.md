# Changelog

## 0.1.1 (2026-12-07)

M8 close-out: every RFC example, parser/writer gap and rebuild property.

- RFC 5322 Appendix A fixtures and tests (A.1.1–A.6.3), including obsolete forms.
- RFC 2047 section 8 encoded-word examples (decoded text, encoded-word whitespace handling).
- RFC 2231 parameter continuations now decode through the shared charset tables (all supported charsets, unknown kept raw with a warning).
- UTF-16, UTF-16BE and UTF-16LE (byte order mark honored) added to the charset tables.
- Byte-exact rebuild property test: seeded random nested multipart messages rebuild to the original bytes from byte ranges.
- Write-then-parse round trip over varied messages (HTML alternatives, attachments, inline parts, non-ASCII subjects/names, every transfer encoding).
- Grammar coverage for quoted-string, comment nesting, atom/dot-atom, phrase, unstructured, date-time parts and section 4 obsolete forms.
- 171 tests.

## 0.1.0 (2026-12-06)

Initial release.

- RFC 5322 parser with structured headers (From/To/Date/Message-ID/References/Received/Subject/charset/content-type).
- RFC 2047 encoded words (decode and encode).
- RFC 2231 parameter decoding.
- MIME multipart parser (`BodyParser.parse`) with `message/rfc822` nesting, transfer-encoding decode, and `fullyDecoded()`.
- `MessageBuilder` for strict-output message writing; recursive multipart builder.
- 124 tests across grammar, round-trip, robustness, RFC examples.
- Benchmark executable (`swift run Benchmark`) and `docs/PERF.md`.
