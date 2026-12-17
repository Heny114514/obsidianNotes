---
title: All You Need is DAG 阅读报告
authors: Idit Keidar, Eleftherios Kokoris-Kogias, Oded Naor, Alexander Spiegelman
venue: PODC 2021
tags:
  - BFT
  - DAG
  - asynchronous-consensus
  - atomic-broadcast
  - paper-note
source: "[[BFT拜占庭共识/papers/[PODC'21] (26) All You Need is DAG.pdf]]"
created: 2026-07-15
---

# All You Need is DAG 阅读报告

论文：[[BFT拜占庭共识/papers/[PODC'21] (26) All You Need is DAG.pdf]]

## 1. 一句话总结

这篇论文提出 **DAG-Rider**：一个异步 Byzantine Atomic Broadcast（BAB）协议。它把协议拆成两层：

1. **通信层**：所有节点通过可靠广播构建一个结构化 DAG；
2. **排序层**：节点只观察本地 DAG，借助每个 wave 一次的公共随机币选 leader，在不额外通信的情况下给 DAG 中的所有提案排序。

核心观点是：在异步 BFT 中，不一定要让 leader 直接驱动共识；只要通信 DAG 足够结构化，就可以把“数据传播”和“排序决策”解耦。

---

## 2. 读这篇论文时要先抓住的问题

按共识协议的阅读框架，这篇论文要重点关注：

| 关注点 | 本文答案 |
|---|---|
| 协议目标 | Byzantine Atomic Broadcast，而不是单次 consensus |
| 系统模型 | 异步网络，最多 `f < n/3` Byzantine 节点，简化为 `n = 3f + 1` |
| 核心抽象 | Reliable Broadcast + Global Perfect Coin |
| 安全性来源 | 可靠广播防 equivocation，quorum intersection，DAG 因果历史确定性排序 |
| 活性来源 | 异步公共随机币绕过 FLP；每个 wave 有常数概率 commit |
| DAG 作用 | 记录可靠广播消息及其因果引用；排序层不再额外发消息 |
| 公平性/有效性 | 正确节点广播的所有值最终都会被排序，而不是被协议丢弃 |
| 复杂度 | 取决于 reliable broadcast 实例；最优实例下摊还通信复杂度 `O(n)`，期望时间 `O(1)` |

---

## 3. 系统模型与基本假设

### 3.1 节点与故障模型

- 节点集合：`Π = {p1, ..., pn}`。
- 最多 `f < n/3` 个 Byzantine 节点。
- 论文为简化分析取 `n = 3f + 1`。
- Byzantine 节点可以任意作恶，包括不发送、延迟、发送非法消息、协同攻击等。
- 对手是 adaptive adversary：运行过程中可以动态腐化节点。

### 3.2 网络模型

- 异步网络：消息延迟没有上界。
- 正确节点之间的链路可靠：正确节点发给正确节点的消息最终会到达。
- 接收方能验证发送者身份。

这意味着：

- 协议不能依赖 timeout 来保证安全或活性；
- 确定性异步共识受 FLP impossibility 限制，因此必须引入随机性；
- 本文用 global perfect coin 提供随机性。

---

## 4. 协议目标：Byzantine Atomic Broadcast

本文解决的是 **Byzantine Atomic Broadcast, BAB**，适合状态机复制和区块链排序层。

BAB 中，节点调用：

```text
a_bcast_i(m, r)
```

广播消息 `m`，其中 `r` 是同一节点广播消息的序号。

节点输出：

```text
a_deliver_i(m, r, k)
```

表示交付来自节点 `pk` 的第 `r` 个消息。

BAB 需要满足：

1. **Agreement**：如果某个正确节点交付了一个消息，那么所有正确节点最终也会交付它。
2. **Integrity**：同一发送者同一序号不会被正确节点交付两个不同消息。
3. **Validity**：正确节点广播的消息最终会被所有正确节点交付。
4. **Total Order**：所有正确节点交付消息的顺序一致。

本文的 Validity 比很多区块链排序协议更强：正确节点提出的所有消息最终都会进入排序，而不是只要求系统不断产生新区块。

---

## 5. 两个核心构件

## 5.1 Reliable Broadcast

DAG-Rider 的每个 vertex 都通过 reliable broadcast 传播。可靠广播提供：

- **Agreement**：一个正确节点 deliver 了，则所有正确节点最终 deliver；
- **Integrity**：同一发送者、同一 round 最多 deliver 一次；
- **Validity**：正确发送者广播的消息最终被所有正确节点 deliver。

它的作用是防止 Byzantine 节点 equivocation：同一节点在同一 round 不能让不同正确节点接受两个不同 vertex。

## 5.2 Global Perfect Coin

每个 wave 使用一次公共随机币：

```text
choose_leader(w)
```

返回 wave `w` 的 leader 节点。

它需要满足：

- 所有正确节点对同一 wave 得到同一个 leader；
- 足够多节点调用后，调用最终返回；
- 在足够多调用发生前，对手不能提前预测结果；
- 每个节点被选为 leader 的概率相等。

注意：公共随机币主要用于 **liveness**。论文强调，在给定 perfect coin 的抽象下，DAG-Rider 的安全性不依赖签名等非对称密码假设，因此具备 post-quantum safety 的特征。但实际 coin 的不可预测性实现可能仍依赖 PKI、threshold signature 或 DKG 等机制。

---

## 6. DAG 抽象

DAG 是通信层的本地视图。每个正确节点维护自己的 `DAG_i`。

### 6.1 Vertex 内容

每个 vertex 包含：

- `round`：所在 DAG round；
- `source`：创建该 vertex 的节点；
- `block`：该节点提出的交易块；
- `strongEdges`：指向上一轮 vertex 的强边；
- `weakEdges`：指向更早轮中未被因果覆盖的 vertex 的弱边。

每个 round 最多有 `n` 个 vertex，每个 source 最多一个。

### 6.2 Strong edges

每个新 vertex 必须有至少 `2f + 1` 条 strong edge，指向上一轮的 vertex。

强边用于：

- 构造 quorum intersection；
- 证明 commit 后未来 leader 会强连到已 commit leader；
- 保证 total order。

### 6.3 Weak edges

弱边指向更早 round 中还没有路径可达的 vertex。

弱边的作用不是 commit，而是保证 Validity：

> 即使某个正确节点的 vertex 因网络延迟没有被及时包含在 strong edge 中，也会通过后续 weak edge 被纳入某个 leader 的因果历史，最终被排序。

这是本文和很多只追求持续出块的协议的重要区别。

---

## 7. DAG 构造流程

每个节点不断执行：

1. 等待本地 DAG 当前 round 收到至少 `2f + 1` 个 vertex；
2. 进入下一 round；
3. 创建自己的新 vertex；
4. 新 vertex 的 strong edges 指向上一 round 中本地已知的 vertex；
5. 调用 reliable broadcast 广播该 vertex；
6. 若当前 round 是某个 wave 的第 4 轮，则通知排序层 `wave_ready`。

一个 vertex 只有在其所有 strong/weak predecessor 都已经在本地 DAG 中时，才会被加入本地 DAG。这个设计保证：

> 当某个正确节点把 vertex 加入 DAG 时，该 vertex 的完整因果历史已经在本地 DAG 中。

---

## 8. Wave 与 commit 规则

DAG-Rider 把每 4 个 DAG round 组成一个 **wave**。

记：

```text
round(w, 1), round(w, 2), round(w, 3), round(w, 4)
```

分别为 wave `w` 的四个 round。

### 8.1 Leader 选择

当一个节点完成 wave `w` 后，调用：

```text
choose_leader(w)
```

选出一个 process。该 process 在 wave 第一轮中的 vertex 被视为 wave leader。

关键点：leader 是 **事后选出** 的。对手在 wave 构造时无法提前知道哪个第一轮 vertex 会成为 leader，因此难以针对性阻止 commit。

### 8.2 Commit rule

wave `w` 的 leader vertex `v` 可以 commit，当且仅当：

```text
在 wave 第 4 轮中，至少有 2f + 1 个 vertex 存在 strong path 到 v
```

也就是说，leader 必须被第四轮的 quorum 强因果覆盖。

### 8.3 回溯提交之前的 leader

如果当前 wave `w` 的 leader 被 commit，协议还会向前检查之前尚未 commit 的 wave leader：

- 如果当前 leader 对之前某个 wave 的 leader 有 strong path；
- 则先把之前的 leader 入栈；
- 最终按 wave 递增顺序 commit。

这样可以避免不同节点在不同时间看到不同 commit wave 时产生顺序分歧。

---

## 9. 排序规则

当某些 leader 被确定 commit 后，节点对每个 leader 的 causal history 排序。

leader `v` 的 causal history 是：

```text
{u in DAG_i | path(v, u)}
```

其中 `path` 可以由 strong edges 和 weak edges 组成。

排序过程：

1. 按确定的 leader 顺序处理；
2. 对每个 leader，取其 causal history 中尚未 deliver 的 vertex；
3. 用确定性顺序输出这些 vertex 中的 block。

由于 reliable broadcast 防止 equivocation，且 vertex 的因果历史在正确节点间最终一致，所以只要 leader 序列一致，最终输出顺序也一致。

---

## 10. Safety：为什么不会出现不同顺序？

DAG-Rider 的 safety 主要依赖以下链条。

### 10.1 Reliable broadcast 防止 equivocation

同一 source、同一 round 不会被正确节点接受两个不同 vertex。

因此，DAG 中 vertex 的身份可以用：

```text
(source, round)
```

唯一标识。

### 10.2 Quorum intersection

在 `n = 3f + 1` 下，任意两个 `2f + 1` quorum 的交集至少为：

```text
(2f + 1) + (2f + 1) - (3f + 1) = f + 1
```

其中至少有一个正确节点。

这保证：如果某个 leader 被 `2f + 1` 个第四轮 vertex 强连接，那么未来 wave 的 leader 会通过强边链路继承到它的因果证据。

### 10.3 Commit 后未来 leader 必然强连到它

论文的关键 Lemma 可以理解为：

> 如果某正确节点 commit 了 wave `w` 的 leader `v`，那么任何更晚 wave 中可能被 commit 的 leader `u`，都会有 strong path 到 `v`。

这使得不同节点即使在不同时间 commit，也能通过回溯规则补上中间 leader，并以相同顺序输出。

### 10.4 确定性 causal history 排序

一旦 leader 序列一致，每个 leader 的 causal history 由 DAG 边决定，再用确定性规则排序，所有正确节点的输出顺序就一致。

---

## 11. Liveness：为什么最终会继续前进？

异步确定性共识无法保证终止，所以 DAG-Rider 使用 global perfect coin。

每个 wave 的前 3 轮可以映射到 common-core 结构。直觉是：

- wave 完成后，会存在至少 `2f + 1` 个第一轮 vertex 构成候选集合 `V`；
- 第四轮中至少 `2f + 1` 个 vertex 对 `V` 中所有 vertex 有 strong path；
- 如果公共随机币选中的 leader 落在 `V` 中，则该 wave commit。

由于 leader 在 wave 完成后才随机选择，对手无法提前针对 `V` 操控 leader。每个 wave 以至少约 `2/3 - ε` 的概率成功 commit，因此期望常数个 wave 后 commit 一次。论文给出的期望 wave 数界为常数，约 `3/2 + ε`。

---

## 12. Validity / Eventual Fairness：为什么正确节点的提案不会丢？

DAG-Rider 的一个亮点是：正确节点广播的所有 vertex 最终都会被排序。

理由：

1. 正确节点创建的 vertex 会通过 reliable broadcast 被所有正确节点最终收到；
2. 如果该 vertex 暂时没有被 strong edge 覆盖，后续正确节点创建 vertex 时会加入 weak edge；
3. 因此它最终会进入某个被 commit leader 的 causal history；
4. 排序层会输出 leader causal history 中尚未 deliver 的所有 vertex。

这就是 weak edges 的核心价值：不直接参与 commit safety，但保证 BAB 的 validity。

---

## 13. 复杂度

论文比较了 DAG-Rider 在不同 reliable broadcast 实现下的复杂度。

| 协议/实例 | 摊还通信复杂度 | 期望时间复杂度 | Post-Quantum Safety | Eventual Fairness |
|---|---:|---:|---|---|
| VABA SMR | `O(n^2)` | `O(log n)` | 否 | 否 |
| Dumbo SMR | 摊还 `O(n)` | `O(log n)` | 否 | 否 |
| DAG-Rider + Bracha broadcast | 摊还 `O(n^2)` | `O(1)` | 是 | 是 |
| DAG-Rider + scalable gossip RBC | 摊还 `O(n log n)` | 约 `O(log n / log log n)` | 是 | 概率公平 |
| DAG-Rider + AVID / information dispersal | 摊还 `O(n)` | `O(1)` | 是 | 是 |

关键理解：

- DAG-Rider 本身把排序层做成零额外通信；
- 主要通信成本在 reliable broadcast；
- 批处理和 erasure coding / information dispersal 是达到摊还线性复杂度的关键；
- 每个 vertex 需要引用约 `O(n)` 个前序 vertex，因此不批处理时成本会很高。

---

## 14. 与传统 leader-based BFT 的区别

| 维度 | PBFT / Tendermint / HotStuff 类 | DAG-Rider |
|---|---|---|
| 网络模型 | 通常部分同步 | 异步 |
| 主要驱动者 | 当前 leader | 所有节点持续广播 vertex |
| 数据传播 | 常与 leader proposal 绑定 | 独立 DAG 通信层 |
| 排序方式 | 对区块/QC 进行线性提交 | 对 DAG 中 leader causal history 排序 |
| 失败处理 | view change / pacemaker | 每 wave 随机 leader，失败 wave 可跳过或回溯 |
| 活性依赖 | 网络最终同步 + 正确 leader | 公共随机币 + 可靠广播 |

不要用 HotStuff 的 “leader 提案 - 投票 - QC - commit” 视角硬套本文。DAG-Rider 的 leader 是事后从 DAG 中选出来的，它不是负责收集投票的在线协调者。

---

## 15. 与 Hashgraph / Aleph 的区别

论文认为此前也有用 DAG 本地解释全序的想法，例如 Hashgraph 和 Aleph，但 DAG-Rider 的差异在于：

- DAG 是 round-based 且结构化的；
- 依赖 reliable broadcast 防 equivocation；
- 排序层不需要额外 binary agreement；
- 满足更强的 validity：正确节点所有提案最终排序；
- 不依赖签名来保证 safety，因此具备 post-quantum safety 的优势；
- 通过批处理和信息分散可达到摊还 `O(n)` 通信复杂度。

---

## 16. 容易误读的点

### 16.1 “All You Need is DAG” 不等于只要 DAG

论文标题有强调意味，但协议仍然依赖：

- reliable broadcast；
- global perfect coin；
- `n > 3f` 的 Byzantine quorum 假设；
- 批处理和信息分散来达到最优复杂度。

DAG 是核心结构，但不是唯一假设。

### 16.2 “零额外通信”指排序层

排序层观察本地 DAG 后决定顺序，不额外发消息。但 DAG 的构造本身仍然需要 reliable broadcast。

### 16.3 Weak edge 不用于 commit quorum

commit rule 看 strong path；weak edge 主要用于保证所有正确提案最终进入 causal history。

### 16.4 Post-quantum safety 主要指 safety

如果把 perfect coin 当作抽象，DAG-Rider 的安全性不依赖签名。但实际部署中 coin 的不可预测性、DKG、PKI 等仍需仔细分析。

### 16.5 BAB 不是单次 consensus

本文排序的是长期消息流。它更接近区块链排序层或状态机复制日志，而不是一次性决定一个 value。

---

## 17. 论文贡献总结

1. 提出 DAG-Rider：异步 BAB 协议。
2. 把通信层和排序层模块化分离。
3. 排序层只本地观察 DAG，不额外通信。
4. 在最优可靠广播实例下达到：
   - 最优容错 `f < n/3`；
   - 摊还通信复杂度 `O(n)`；
   - 期望时间复杂度 `O(1)`。
5. 保证正确节点所有提案最终被排序，具备 eventual fairness。
6. 在 perfect coin 抽象下，不依赖非对称密码保证 safety，具备 post-quantum safety 特征。

---

## 18. 后续阅读问题

读完本文后，可以继续追问：

1. Reliable broadcast 在实际系统中如何高效实现？
2. Global perfect coin 的工程成本有多高？
3. DAG-Rider 和 Narwhal/Tusk、Bullshark 的 DAG 思路有什么异同？
4. 弱边在工程实现中会不会造成 DAG 存储膨胀？
5. `O(n)` 摊还复杂度是否强依赖大 batch？低负载场景表现如何？
6. adaptive adversary 下，coin 的实现是否仍然满足论文假设？
7. 交易执行层如何处理排序后的无效交易？

---

## 19. 我的理解框架

可以把 DAG-Rider 记成下面这句话：

> 先用 reliable broadcast 让所有节点逐步看到同一个结构化 DAG，再用事后随机 leader 和 strong-path commit rule 在 DAG 上选锚点，最后按锚点的因果历史确定性输出所有 vertex。

如果用共识协议的核心问题来检查：

- **为什么不会分叉？** 可靠广播防 equivocation，`2f+1` quorum 交叉，commit 后未来 leader 强连到已 commit leader，所有节点回溯出同一 leader 序列。
- **为什么会继续前进？** 每个 wave 事后随机选 leader，leader 落入可 commit 候选集的概率为常数，因此期望常数 wave 后 commit。
- **为什么不丢正确提案？** weak edges 把未被 strong edge 覆盖的旧 vertex 纳入未来因果历史。
