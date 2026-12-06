# Status

- **Current milestone:** M2 (Structured headers)
- **Last done:** M1 (header block) + M2 partial: addresses (cd45e47), date-time, message IDs, References, Received, and structured `HeaderValue` wiring (6538434). 52 tests pass locally.
- **Next step:** Section 3 grammar valid/invalid tests (addresses, dates, message-IDs, received, subject); then commit.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-06: M2 Appendix A fixture structured-value tests (8c73d3a). 58 tests pass.
- 2026-12-06: M2 address-list parser (cd45e47). 14 tests.
- 2026-12-06: M1 header block + 14 tests (e09e791, 54385c1).
- 2026-12-06: M0 skeleton, fixtures, check.sh and CI pushed (0c3f4ac).
