# SeedPair

A MoonBit library for comparing two experiment exports by explicit run keys.
Development is in progress. The fixtures in `examples/` are synthetic.

两份结果表的行数相同，实验就能一一对比吗？试试把 `examples/baseline.csv` 与
`examples/incomplete.csv` 放在一起。两边各有六行，但 B 组少了种子 01，多了 04。
SeedPair 的设计目标是把这样的差异呈现在汇总数字之前。

## Data contract

- Provide two CSVs with headers. Select one or more key columns and one numeric metric.
- Match by the tuple of trimmed key strings. Leading zeros matter. Input order does not.
- Reject ambiguous duplicates. List unmatched keys on both sides. Require an explicit opt-in to summarize only the intersection.
- Orient each difference so positive always means an improvement. Choose higher or lower as the preferred direction.
- Keep input local. Use only synthetic data in this repository.

For `examples/baseline.csv` and `examples/candidate.csv`, key by `dataset,seed`
and maximize `score`. The six paired changes in baseline order should be
`+2, +1, +3, +1, 0, -1`, with mean gain 1.

## Development

This project is developed with OpenAI Codex, including design, implementation, tests and documentation.
The source is released under the [MIT license](LICENSE).
