# Fixture sources

Each fixture is a real or clearly-labeled message example. The two RFC 5322
files are taken from the RFC's Appendix A; the `synthetic-*` files are
hand-written test messages that exercise the features the later milestones
parse (folding, multipart, encoded words, parameter continuations). All test
data uses only `example.com` / `example.org` and names like `alice`, `bob`,
`mary` and `john`, as the RFCs do.

| File | Source |
| --- | --- |
| `rfc5322-A.1.1.eml` | RFC 5322 Appendix A.1.1 — a simple message: From, To, Subject and a short body. |
| `rfc5322-A.1.2.eml` | RFC 5322 Appendix A.1.2 — a reply with a longer body. |
| `synthetic-folded-subject.eml` | Synthetic — a Subject header folded across two lines (RFC 5322 section 2.2.3). |
| `synthetic-multipart-mixed.eml` | Synthetic — a `multipart/mixed` message with a text part and a base64 attachment (RFC 2045 section 5.1.1). |
| `synthetic-encoded-words.eml` | Synthetic — `=?utf-8?B?...?=` encoded-word From and Subject headers (RFC 2047 section 4). |
| `synthetic-param-continuations.eml` | Synthetic — a `filename*` parameter split into continuations (RFC 2231 section 4). |

Line endings in the fixtures are CRLF, as real mail uses them.
