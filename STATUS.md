# Status

- **Current milestone:** M2 (Structured headers)
- **Last done:** M1 (header block) + M2 partial: addresses (cd45e47), date-time, message IDs, References, Received, and structured `HeaderValue` wiring (6538434). 52 tests pass locally.
- **Next step:** Subject/Comments/Keywords parsers + RFC 5322 Appendix A examples for addresses/dates/received + section-3 grammar valid/invalid tests; then commit.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-06: M2 addresses/dates/message-IDs/Received/HeaderValue (6538434). 52 tests pass.
- 2026-12-06: M2 address-list parser (cd45e47). 14 tests.
- 2026-12-06: M1 header block + 14 tests (e09e791, 54385c1).
- 2026-12-06: M0 skeleton, fixtures, check.sh and CI pushed (0c3f4ac).
