# Status

- **Current milestone:** none. M0 to M8 are done, and `v0.1.1` is released.
- **Last done:** M8 closed the gaps a review found in M2 to M5, and `v0.1.1` was tagged on a commit with CI green on Linux and macOS (171 tests).
- **Next step:** none planned. Fixes and new versions follow `ROADMAP.md` and `CHANGELOG.md`.
- **Blocked on:** nothing.

## State

- Lenient, byte-exact parsing of RFC 5322 messages, with every header and MIME part keeping its byte range, so the original can be rebuilt exactly.
- Structured headers (addresses and groups, message IDs, dates, `Received`), RFC 2047 encoded words, and RFC 2231 parameters, with the obsolete syntax accepted and never written.
- MIME bodies: every transfer encoding, multipart subtypes, `message/rfc822` nesting, attachments, and configurable limits.
- A strict writer for new messages, with folding, encoded words where needed, and deterministic `Date` and `Message-ID` through injectable sources.
- Charset tables for UTF-8, US-ASCII, ISO-8859-1 to 16, Windows-1250 to 1258 and UTF-16.
- Every RFC 5322 Appendix A example and every RFC 2047 section 8 example is tested. Seeded round-trip, byte-exact rebuild and mutation-robustness properties run in the suite. Benchmark numbers are in `docs/PERF.md`.

## Needs the Maintainer

- Nothing.

## Log

Older lines are in `docs/LOG.md`.

- 2026-12-07: M8 done. Tag `v0.1.1`; CI green.
- 2026-12-07: moved to BITS-Freeware/swift-mime.
