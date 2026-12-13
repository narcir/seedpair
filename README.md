# SeedPair

[![SeedPair CI](https://github.com/narcir/seedpair/actions/workflows/ci.yml/badge.svg)](https://github.com/narcir/seedpair/actions/workflows/ci.yml)

**先核对两组实验能否一一配对，再算指标差异。** SeedPair 是一个 MoonBit 库，提供离线网页和命令行入口。两者调用同一套 MoonBit 实现。

[下载离线网页](https://github.com/narcir/seedpair/releases/latest/download/SeedPair.html) · [运行示例](cmd/demo/main.mbt) · [库接口](pkg.generated.mbti) · [English quick start](#english-quick-start)

## 用样例看懂一次比较

下载 `SeedPair.html` 并用现代浏览器打开，无需服务器或安装依赖。网页内置合成样例，数据留在本机。可粘贴两份 UTF-8 CSV，或点击两边的「选择 CSV」。配对列和指标列必须在两份文件中都存在。

| 操作 | 应看到的结果 |
| --- | --- |
| 打开完整示例 | 候选表行序不同，按 `dataset,seed` 配成 6 对。平均改善 1 分，4 胜、1 平、1 负 |
| 点击「查看缺失示例」 | 两表各有 6 行，但基线独有 B/01，候选独有 B/04，暂停汇总 |
| 勾选「仅比较交集」 | 保留 5 对。平均改善 1 分，各组等权平均改善 0.75 分 |
| 导出 JSON | 得到配对设置、逐对原值、改善量、未配对键和汇总，保留完整数值精度 |

如果未配对的运行恰好是失败或超时记录，只看交集就可能误导。先核对原因。页面最多显示前 500 对明细、每侧前 100 个未匹配键。用命令行的 `--json` 可在暂停汇总时导出全部未匹配键。

## 用 MoonBit 运行

安装 [MoonBit 工具链](https://www.moonbitlang.com/download/)。开发与 CI 采用 `moonc v1.0.0-rc2+ca74ebe6d`。库仅依赖标准库。

```sh
git clone https://github.com/narcir/seedpair.git
cd seedpair
moon run cmd/demo
```

这个示例按工作负载和随机种子比较延迟，越低越好。三次搜索各省 2 毫秒，一次导出慢了 4 毫秒。按运行次数等权，平均省 0.5 毫秒。按工作负载等权，平均慢了 1 毫秒。两种权重回答不同问题，应依据实际使用频率选择。

[示例源码](cmd/demo/main.mbt) 展示了怎样从同一模块下的包调用库。在 `moon.pkg` 里导入 `"narcir/seedpair"` 后，核心调用如下。

```moonbit
let comparison = @seedpair.compare(
  "seed,ms\n01,12\n02,10",
  "seed,ms\n02,11\n01,9",
  keys=["seed"],
  metric="ms",
  lower=true,
)
match comparison {
  Err(reason) => println(reason)
  Ok(report) =>
    match report.summary {
      None => println("Check unmatched keys")
      Some(s) => println(s.mean)
    }
}
```

## 命令行和网页构建

两个客户端都需要先编译 JavaScript 引擎。构建脚本只用 Node.js 内置模块，开发环境为 Node.js 22。安装到自定义路径时，令 `MOON_HOME` 指向包含 `bin` 和 `lib/core` 的工具链目录。

```sh
moon build --target js --release
node bin/seedpair.cjs examples/baseline.csv examples/candidate.csv --keys dataset,seed
node bin/seedpair.cjs examples/baseline.csv examples/incomplete.csv --keys dataset,seed --intersection --json
node scripts/build-web.cjs
```

网页输出到 `dist/SeedPair.html`。命令行参数可用 `--help` 查看。默认键为 `seed`，指标为 `score`，越高越好。可用 `--metric` 指定指标，用 `--lower` 表示越低越好。退出码 0 表示已汇总，1 表示参数、文件或数据无效，2 表示配对不完整或没有共同记录。

## 如何解读输出

- **行与列**　支持列顺序变化、UTF-8 BOM、引号字段、双引号转义及引号内换行。语法错误按物理行定位，数据错误按非空记录编号定位，表头为 1。所有列名必须非空且唯一。两端空白会被去除，大小写和前导零保留。网页与命令行用英文逗号区分键列，含逗号的键列名应直接使用库接口。
- **配对**　键以字符串数组序列化。这样 `["x,y","z"]` 与 `["x","y,z"]` 有不同的索引。重复键、空键、字段数量不一致、非有限指标和差值溢出会返回错误。配对顺序以基线为准。
- **改善量**　默认取候选值减基线值，越低越好的指标则反向相减。单位与输入相同。胜、平、负用浮点差值与零直接比较。均值使用补偿求和，中位数在副本上排序。
- **分组**　有多个键列时，按第一列分组。总体均值给予每对相同权重，`macro_mean` 给予每个有配对的组相同权重。没有交集时不生成统计量。
- **双侧符号检验**　剔除平局后，若各对符号独立，且在零假设下正负号等可能，则胜数服从二项分布。设非平局数为 n，胜负数中较小者为 k。取二项分布从 0 到 k 的累计概率乘 2，上限为 1。此检验只考察符号，不衡量改善幅度。n 为 0 或超过 1000 时 `sign_p` 为 `null`。共享数据或重复测量可能引入相关性，配对键相同本身不能证明独立性。
- **规模**　输入在内存中解析。散列对齐之后，汇总需要排序。工具适合实验记录表，大文件请先考虑可用内存。

## 开发与复现

```sh
moon check
moon build
moon test
moon test --target js
moon build --target js --release
node tests/bridge.cjs
node tests/cli.cjs
node scripts/build-web.cjs
```

[CI](.github/workflows/ci.yml) 执行编译、测试、示例与离线打包。核心逻辑位于 [CSV 解析](csv.mbt)、[数据校验](runs.mbt)、[配对](audit.mbt)、[统计](stats.mbt) 和 [分组](groups.mbt)。[桥接层](bridge/bridge.mbt) 将可选值显式转成 JSON 数值、对象或 `null`。

## English quick start

SeedPair matches two UTF-8 CSV exports by a tuple of run identifiers and audits missing keys before computing paired gains. Download [SeedPair.html](https://github.com/narcir/seedpair/releases/latest/download/SeedPair.html) for the offline Chinese UI, or run `moon run cmd/demo` from a checkout. For the English CLI, run `moon build --target js --release` and `node bin/seedpair.cjs --help`. Strict mismatches exit with code 2. Use `--intersection` only when excluding unmatched runs is justified.

## 来源与许可

新编写的实现，未移植其他项目。设计、实现、测试与文档由 OpenAI Codex 生成并经过自动化测试，网页还使用内置样例进行了交互检查。样例均为合成数据。

项目源代码采用 [MIT 许可](LICENSE)。编译后的网页包含 [MoonBit 标准库](https://github.com/moonbitlang/core) 生成的代码，构建脚本会将对应版本的 Apache-2.0 许可及第三方声明嵌入页面底部。
