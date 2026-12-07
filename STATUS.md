# Status

- **Current milestone:** M8 (close the gaps and 0.1.1)
- **Last done:** M8 item 6 (write-then-parse, varied messages incl. multipart/alternative and attachments, 163 tests pass).
- **Next step:** M8 item 7 (grammar coverage: quoted-string, comment nesting, atom/dot-atom, phrase, unstructured, date-time parts, and section-4 obsolete forms) — new tests next.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing until M8 is done; then the move to BITS-Freeware.

## Log

- 2026-12-07: M8 item 6 write-then-parse. 163 tests pass.
- 2026-12-07: M8 item 5 byte-range rebuild property (nested multipart, every CTE, folded/encoded headers). 162 tests pass.
- 2026-12-07: M8 RFC 2231 charsets via shared decode table + windows-1252 continuation test. 160 tests pass.
- 2026-12-07: M8 RFC 2047 section 8 examples (encoded-word decode + address parse). 154 tests pass.
- 2026-12-07: M8 RFC 5322 Appendix A fixtures+tests, obsolete-form acceptance in address parser (comments/folding inside addresses, empty group lists). 140 tests pass.
- 2026-12-06: M7 readme/changelog + readme test. 130 tests pass.
- 2026-12-06: M6 benchmark + PERF.md. 124 tests pass.
- 2026-12-06: M5 HTML-alt test + strict-grammar round-trip. 124 tests pass.
- 2026-12-06: M5 round-trip tests. 123 tests pass.
- 2026-12-06: M5 multipart builder. 122 tests pass.
- 2026-12-06: M5 header folding + fold tests. 120 tests pass.
- 2026-12-06: M5 encoded-word writer. 117 tests pass.
- 2026-12-06: M5 MessageBuilder skeleton + round-trip test. 113 tests pass.
- 2026-12-06: M4 RFC 2046 subtype coverage (digest/related/parallel). 112 tests pass.
- 2026-12-06: M4 Done-when gate (10k round-trips + 10k mutations). 109 tests pass.
- 2026-12-06: M4 RFC 2045 example test. 107 tests pass.
- 2026-12-06: M4 configurable limits. 106 tests pass.
- 2026-12-06: M4 filename from Content-Disposition header. 105 tests pass.
- 2026-12-06: M4 preamble/epilogue parsing. 104 tests pass.
- 2026-12-06: M4 message/rfc822 nesting. 103 tests pass.
- 2026-12-06: M4 missing-boundary error handling test. 102 tests pass.
- 2026-12-06: M4 fullyDecoded body helper + base64 attachment test. 101 tests pass.
- 2026-12-06: M4 transfer encodings (base64, quoted-printable, x-uuencode). 99 tests pass.
- 2026-12-06: M3 per-charset decoding test (26 charsets). 92 tests pass.
- 2026-12-06: M3 charset tables + RFC 2047 examples. 91 tests pass.
- 2026-12-06: RFC 2231 continuation parameter decoding (5eab249). 90 tests pass.
- 2026-12-06: M3 MIME body structure parser (cf92978). 82 tests pass.
- 2026-12-06: M2 Appendix A fixture structured-value tests (8c73d3a). 58 tests pass.
- 2026-12-06: M2 address-list parser (cd45e47). 14 tests.
- 2026-12-06: M1 header block + 14 tests (e09e791, 54385c1).
- 2026-12-06: M0 skeleton, fixtures, check.sh and CI pushed (0c3f4ac).

## Push log
