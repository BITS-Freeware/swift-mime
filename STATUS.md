# Status

- **Current milestone:** M3 (Encoded words and parameters)
- **Last done:** M3 partial: encoded words (B and Q), MIME body structure parser, RFC 2231 continuation decoding (5eab249). 90 tests pass locally.
- **Next step:** M3: verify RFC 2045-2047/2231 examples, then M4 (text parts: CRLF, quoting/escaping defaults).
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-06: RFC 2231 continuation parameter decoding (5eab249). 90 tests pass.
- 2026-12-06: M3 MIME body structure parser (cf92978). 82 tests pass.
- 2026-12-06: M2 Appendix A fixture structured-value tests (8c73d3a). 58 tests pass.
- 2026-12-06: M2 address-list parser (cd45e47). 14 tests.
- 2026-12-06: M1 header block + 14 tests (e09e791, 54385c1).
- 2026-12-06: M0 skeleton, fixtures, check.sh and CI pushed (0c3f4ac).
