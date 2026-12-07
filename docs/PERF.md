# Performance

Quick mode runs in `scripts/check.sh` (5 MB, 100 messages). Full mode: `swift run Benchmark` (~96 MB, 1600 messages).

## Full run (~96 MB, 1600 messages)

| Mode | Seconds | Peak memory |
|------|---------|-------------|
| Headers only (Message.parse) | 0.311 s | 115 MB |
| Full (Message.parse + BodyParser.parse) | 0.314 s | 115 MB |

## Quick mode (5 MB, 100 messages)

- headers only: 0.020 s
- full: 0.020 s
- peak memory: 16 MB
