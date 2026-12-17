# BeeGees: Stayin’ Alive in Chained BFT

> **论文来源**：Neil Giridharan, Florian Suri-Payer, Matthew Ding, Heidi Howard, Ittai Abraham, Natacha Crooks. *BeeGees: Stayin’ Alive in Chained BFT*. **PODC '23** (arXiv:2205.11652).
> **原文链接**：[[BFT拜占庭共识/papers/[PODC'21] BeeGees- Stayin’ Alive in Chained BFT.pdf]]

---

## 一、背景与核心问题：CLSO 协议的活性困境

现代面向区块链的 BFT 共识协议（如 HotStuff、DiemBFT、Fast-HotStuff、Jolteon、Casper FFG）普遍采用 **CLSO（Chained-Leader-Speaks-Once）** 架构，结合了两个关键设计：
1. **Chaining（链式流水线）**：将相邻区块的投票阶段合并，使单个 QC 同时充当前序区块的 `commitQC` / `precommitQC` 和当前区块的 `prepareQC`，从而将平均每个区块的密码学与通信开销摊薄至 1 个 QC。
2. **Leader-Speaks-Once（LSO，领导者仅发言一次）**：每个视图（view）仅提案并认证一个区块，随后立即轮换 Leader，限制单个恶意 Leader 操纵交易顺序、审查交易的能力（公平性）并削弱自适应敌手的影响。

### 1.1 现有 CLSO 协议的活性缺陷：CHL
为了保证安全性，现有 CLSO 协议要求 **连续 $k$ 个视图的 QC** 才能提交区块（Chained HotStuff 需 $k=3$，Fast-HotStuff / Jolteon / DiemBFT 需 $k=2$）。由于每个视图轮换 Leader，这等价于要求 **$k+1$ 个连续诚实 Leader** 才能提交一个区块，论文将这一弱活性定义为 **CHL（Consecutive Honest Leaders）**：
- **Definition (CHL)**：在 GST 之后，若视图 $v$ 的诚实 Leader 提案一个值，且**连续视图** $v+1, v+2, \dots, v+k$ 均由诚实 Leader 主导，则该值保证被提交。

**CHL 带来的严重后果**：
- **极端情况完全丧失活性**：在 $n=4, f=1$ 且采用轮询（Round-Robin）选举时，Chained HotStuff 需要 4 个连续诚实 Leader 才能提交，**仅 1 个故障节点（哪怕只是崩溃/静音，无需作恶双花）就能永久阻止任何区块被提交**。
- **显著延迟抖动与隐蔽攻击**：即使在大规模节点集（$n=100$）下，故障节点只需简单延迟响应或跳过打包 QC，即可打断连续诚实 Leader 序列，导致区块不断重提、吞吐量暴跌。这种遗漏故障（omission fault）几乎无法与网络延迟区分，难以检测与惩罚。

### 1.2 为什么不能直接放宽“连续 QC”规则？
如果简单允许“任意两个（非连续）认证区块 $B$ 的 QC 即可提交 $B$”，会直接**破坏安全性（Safety）**。论文第 3.4 节给出反例（假设 $k=2$）：
1. **Views 1–2**：$R_1$ 提案 $A_1$，$R_2$ 收集到 $QC_{A_1}$，但消息被网络延迟，触发视图切换。
2. **Views 3–5**：$R_3$ 收到除 $R_2$ 外的视图切换消息（全为空，因为传统协议视图切换只带 QC 不带提案/投票），于是提案冲突块 $B_1$，$R_4$ 收集到 $QC_{B_1}$ 后同样因延迟触发视图切换。
3. **Views 6–8**：$R_1$ 收到除 $R_4$ 外的回复，获知 $QC_{A_1}$，提案 $A_2$ 延伸 $A_1$；$R_2$ 收集到 $QC_{A_2}$，见两个 QC 认证 $A_1$，**提交 $A_1$**。
4. **Views 9–11**：$R_3$ 收到除 $R_2$ 外的回复，获知 $QC_{B_1}$，提案 $B_2$ 延伸 $B_1$；$R_4$ 收集到 $QC_{B_2}$，见两个 QC 认证 $B_1$，**提交 $B_1$**。

**根本原因**：当两个 QC 不连续时，在它们之间的视图中可能已经悄然形成了**更高视图的冲突 QC**，而当前 Leader 毫不知情。连续 QC 规则之所以安全，是因为 $QC_{lat}$ 存在意味着至少 $f+1$ 个诚实节点见过紧邻的前驱 $QC_{pre}$，且两者之间没有空隙视图可形成更高冲突 QC，后续所有法定人数交集必能看到 $QC_{pre}$。

### 1.3 BeeGees 的目标：AHL 与 Sequentiality
BeeGees 提出并首次实现了更强的活性属性 **AHL（Any Honest Leader）**：
- **Definition (AHL)**：在 GST 之后，若视图 $v$ 的诚实 Leader 提案一个值，只要后续存在**任意 $k$ 个（无需连续）**由诚实 Leader 主导的视图 $v < v_{i_1} < \dots < v_{i_k}$，该值必然被提交。（BeeGees 中 $k=2$，即至多再经历 2 个诚实 Leader 即可提交。）

论文进一步揭示了一个基础理论结论：**Sequentiality（顺序性）是实现 AHL 的必要条件**：
- **Definition (Sequentiality)**：GST 之后，对任意一对诚实 Leader $L_i, L_j$（$i < j$），若 $L_i$ 发送了提案 $B_i$，则 $L_j$ 的提案 $B_j$ 必须延伸 $B_i$（所有诚实提案必须在同一条链上）。
- 若不满足 Sequentiality，两个诚实提案可能位于冲突分叉上，在 AHL 规则下最终都会提交，从而破坏安全性。
- **既有部分同步 CLSO 协议均不满足 Sequentiality**，因为它们在慢视图切换中只看 QC、丢弃未认证的提案，拜占庭下任 Leader 只需崩溃不组装 QC，就能让前任诚实提案从后续视图切换中“蒸发”。

---

## 二、BeeGees 协议设计

### 2.1 系统模型与核心思想
- **系统模型**：标准部分同步 BFT 模型，$n = 3f + 1$（至多 $f$ 个拜占庭节点），已知最大消息延迟 $\Delta$ 与未知 GST，具备 PKI 数字签名与点对点可靠认证信道。
- **核心洞察（Key Idea）**：
  显式保留并利用其他 CLSO/BFT 协议在视图切换时传统上丢弃的 **`Prepare` 消息**（即 BeeGees 中的提案消息 `VOTE-REQ`，对应 HotStuff 的 `PREPARE`、PBFT 的 `PRE-PREPARE`），配合 **隐式 QC 物化（Implicit QC Materialization）** 与 **Equivocation 冲突检测/中止（Abort）**：
  - 在**异步或遗漏故障**下：利用 `VOTE-REQ` **阻止（prevent）** 冲突 QC 形成；
  - 在**拜占庭双花（equivocation）** 下：利用 `VOTE-REQ` **可靠检测（detect）** 冲突 QC 形成的可能性，并主动 **中止（abort）** 该问题区块的提交；
  - 面对**故障 Leader 丢弃投票导致 QC 未组装**的情况：利用 `VOTE-RESP` 聚合**物化（materialize）** 隐式 QC，保证诚实提案不会停滞。

### 2.2 数据结构与消息类型
1. **区块格式**：$B := \langle v, p, QC_{anc}, b, NV_{set} \rangle$
   - $v$：提案视图号；
   - $p$：父区块哈希指针；
   - $QC_{anc}$：认证 $B$ 某个**祖先区块**的 QC（在慢视图切换中，$p$ 与 $QC_{anc}.B$ 之间可能存在多个尚无显式 QC 的中间区块）；
   - $b$：客户端交易批次；
   - $NV_{set}$：慢视图切换提案附带的 `NEW-VIEW` 消息集合（快路径中为 $\perp$）。
2. **消息类型**：
   - $\langle \text{VOTE-REQ}, B \rangle$：Leader 的区块提案消息（即 `Prepare` 消息）。
   - $\langle \text{VOTE-RESP}, B \rangle$：副本投票消息。采用**链式投票语义**：对 $B$ 的投票同时计作对其所有祖先区块的投票。
   - $\langle \text{NEW-VIEW}, v, vr_r, vp_r \rangle$：慢视图切换消息，携带目标视图 $v$、副本最新接受的（最高视图）`VOTE-REQ`（$vr_r$）以及最新发出的 `VOTE-RESP`（$vp_r$）。
3. **Quorum Certificate (QC)**：$QC := \langle Q, B \rangle$
   - 由 $n-f$ 个 `VOTE-RESP` 组成的集合 $Q$ 和它所认证的区块 $B$ 构成；
   - `CreateQC(Q)` 通过计算集合 $Q$ 所投票区块的**最高（按视图）公共祖先** $B_{anc}$ 来确定 $QC$ 所认证的区块；
   - **隐式 QC（Implicit QC）**：副本已投出足够形成 $Q$ 的 `VOTE-RESP`，但尚未被组装成 QC 对象；**显式 QC（Explicit QC）**：由 Leader 组装物化出的 QC。
4. **排序规则（Ranking）**：
   - **QC 排序（`QCRank`）**：按所认证区块的视图高低排序（$QC_1.B.v > QC_2.B.v$）。
   - **区块排序（`BlockRank`）**：按区块视图 $B.v$ 高低排序；若视图相同（equivocation 场景），按区块内包含的 $QC_{anc}$ 的 rank 打破平局。

### 2.3 四大协议组件

```mermaid
flowchart TD
    A["稳态: Fast View Change (FVC)"] -->|"收到 2f+1 匹配 VOTE-RESP"| B["生成显式 QC_B, 广播新块 B' (NV_set = ⊥)"]
    B -->|"视图连续且 B = B'.p"| C["副本更新状态并投票给 L_{v+1}"]
    C --> A

    A -->|"View Timer (VT) 超时"| D["View Synchronizer 同步进入视图 v'"]
    D --> E["副本发送 NEW-VIEW(v', vr_r, vp_r) 给 L_{v'}"]
    E --> F["Slow View Change (SVC): 收集 n-f 条 NEW-VIEW"]
    F --> G["1. 父块选择: HighVoteReq 选出最高秩 VOTE-REQ 作为 B_parent"]
    G --> H["2. 隐式 QC 物化: 检查 VOTE-RESP 更新 QC_anc"]
    H -->|"B_anc == B_parent (最高秩 QC 已达成)"| I["提前取消 MAT, 立即广播慢块 B' (含 NV_set)"]
    H -->|"尚未物化 B_parent 的 QC"| J["等待 MAT 超时期间持续收集 NEW-VIEW 物化后代 QC"]
    J -->|"MAT 超时"| I
    I --> K["副本验证 SVC (|NV_set|≥2f+1, 延伸 HighVoteReq 与 QC_anc) 并投票"]
    K --> L["触发 Commit Rule 检查提交"]
```

#### 1. 快视图切换（Fast View Change, FVC —— 稳态路径）
与传统 2-chain CLSO 协议一致，保持**乐观响应性**（延迟为实际网络延迟 $O(\delta)$）：
- **Leader 发送**：视图 $v_r+1$ 的 Leader 收到 $2f+1$ 个针对视图 $v_r$ 区块 $B$ 的匹配 `VOTE-RESP` 后，构建 $QC_B = \text{CreateQC}(S)$，创建并广播新块 $B' = \text{CreateBlock}(v_r+1, B, QC_B, \perp)$。
- **副本接收**：收到来自 $L_{v_r+1}$ 的合法 $\langle \text{VOTE-REQ}, B' \rangle$，检查 $B'.NV_{set} = \perp$、视图连续（$B.v + 1 = B'.v$）且 $B'.p = B$。通过后更新 $v_r \leftarrow B'.v$、$vr_r \leftarrow \langle \text{VOTE-REQ}, B' \rangle$、$vp_r \leftarrow \langle \text{VOTE-RESP}, B' \rangle$，并将投票发往 $L_{v_r+1}$。

#### 2. 慢视图切换（Slow View Change, SVC —— 超时/故障路径）
当副本的视图定时器 `VT` 超时后，通过 View Synchronizer 推进到新视图 $v'$，所有副本向 $L_{v'}$ 发送 $\langle \text{NEW-VIEW}, v', vr_r, vp_r \rangle$；新 Leader $L_{v'}$ 同时启动**物化定时器 `MAT`**。当收到 $n-f$ 条 `NEW-VIEW` 消息后，执行三步：

- **步骤 A：父块选择（Parent Block Selection）**
  - Leader 调用 `HighVoteReq(NV_set)`，从所有 `NEW-VIEW` 的 `VOTE-REQ`（而非 QC）中选出**排名最高的区块 $B_{parent}$** 作为新提案的直接父块。
  - **目的**：若之前某区块形成了 QC，至少 $n-f$ 个副本收到过其 `VOTE-REQ`；由法定人数交集，$n-f$ 个 `NEW-VIEW` 中必至少包含该区块或其后代的 `VOTE-REQ`。因此**在无 equivocation 时，新 Leader 必然延伸所有已形成 QC 的分支**，杜绝冲突 QC。
  - **Equivocation 临时放宽**：若前任 Leader 在最高视图双花，导致 `NV_set` 中存在同最高 rank 的多个冲突 `VOTE-REQ`，Leader 无法判断哪一个形成了 QC。为了保持活性，BeeGees 允许 Leader **任选其一**作为 $B_{parent}$ 继续延伸，但要求将完整 `NV_set` 写入提案区块，由后续的 Commit Rule 检测并按需中止提交。

- **步骤 B：隐式 QC 物化（Implicit QC Materialization）**
  - **动机**：即便新 Leader 延伸了前任诚实块 $B$，如果中间故障 Leader 没组装 $B$ 的 QC（如序列 $L_1$ 诚实、$L_2$ 故障、$L_3$ 诚实、$L_4$ 故障、$L_5$ 诚实），仅延伸而不产生显式 QC 将导致 $L_1, L_3, L_5$ 三个诚实 Leader 仍无法提交 $B$，违反 AHL。
  - **执行逻辑**：
    1. 初始化 $QC_{anc} \leftarrow B_{parent}.QC_{anc}$，$B_{anc} \leftarrow QC_{anc}.B$（取 $B_{parent}$ 链上已知的最高显式 QC）。
    2. 在等待 `MAT` 期间，Leader 持续检查 `NV_set[v]` 中是否存在 $n-f$ 条对 $B_{anc}$ 某个后代 $B_{desc}$ 的 `VOTE-RESP`（利用链式投票语义取最高公共祖先）。若存在，则调用 `CreateQC` **物化出显式 QC** 并更新 $QC_{anc}$ 与 $B_{anc}$。
    3. **提前结束优化**：若物化后满足 $B_{anc} = B_{parent}$（即直接物化出了链顶 $B_{parent}$ 的 QC），说明已达可能最高秩，立即取消 `MAT` 并广播提案 $B'$。
    4. **超时提案**：若 `MAT` 超时，则以当前最新的 $QC_{anc}$ 和 `NV_set[v]` 构造提案 $B' = \text{CreateBlock}(v, B_{parent}, QC_{anc}, NV_{set}[v])$ 并广播。

- **步骤 C：慢视图切换验证（View Change Validation）**
  - 副本收到慢提案 $\langle \text{VOTE-REQ}, B' \rangle$ 时，验证三个条件：
    1. $|B'.NV_{set}| \ge 2f+1$；
    2. $\text{HighVoteReq}(B'.NV_{set}) = B'.p$（确实延伸了最高秩的 `VOTE-REQ`）；
    3. $B'$ 延伸了 $B'.QC_{anc}.B$（确实延伸了所携带的最高 QC 认证块）。
  - 验证通过后更新本地状态 $v_r, vr_r, vp_r$，并向下一个 Leader 发送 `VOTE-RESP`。

#### 3. 提交规则（Commit Rule）
每当副本收到合法的 $\langle \text{VOTE-REQ}, B \rangle$ 时调用提交规则。提取链上最新的两个显式 QC 及其认证区块：
- 最新 QC：$QC_{child} \leftarrow B.QC_{anc}$，$B_{child} \leftarrow QC_{child}.B$；
- 次新 QC：$QC_{parent} \leftarrow B_{child}.QC_{anc}$，$B_{parent} \leftarrow QC_{parent}.B$。

分两种情况判定是否安全提交 $B_{parent}$（及其所有未提交祖先）：
1. **连续 QC（Consecutive QCs）**：若 $QC_{parent}.B.v + 1 = QC_{child}.B.v$，直接 **提交 $B_{parent}$**。
2. **非连续 QC（Non-consecutive QCs）**：
   - 遍历 $B_{parent}$ 到 $B_{child}$ 之间链上的所有祖先块 $B_{anc} \in \text{GetAncestors}(B_{parent}, B_{child})$（包含 $B_{child}$，不含 $B_{parent}$）。
   - 对每个 $B_{anc}$，检查其 $B_{anc}.NV_{set}$ 中是否存在 `VOTE-REQ` 区块 $B'$，同时满足：
     - $B'.v = B_{anc}.p.v$（与 $B_{anc}$ 的父块同视图）；
     - $B' \neq B_{anc}.p$（不同区块，构成 equivocation 证据）；
     - **$B'$ 与 $B_{parent}$ 冲突**（既不延伸 $B_{parent}$ 也不被 $B_{parent}$ 延伸）。
   - 若找到任何满足条件的 $B'$（冲突 equivocation 证据非空），则判定不安全，**中止提交（Abort / return）**（同时该证据可用于追究并移除作恶 Leader）。
   - 若遍历完毕均无冲突 equivocation 证据，则安全 **提交 $B_{parent}$**。

#### 4. 视图同步器与定时器设置（View Synchronizer）
- BeeGees 与视图同步器完全解耦，兼容任意现有黑盒同步器（如 Cogsworth、Bravo 等）。
- 设同步器参数 $T_l$ 为 GST 后首个诚实副本进入视图 $v$ 到 $L_v$ 进入视图 $v$ 的最大时间，$T_r$ 为 $L_v$ 进入视图 $v$ 到所有诚实副本进入视图 $v$ 的最大时间（典型配置 $T_l = T_r = \Delta$）：
  - **视图超时定时器**：$VT := T_l + T_r + 4\Delta$（确保诚实副本在共同视图中停留足够长时间以形成 QC）；
  - **物化定时器**：$MAT \ge T_r + \Delta$（确保 GST 后诚实 Leader 在 `MAT` 内收齐所有诚实副本的 `NEW-VIEW`，从而必能物化出 GST 后所有诚实提案的隐式 QC）。

---

## 三、安全性与活性保证分析

### 3.1 安全性保证（Safety）
安全性的核心要求是：**如果某个诚实副本在视图 $v$ 提交了 $B_{parent}$，则不存在任何与 $B_{parent}$ 冲突的区块 $B^*$ 会被诚实副本提交（等价于确保在 $B_{parent}$ 之后不会出现与之冲突的 QC 并形成合法提交）**。

BeeGees 突破“必须连续 QC”的限制，依赖以下三层逻辑共同保证安全性：

1. **连续 QC 情况的安全性**：
   与 2-chain HotStuff / Jolteon 相同。当 $QC_{parent}$ 与 $QC_{child}$ 视图连续时，$QC_{child}$ 的存在说明至少 $f+1$ 个诚实副本已经收到并投票支持过 $B_{child}$（其携带 $QC_{parent}$ 且视图为 $B_{parent}.v + 1$），两者间无空隙视图，不可能存在高于 $B_{parent}.v$ 的冲突 QC。

2. **非连续 QC 下面对异步与遗漏故障 —— 事前阻止（Prevention）**：
   - 假设某区块 $B_{parent}$ 获得了 $QC_{parent}$，则至少有 $n-f$ 个副本（其中至少 $f+1$ 个诚实副本）曾接受过 $\langle \text{VOTE-REQ}, B_{parent} \rangle$ 并更新了自己的 $vr_r$。
   - 在任何更高视图的慢视图切换中，Leader 必须收集 $n-f$ 条 `NEW-VIEW` 并通过 `HighVoteReq` 延伸排名最高的 `VOTE-REQ`（且所有诚实副本都会校验 `HighVoteReq(B'.NV_set) = B'.p` 才会投票）。
   - 由法定人数交集，这 $n-f$ 条 `NEW-VIEW` 至少包含一条视图 $\ge B_{parent}.v$ 的诚实副本 `VOTE-REQ`。
   - **若中间没有发生针对 $B_{parent}$ 的冲突 equivocation**，按数学归纳法，所有高于 $B_{parent}.v$ 视图且能获得合法投票（进而形成 QC）的区块，其父块链必然延伸 $B_{parent}$。因此，**在异步或遗漏故障下，绝对不可能形成与 $B_{parent}$ 冲突的更高视图 QC**。

3. **非连续 QC 下面对拜占庭双花（Equivocation）—— 事后检测与中止（Detection & Abort）**：
   - 若某恶意 Leader 在视图 $v^*$ 发出冲突区块 $B_1, B_2$，后续慢视图切换的 Leader 可能在同最高 rank 的 `VOTE-REQ` 中选到其中一条分支，而另一条分支可能已经形成了冲突 QC。
   - **关键不变量**：若存在一个与 $B_{parent}$ 冲突的区块形成了 QC（记其中最早/最低视图的冲突 QC 为 $QC_{conf}$），则从 $B_{parent}$ 到 $B_{child}$ 的链上必然跨越 $QC_{conf}$ 的视图，且必然经过至少一个慢视图切换块 $B_{anc}$。根据法定人数交集，$B_{anc}.NV_{set}$ 中必然至少包含一个来自形成 $QC_{conf}$ 的法定人数的 `VOTE-REQ` $B'$（与 $B_{anc}.p$ 同视图且与 $B_{parent}$ 冲突）。
   - Commit Rule 逐一扫描 $B_{parent}$ 与 $B_{child}$ 之间所有祖先块的 `NV_set`，一旦发现此类冲突 equivocation 证据立即 **Abort**，从而**彻底阻断冲突区块被提交的可能性**。

> **为什么 Abort 不会破坏诚实区块的活性（AHL）？**
> 论文证明：在 Commit Rule 中能检测到与 $B_{parent}$ 冲突的 equivocation 证据，**必然意味着提案 $B_{parent}$ 的 Leader 自身发生了 equivocation（即 $B_{parent}$ 是拜占庭节点提案的）**。如果 $B_{parent}$ 由诚实 Leader 提案，则 $B_{parent}.v$ 视图内不存在与之冲突的区块；所有更高视图的合法区块（由归纳法）都必然延伸 $B_{parent}$，即便后续视图有恶意 Leader 双花，其双花的合法块也都延伸自 $B_{parent}$，不会与 $B_{parent}$ 冲突，因此**诚实 Leader 提案的区块绝不会被 Abort**。

### 3.2 活性保证（Liveness / AHL）与 Sequentiality
1. **满足 Sequentiality（Theorem 4.4）**：
   - GST 之后，假设诚实 Leader $L_i$ 在视图 $v_i$ 提案 $B_i$。在视图超时 $VT$ 内，所有诚实副本都会收到 $B_i$，更新 $vr_r$ 为 $B_i$ 并发送 `VOTE-RESP`（形成 $B_i$ 的**隐式 QC**）。
   - 此后任何更高视图 $v_j > v_i$ 的 Leader（哪怕中间经历了任意数量的故障 Leader 和慢视图切换），其收集的 $n-f$ 条 `NEW-VIEW` 均包含诚实副本视图 $\ge v_i$ 的 `VOTE-REQ`。因为 $L_i$ 诚实无 equivocation，通过归纳法，所有后续诚实 Leader $L_j$ 的提案 $B_j$ 必然延伸 $B_i$。
2. **满足 AHL（Theorem 4.1，$k=2$）**：
   - **第 1 个诚实 Leader（$L_1$，视图 $v_1$）**：提案 $B_1$，所有 $n-f$ 个诚实副本收到并投票，形成 $B_1$ 的**隐式 QC**。
   - **第 2 个诚实 Leader（$L_2$，视图 $v_2 > v_1$，无需连续）**：
     - 若 $v_2 = v_1 + 1$（快路径）：直接收齐投票组装显式 $QC_{B_1}$ 并提案 $B_2$；
     - 若 $v_2 > v_1 + 1$（慢路径）：由 Sequentiality，选出的父块延伸 $B_1$；在 `MAT`（$\ge T_r + \Delta$）时间内，$L_2$ 必收到所有诚实副本的 `NEW-VIEW`（其 `VOTE-RESP` 均为 $B_1$ 或其后代），从而通过 **QC Materialization** 物化出一个认证 $B_1$（或其后代）的显式 QC，并附带在提案 $B_2$ 中广播。所有诚实副本为 $B_2$ 投票，形成 $B_2$ 的**隐式 QC**。
   - **第 3 个诚实 Leader（$L_3$，视图 $v_3 > v_2$，无需连续）**：
     - 同理，无论是快路径还是慢路径（借助 `MAT` 物化），$L_3$ 必将认证 $B_2$（或其后代）的显式 QC 附带在提案 $B_3$ 中广播给所有副本。
   - **提交完成**：所有诚实副本收到 $B_3$ 后，获得两个显式 QC（分别认证 $B_1$ 或其后代、以及 $B_2$ 或其后代）。由于 $B_1$ 由诚实 Leader 提案，不存在冲突 equivocation 证据，Commit Rule 必然提交 $B_1$。
   - **结论**：GST 之后，任何拜占庭节点最多只能将诚实提案的提交延迟 **1 个视图**（仅限其自己担任 Leader 的视图），而不会像 HotStuff 那样每次故障都将连续计数“清零”。

---

## 四、与普通 HotStuff 的对比与改进

### 4.1 综合特性对比表

| 对比维度 | Basic HotStuff（非链式） | Chained HotStuff | 2-Chain CLSO (Fast-HotStuff / Jolteon) | **BeeGees** |
| :--- | :--- | :--- | :--- | :--- |
| **领导者模型** | 稳定 Leader（故障才切） | LSO（每视图轮换） | LSO（每视图轮换） | **LSO（每视图轮换）** |
| **提交阶段数（Phase）** | 3 阶段 | 3 阶段（3-chain） | 2 阶段（2-chain） | **2 阶段（最优）** |
| **提交所需 QC 规则** | 同视图 3 轮 QC | **连续 3 个视图 QC** | **连续 2 个视图 QC** | **任意 2 个 QC（允许非连续）** |
| **活性条件（提交所需诚实 Leader）** | 1 个稳定诚实 Leader | **CHL(4)**（4 个连续诚实 Leader） | **CHL(3)**（3 个连续诚实 Leader） | **AHL(3)**（提案者 + 任意 2 个非连续诚实 Leader） |
| **Sequentiality（顺序性）** | — | 不满足 | 不满足 | **满足** |
| **视图切换（`NEW-VIEW`）携带内容** | 最高 `prepareQC` | 最高 `QC` (`highQC`) | 最高 `QC` | **最新 `VOTE-REQ` (Prepare) + 最新 `VOTE-RESP`** |
| **慢路径新 Leader 延伸目标** | `highQC` 认证的块 | `highQC` 认证的块 | `highQC` 认证的块 | **`HighVoteReq`（最高秩 `VOTE-REQ` 块）** |
| **未组装投票（隐式 QC）处理** | 丢弃 | 丢弃（区块需重提） | 丢弃（区块需重提） | **隐式 QC 物化（`MAT` + `CreateQC`）** |
| **防冲突安全机制** | 3 阶段 + Lock 规则 | 3 阶段 + Lock + 连续 3-QC | Lock + 连续 2-QC | **`VOTE-REQ` 防非双花冲突 + `NV_set` 检测双花并 Abort** |
| **通信复杂度（阈值签名，不含同步器）** | $O(n)$ | $O(n)$ | $O(n^2)$ | **$O(n^2)$**（稳态 FVC 仍为 $O(n)$） |
| **通信复杂度（SNARKs，不含同步器）** | $O(n)$ | $O(n)$ | $O(n)$ | **$O(n)$** |
| **乐观响应性（连续诚实 Leader）** | 是（$O(\delta)$） | 是（$O(\delta)$） | 是（$O(\delta)$） | **是（$O(\delta)$）** |
| **$n=4, f=1$ 轮询下活性** | 正常 | **完全丧失（永不提交）** | 正常（需 3 连诚实，刚好卡线） | **正常且高效提交** |
| **期望提交轮数（$n=100$，含故障）** | — | **~12 轮** | ~7 轮 | **4.5 轮**（理论 $\frac{3n}{n-f}$） |
| **最坏观测提交延迟（$n=100$）** | — | **129 轮** | 76 轮 | **18 轮（降低约 7 倍）** |

### 4.2 相比普通 HotStuff 的核心改进拆解

1. **活性从 CHL 跃升至 AHL（最核心突破）**：
   - **Chained HotStuff** 依赖 3 个连续视图 QC（即 4 个连续诚实 Leader）。一旦第 2、3 或 4 个 Leader 发生崩溃或延迟，前面已经投入的投票和区块全部前功尽弃，必须重新等待新一轮连续 4 个诚实 Leader。
   - **BeeGees** 通过满足 **Sequentiality** 与 **非连续 QC 提交**，使诚实提案在 GST 后只需再遇到**任意 2 个诚实 Leader** 即可提交。单次拜占庭故障不再重置进度，彻底消除了小规模配置（如 $n=4, f=1$）下的活锁，并将故障下的期望提交延迟降低约 **3 倍**（12 轮 → 4.5 轮）、最坏延迟降低约 **7 倍**（129 轮 → 18 轮）。

2. **从 3 阶段缩减至最优 2 阶段**：
   - **HotStuff** 为了在视图切换时维持 $O(n)$ 线性复杂度，额外引入了 `Pre-Commit` 阶段（共 3 阶段）。
   - **BeeGees** 与 Fast-HotStuff / Jolteon 一样去除了 `Pre-Commit` 阶段，达到理论最优的 **2 阶段提交延迟**（连续视图仅需 2 个 QC 即可提交）。

3. **变废为宝：视图切换引入 `Prepare` 消息（`VOTE-REQ`）**：
   - **HotStuff** 在 `NEW-VIEW` 中只携带已认证的 `highQC`，丢弃尚未形成 QC 的 `PREPARE` 消息，导致一旦下任 Leader 故障不组装 QC，前任诚实区块就会丢失。
   - **BeeGees** 在 `NEW-VIEW` 中携带最高 `VOTE-REQ` 与 `VOTE-RESP`，并通过 `HighVoteReq` 强制慢视图切换延伸最新提案，保证了所有诚实提案形成单一主链（Sequentiality），同时在无 equivocation 时直接封死了冲突 QC 的生成路径。

4. **新增隐式 QC 物化机制（Implicit QC Materialization）**：
   - **HotStuff** 若第 $v+1$ 任 Leader 静音，第 $v$ 任诚实 Leader 区块已收到的 $2f+1$ 张诚实选票将被直接浪费。
   - **BeeGees** 利用链式投票语义（投给子块即投给所有祖先）与 `MAT` 定时器，让后续任意一个诚实 Leader 都能从 `NEW-VIEW` 收集到的 `VOTE-RESP` 中“抢救”并物化出前任诚实区块的显式 QC。

5. **区分故障类型：精准识别 Equivocation 并提供可追责证据**：
   - **HotStuff** 无法区分异步/遗漏与恶意双花，只能保守地要求连续 3-QC。
   - **BeeGees** 通过将 `NV_set` 附着在慢块中，使 Commit Rule 能够显式检出冲突 equivocation 证据：无双花则安全提交非连续 QC，有双花则中止该拜占庭区块提交，并直接产出可验证的作恶证据（equivocation proof）用于惩罚或移除恶意节点。

### 4.3 改进背后的权衡与代价（Trade-offs）
BeeGees 并非“零代价”取代 HotStuff，其主要工程与理论权衡在于：
1. **慢路径字通信复杂度上升**：不使用 SNARK 时，慢视图切换需要将包含 $n-f$ 条 `NEW-VIEW` 的 `NV_set` 打包进区块并向所有副本广播，导致最坏情况字复杂度为 $O(n^2)$（而 HotStuff 为 $O(n)$）。不过稳态快路径（FVC）下 `NV_set` 为空仍为 $O(n)$，且引入 SNARK 聚合证明后整体复杂度可降回 $O(n)$。
2. **慢视图切换的 `MAT` 等待延迟**：在慢路径下，如果新 Leader 无法立刻用前 $n-f$ 条 `NEW-VIEW` 物化出 $B_{parent}$ 的 QC，则必须等待 `MAT`（$\ge T_r + \Delta$）超时后才提案，牺牲了慢路径下无条件响应性（但在连续诚实 Leader 的稳态下依然保持 $O(\delta)$ 响应性）。
3. **验证与元数据开销**：慢块需额外携带 `NV_set`，副本需额外存储最新 `VOTE-REQ`/`VOTE-RESP`，且非连续提交时需回溯中间祖先块的 `NV_set` 检查 equivocation。

---

## 五、总结

**BeeGees** 揭示了现有链式轮换 Leader BFT 协议（CLSO）普遍受困于 **CHL（连续诚实 Leader）** 活性瓶颈的根本原因——缺乏 **Sequentiality（顺序性）**。通过重新启用传统 BFT 协议在视图切换时丢弃的 **`Prepare`（`VOTE-REQ`）消息**，并结合 **隐式 QC 物化** 与 **基于 `NV_set` 的冲突 Equivocation 检测/中止机制**，BeeGees 成为首个在部分同步模型下实现 **AHL（任意非连续诚实 Leader 即可提交）** 的 CLSO 协议。它在保持最优 2 阶段延迟、稳态响应性与可线性化（SNARKs）通信复杂度的同时，大幅提升了链式 BFT 在节点故障和拜占庭延迟攻击下的活性与吞吐表现。
