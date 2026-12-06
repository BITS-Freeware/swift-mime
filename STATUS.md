# Status

- **Current milestone:** M1 (Header block)
- **Last done:** M0 green on CI (both platforms). M1 implemented: header/body split (CRLF + bare LF), unfolding, `HeaderField` with byte ranges, obsolete folds. 16 tests pass locally.
- **Next step:** push M1, confirm CI green, then start M2 (structured headers).
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-06: M1 header block (split, folding, byte ranges, obsolete folds) + 14 tests (e09e791, 54385c1).
- 2026-12-06: M0 skeleton, fixtures, check.sh and CI pushed (0c3f4ac). `scripts/check.sh` passes locally (Xcode toolchain).
- 2026-12-06: repository set up with README, AGENTS, ROADMAP and STATUS.
