# 0001 — Unfolding semantics

## Context

RFC 5322 section 2.2.3 and 3.6.6 describe folding (a CRLF followed by WSP)
but the exact inverse — unfolding — is ambiguous: does the CRLF plus the
following WSP run collapse to a single space, or is the WSP kept verbatim?

## Decision

Unfolding removes the CRLF and replaces the following run of WSP (space or
tab) with a single space. The `HeaderField.value` string is additionally
trimmed of leading and trailing WSP. The exact original bytes (including the
folding) are always recoverable from `Message.raw` and the field's byte
ranges, so this choice only affects the convenience `value` string, not
byte-exactness.

## Consequences

- Folded headers read as a single logical value with word boundaries
  preserved, which is what consumers expect.
- Empty folds (obsolete `obs-fws`) are skipped rather than producing stray
  spaces.
- Byte-exact round-tripping is unaffected because it relies on `raw` and the
  byte ranges, not on `value`.
