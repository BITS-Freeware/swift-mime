# Roadmap

Goal: `swift-mime` 0.1.0, a dependency-free Swift library (5.10+, macOS 13+, iOS 16+, Linux) that parses and writes email messages as RFC 5322 and the MIME RFCs define them, with identical behavior on every platform.

Fixed choices: Swift Package Manager only; one library product, `MIME`; no dependencies outside the Swift standard library and Foundation; MIT license; `scripts/check.sh` runs exactly what CI runs (`ubuntu-latest` and `macos-latest`, free on public repositories). The parser works on bytes (`[UInt8]` or any contiguous UTF-8 buffer), not `String`, because real mail mixes charsets and bare 8-bit bytes. Every parsed header and every MIME part keeps the byte range it came from, so the original message can always be rebuilt exactly. Parsing is lenient (it accepts what real mail clients send, records each deviation as a warning, and only fails on input that has no sensible reading); writing is strict (output always conforms to RFC 5322 and RFC 2045, with lines of at most 78 characters where the RFC allows folding). Charset decoding covers UTF-8, US-ASCII, ISO-8859-1 to 16, Windows-1250 to 1258 and UTF-16 through tables generated into Swift by a script in `scripts/` (Foundation's charset support differs on Linux); an unknown charset keeps the raw bytes and says so. Limits on header count, line length, part count and nesting depth are configurable, so a hostile message fails fast.

Oracles:
- Every example in RFC 5322 Appendix A, RFC 2045, RFC 2046 (section 5.1.1's multipart example included), RFC 2047 section 8, and RFC 2231, typed into tests with the RFC and section in each test name.
- Every grammar rule of RFC 5322 section 3 and the obsolete syntax of section 4 (accepted on input, never written), each with valid and invalid cases.
- Round trips: for seeded random messages (nested multiparts, every transfer encoding, folded and encoded headers), writing then parsing gives an equal message, and parsing then rebuilding from the kept byte ranges gives the original bytes exactly.
- Robustness: for seeded random mutations of the RFC examples (truncation, bad boundaries, bad encodings, stray 8-bit bytes), the parser never crashes, never hangs, and always returns either a message or an error.
- Test messages are written by hand or generated; never real mail, and only `example.com`, `example.org` and names like `alice` and `bob`.

## M0: Skeleton and CI
Package `MIME`, `scripts/check.sh` (swift build, swift test), `.github/workflows/ci.yml` on `ubuntu-latest` and `macos-latest`, and a `Tests/Fixtures/` folder with each RFC example as a file and a `SOURCE.md` naming the RFC and section of each.
Done when: `scripts/check.sh` passes locally and on CI.

## M1: Header block
Splitting a message into the header block and body (CRLF and bare LF line ends), unfolding, raw header fields with byte ranges, and the obsolete syntax.
Done when: unit tests cover folding, unfolding, every line-end style, and the RFC 5322 section 2.2 and 4.5 rules.

## M2: Structured headers
Addresses (`mailbox`, `group`, `address-list`, display names with quoted strings and comments, `obs-` forms), message IDs (`Message-ID`, `In-Reply-To`, `References`), dates (`date-time` with obsolete zones, to and from `Date`), `Received`, and `Subject`, `Comments` and `Keywords`.
Done when: every RFC 5322 Appendix A example parses to the expected values, and each grammar rule in section 3 has valid and invalid tests.

## M3: Encoded words and parameters
RFC 2047 encoded words (B and Q, in `text`, `phrase` and `comment` positions only, as the RFC restricts them), RFC 2231 parameter continuations, charsets and languages, and `Content-Type` and `Content-Disposition` with their parameters; the charset tables.
Done when: every RFC 2047 section 8 and RFC 2231 example passes, and each supported charset has a decoding test.

## M4: MIME bodies
`Content-Transfer-Encoding` (7bit, 8bit, binary, quoted-printable, base64) both ways; multipart parsing for every RFC 2046 subtype (mixed, alternative, digest with its `message/rfc822` default, related, parallel), with preamble and epilogue; `message/rfc822` nesting; attachments with filenames from either `Content-Disposition` or `Content-Type`, `name` included; and the limits from Fixed choices.
Done when: every RFC 2045 and 2046 example passes, the byte-range round trip holds for 10,000 seeded random messages, and the robustness property holds for 10,000 seeded mutations.

## M5: Writing
A builder for new messages (plain text, HTML with a text alternative, attachments, inline parts with `Content-ID`), header folding at 78 characters, encoded words only where needed, transfer-encoding choice by content, unique boundaries, and `Date` and `Message-ID` generation through injectable clocks and random sources so tests are deterministic.
Done when: the write-then-parse round trip holds for 10,000 seeded random messages, and every written test message passes the strict grammar checks from M2.

## M6: Performance
A benchmark (parse 1,000 generated messages totalling 100 MB, headers only and full; record the times and peak memory in `docs/PERF.md`) with a quick mode in `scripts/check.sh`.
Done when: the benchmark runs in `scripts/check.sh` and `docs/PERF.md` records the numbers.

## M7: Documentation and 0.1.0
README API guide with examples verified against the real API by a test, `CHANGELOG.md`, and tag `v0.1.0`.
Done when: the tag is pushed on a commit whose CI is green on both platforms. Then list "Move to BITS-Freeware" under Needs the Maintainer.

## M8: Close the gaps and 0.1.1
A review on 2026-12-07 found that several earlier "Done when" lines are not fully met. Finish each of these, with a test that fails before the fix where it is a bug:
1. **RFC 5322 Appendix A:** only A.1.1 and A.1.2 have tests. Add a fixture and a test for every example in A.1 to A.6 (A.1.3, A.2.1 to A.2.3, A.3, A.4, A.5, A.6.1 to A.6.3), each checking the parsed addresses, IDs, dates and warnings, with the obsolete forms of A.6 accepted.
2. **RFC 2047 section 8:** add every example from that section (the "Keith Moore" and "Patrik Fältström" headers and the encoded-word display table) with the addresses in them replaced by `example.com` ones (the repository never holds real email addresses), and check the decoded text exactly, including that whitespace between adjacent encoded words is dropped and other whitespace kept.
3. **RFC 2231 charsets:** parameter continuations decode only UTF-8 and ISO-8859-1, through Foundation. Route them through the generated charset tables like encoded words, so every supported charset works and an unknown one keeps the raw bytes with a warning.
4. **UTF-16:** the Fixed choices list UTF-16 and the tables lack it. Add UTF-16, UTF-16BE and UTF-16LE (byte order mark honored), with tests.
5. **Byte-exact rebuild:** add the property the Oracles describe: for seeded random multipart messages (nested multiparts, every transfer encoding, folded and encoded headers), rebuilding the message from the kept byte ranges of its headers and parts gives the original bytes exactly.
6. **Real write-then-parse round trip:** the 10,000-message round trip builds only a single text body and compares the raw bytes with themselves. Generate varied messages (HTML alternative, attachments, inline parts, non-ASCII subjects and names, every transfer encoding) and check that the parsed headers, decoded bodies, filenames and structure equal what was built.
7. **Grammar coverage:** add valid and invalid tests for every remaining RFC 5322 section 3 rule (including `quoted-string`, `comment` nesting, `atom`/`dot-atom`, `phrase`, `unstructured`, and each date-time part), and for each section 4 obsolete form, accepted on input with a warning and never written.
8. **STATUS.md:** rewrite the header so it states the real current milestone, and keep it current.
Done when: all eight are met with real test output recorded in `STATUS.md`, `CHANGELOG.md` has a 0.1.1 entry, and tag `v0.1.1` is pushed on a commit whose CI is green on both platforms. Then "Move to BITS-Freeware" stays under Needs the Maintainer.
