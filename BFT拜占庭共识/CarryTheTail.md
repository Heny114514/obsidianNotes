> 参考论文：[[BFT拜占庭共识/papers/[DISC'25] Brief Announcement- Carry the Tail in Consensus Protocols.pdf|[DISC'25] Brief Announcement: Carry the Tail in Consensus Protocols]]（Full Version: [arXiv:2508.12173](https://arxiv.org/abs/2508.12173)）  
> 作者：Suyash Gupta, Dakai Kang, Dahlia Malkhi, Mohammad Sadoghi  
> 相关笔记：[[BFT拜占庭共识/HotStuff.md|HotStuff]]｜[[BFT拜占庭共识/Beegees.md|BeeGees]]  
> 可视化图解：[Carry-the-Tail 协议构造与安全性交互页面](file:///Users/heny/Documents/Obsidian%20Vault/.archify/explainer-carry-the-tail-20261214-224849/carry-the-tail.html)

# 一、背景与核心贡献

## 1. 流式 BFT 的痛点：尾部分叉攻击（Tail-Forking Attack）

以 [[BFT拜占庭共识/HotStuff.md|HotStuff]] 为代表的**流式（Streamlined / HS-like）BFT 共识协议**具有极简且统一的结构：每个视图（View）仅执行**单次法定人数交互（Single Quorum Exchange）**，每次交互携带新 Leader 的提案。由于单次交互不足以达成共识提交，当前 Leader 必须依赖**下一视图的 Leader**驱动第二次交互来完成前序提案的提交。

然而，[[BFT拜占庭共识/Beegees.md|BeeGees]] (PODC'23) 揭示了这一流式范式的致命脆弱性——**尾部分叉攻击（Tail-Forking Attack）**：
- **正常失败场景**（论文 Fig. 2a）：视图 2 的提案 $B_2$ 未获得有效投票，视图 3 的 Leader $L_3$ 超时未收到 $QC(B_2)$，被迫跳过 $B_2$。
- **尾部分叉攻击**（论文 Fig. 2b）：视图 $v$ 中，诚实副本已经对诚实提案 $B_v$ 发出了 $2F+1$ 份签名分片（投票），但下一视图的恶意或迟缓 Leader $L_{v+1}$ **故意忽略/丢弃**这些投票，从而无理跳过 $B_v$。
- **严重后果**（论文 Fig. 4 perf1）：
  1. 合法的诚实提案被无故作废；
  2. 此前挂起提案（pending earlier proposals）的提交延迟拉长；
  3. **最坏情况**：若 $F$ 个恶意/迟缓 Leader 完美穿插在诚实视图之间（如 $L_3, L_5, \dots$ 均为坏主），每次都对前任诚实区块发动尾部分叉，将造成 **$O(N)$ 倍的吞吐量退化**与 **$O(N)$ 倍的延迟激增**。

## 2. 既有方案的两难困境与本文突破

在 Carry-the-Tail 之前，部分同步模型下的确定性原子广播协议陷入“**通信复杂度**”与“**抗尾部分叉能力**”不可兼得的困境：
- **传统流式协议（HotStuff / HotStuff-2 等）**：单视图词通信复杂度为线性 $O(N)$，但面对尾部分叉攻击时吞吐量严重坍塌；
- **现有抗尾部分叉协议**：
  - **BeeGees（非 SNARK 变体）**：引入复杂换主交接，在缺失证书时需打包所有选票来证明跳过，单视图开销退化至 $O(N^2)$（连续 $F$ 个坏主最坏达 $O(N^3)$ 立方词复杂度）；
  - **BeeGees（SNARK 变体）/ MonadBFT / VBFT**：借助 **SNARK 零知识证明**来证明 QC 不存在以压缩通信，但计算开销极其高昂。

> [!tip] 核心贡献：Carry 机制与 Carry-the-Tail 协议
> 1. **通用插件机制 `Carry`**：一种轻量级、即插即用（drop-in）的活性增强（liveness-boost）机制，适用于整个 HotStuff 家族的流式协议，不仅能防御尾部分叉，还能在迟缓 Leader（straggler leaders）场景下消除绝大多数停顿（stalls），保持积极响应性（aggressive responsiveness）。
> 2. **完整协议 `Carry-the-Tail`**：将 `Carry` 机制集成到 **HotStuff-2** 上构建而成，是**首个**在部分同步模型下、于 GST 之后同时满足以下性质的确定性原子广播协议：
>    - **$\rho$-尾部韧性（$\rho$-Tail-Resilience）**：即使面对最坏情况的尾部分叉攻击，诚实 Leader 提出的区块仍有**高常数比例**被成功提交；
>    - **最优最坏二次 + 稳态线性通信**：在连续故障 Leader 级联下达到最优的 $O(N^2)$ 最坏通信复杂度，稳态/均摊通信复杂度保持**线性 $O(N)$**，且完全无需 SNARK。

---

# 二、系统模型与基础框架（HotStuff-2 底座）

## 1. 系统假设与原语
- **节点配置**：共 $N = 3F + 1$ 个副本（Replica），其中至多 $F$ 个为拜占庭故障节点；在某次实际执行中，实际故障节点数为 $F_{\text{actual}} \le F$。
- **网络模型**：部分同步（Partial Synchrony），存在未知的全局稳定时间（GST）。
- **门限签名（Threshold Signatures）**：法定人数大小为 $2F + 1$。Leader 收集 $2F+1$ 份副本签名分片（signature-shares，即投票）并聚合为单个常量大小的证书，广播证书仅需线性词通信复杂度 $O(N)$。
- **线性 Pacemaker**：视图同步超时由独立的线性 Pacemaker 模块实现，保证 GST 之后有足够时间使所有诚实副本进入视图 $v$ 并将其 `NEW-VIEW` 消息送达 $L_v$。

## 2. 基础流式流程（沿用 HotStuff-2）

Carry-the-Tail 逐视图（view-by-view）推进，每个视图 $v$ 有唯一指定的 Leader $L_v$：

1. **提案与投票（Proposing & Voting）**：
   - 提案 $B_v$ 包含不透明载荷（payload）和元数据，元数据通过 $B_v.qc$ 引用 $L_v$ 已知的视图 $v$ 之前的最高已认证尾部。
   - 副本收到满足安全规则的 $B_v$ 后，向下一任 Leader 回复 `NEW-VIEW` 消息，携带对 $B_v$ 的签名分片（vote）。收集 $2F+1$ 份投票即可聚合出法定人数证书 $QC(B_v)$，称 $B_v$ 已**认证（certified）**。
2. **锁定规则（Locking）**：
   - 副本收到合法提案 $B_v$ 时，即**锁定在 $B_v.qc$ 上**（`lock ← B_v.qc`）。
   - 副本承诺：未来仅接受扩展该锁或携带**视图号不低于该锁**之 QC 的提案。
3. **提交规则（Commit Rule，Two-Chain）**：
   - 提交需要**两个连续成功的视图**：若 $L_v$ 为紧邻的前一提案 $B_{v-1}$ 形成了 $QC(v-1)$（即 $B_v.qc = QC(v-1)$），且 $B_v$ 又收集到 $2F+1$ 票形成 $QC(v)$，则 **$B_{v-1}$ 正式提交**。
   - 任意节点只要观察到链满足 $B_*.qc = QC(v)$ 且 $B_v.qc = QC(v-1)$，即可确知 $B_{v-1}$ 已提交。
4. **Leader 提案规则（Leader Proposal Rule）**：
   - Leader $L_v$ 在满足以下条件之一时发起提案：(a) 收到紧邻前一视图的 $QC(v-1)$（无故障快速响应路径）；或 (b) Pacemaker 触发超时（确保所有诚实副本的 `NEW-VIEW` 已送达）。

---

# 三、Carry 核心机制与协议设计

为在保持线性通信的前提下彻底封堵尾部分叉，Carry 提出了层层递进的**三大核心机制**：**空证书（EC）**、**尾部恢复（Reinstate）**与 **$\rho$-尾部韧性（$\rho$-Tail-Resilience）**。

## 1. 机制一：空证书跳过证明（Empty Certificate, EC）

- **空投票（Empty Vote, `⊥`）**：若副本在视图 $v$ 未对提案投票（如前任 Leader 宕机、提案未到达或超时），在向下一任 Leader 发送 `NEW-VIEW` 消息时，改为发送对空值 `⊥` 的签名分片。
- **空证书（EC）**：收集 $2F+1$ 个副本对视图 $v$ 的空投票 `⊥` 后聚合形成的门限签名，记作 $EC(v)$。与 QC 相同，EC 为常量大小，广播开销仅 $O(N)$。
- **合法跳过（Justified Skip）**：新 Leader 只有在附带 $EC(v)$ 时，才被允许跳过前序尾部 $B_v$（论文 Fig. 3c）。
- **核心约束**：只要有至少 **$F+1$ 个诚实副本**对 $B_v$ 投了票，全网最多只剩 $F$ 个诚实副本和 $F$ 个拜占庭副本能投 `⊥`（总数至多 $2F < 2F+1$），因此**绝不可能凑出 $EC(v)$**，恶意 Leader 无法伪造跳过证明。反之，若仅有 $\le F$ 个诚实副本投了 $B_v$，即便形成 $EC(v)$ 并跳过 $B_v$，也不会损害安全性或活性。

## 2. 机制二：未认证尾部恢复（Reinstating Uncertified Tails）

- **灰色地带（既无 QC 也无 EC）**：在网络迟缓或分裂投票场景下（例如 $N=4, F=1$ 时，2 个诚实副本投了 $B_2$，另 2 个副本投了 `⊥`，见论文 Fig. 3d），新 Leader $L_3$ **既凑不齐 $2F+1$ 票形成 $QC(2)$，也凑不齐 $2F+1$ 空票形成 $EC(2)$**。
  - 若效仿 BeeGees 让 $L_3$ 打包全部原始选票自证跳过，会导致高昂通信开销（连续 $F$ 坏主最坏达 $O(N^3)$ 词复杂度）。
- **Carry 的破局思路——“跳不过就带着走（Carry / Reinstate）”**：
  - 引入可选字段 $B_v.\text{reinstated}$（论文概览处亦记作 $B_v.\text{reinstate}$），**强制下一任 Leader 将最后一个（可能未认证的）已获投票提案 $T = B_x$ 完整嵌入（in full）到新提案 $B_v$ 中**，使其成为 $B_v$ 不可分割的一部分。
  - **双重收益**：
    1. **阻断单坏主尾部分叉**：新 Leader 必须“要么出 EC 证清白，要么把尾部 Reinstate 带着走”（论文 Fig. 4 perf2）；
    2. **加速迟缓 Leader 恢复**：当诚实 Leader 因网络延迟未能收齐完整 $2F+1$ 票时，无需作废重来，下任 Leader 会直接接棒恢复该提案，极大消除停顿。

```mermaid
flowchart TD
    Start["新 Leader L_v 收集 NEW-VIEW 中视图 u 的选票"] --> CheckQC{"视图 u 是否收齐<br/>2F+1 份提案投票?"}
    CheckQC -- 是 --> FormQC["聚合生成 QC(u)<br/>正常扩展 B_u"]
    CheckQC -- 否 --> CheckEC{"视图 u 是否收齐<br/>2F+1 份空投票 ⊥?"}
    CheckEC -- 是 --> FormEC["聚合生成 EC(u)<br/>附带 EC(u) 合法跳过 B_u"]
    CheckEC -- 否 --> Reinstate["灰色地带（分裂投票 / 迟缓提案）<br/>强制将最高获投尾部 T 完整嵌入<br/>B_v.reinstated = T"]
```

## 3. 机制三：$\rho$-尾部韧性（$\rho$-Tail-Resilience）对抗多坏主共谋

- **单步 Carry 的漏洞——连续两坏主共谋（论文 Fig. 4 perf3）**：
  仅检查紧邻的 1 个视图无法抵御两个连续恶意 Leader（$L_{v+1}, L_{v+2}$）的联手攻击：
  1. $L_{v+1}$ 在视图 $v+1$ 故意“摆烂失败”（不形成 $QC(v)$ 且不发提案），促使诚实副本在视图 $v+1$ 投出空票 `⊥`；
  2. $L_{v+2}$ 收集 $EC(v+1)$ 合法跳过 $B_{v+1}$，并**顺手跳过 $B_v$**——因为跳过更早的 $B_v$ 无需任何证明，且没有副本锁定在 $B_v$ 上。
- **泛化到过去 $\rho$ 个视图**：
  - 副本在 `NEW-VIEW` 消息中携带其**过去 $\rho$ 个视图的投票（可为空票 `⊥`）**，将 Carry 规则覆盖范围扩展至最近 $\rho$ 个视图（注：若本地锁距离当前视图不足 $\rho$，实际可进一步省略更早视图的投票以优化传输）。
  - 由此得到形式化抗分叉保证：

> [!note] Definition 1（$\rho$-Tail-Resilience，$\rho$-尾部韧性）
> 若提案 $T$ 的视图处于一连串 $\rho$ 个连续坏 Leader 之中（即 $T$ 之后紧跟 $\rho$ 个连续故障视图），则称 $T$ 是 **$\rho$-孤立的（$\rho$-isolated）**。在 GST 之后，**任何由诚实 Leader 提出、且非 $\rho$-孤立的提案 $T$，都保证会被纳入全局共识序列**。

- **吞吐量与开销权衡**：
  - 在每轮完整视图轮换中，至多仅有 $\lfloor F_{\text{actual}} / \rho \rfloor$ 个诚实提案可能因遭遇连续 $\rho$ 个坏主而被分叉，其余全部受到保护（论文 Fig. 4 perf4 展示 $2$-Tail-Resilience）。
  - 通信开销为 **$O(\rho N)$ 词复杂度**。在工程实践中选取较小的常数 $\rho$（例如 $\rho = 6$），既能保持**线性通信 $O(N)$**，又能保证极高常数比例的诚实提案提交；若配合随机化 Leader 轮换，连续出现 $\rho$ 个坏主的概率更是微乎其微。
  - **与 BeeGees AHL 性质的统一**：BeeGees 定义的 **Any-Honest-Leader commit（AHL）** 要求 GST 后任一诚实提案至多经 $k$ 个后续诚实视图即被提交。在 Carry 中只需将可调参数设为 **$\rho = F$**，即可**等价实现 AHL**，通信复杂度与 BeeGees 持平（$O(N^2)$），但协议逻辑显著更简洁，且生产环境可自由调节 $\rho$。

---

## 4. Carry-the-Tail 完整协议规则与交接流程

### （1）Carry 规则（Carry Rule）
视图 $v$ 的 Leader $L_v$ 所提议的区块 $B_v$ 合法，必须满足以下三项格式要求：
1. **Highest QC**：附带 $L_v$ 已知的最高法定人数证书 $QC(x)$，记为 $B_v.qc = QC(x)$（可包含由本次 `NEW-VIEW` 现场新聚合而成的 QC）；
2. **Reinstate**：若 $v - x \le \rho$，且 $L_v$ 对扩展 $B_x$ 的最高获投尾部 $T$ 收到的投票数少于 $2F+1$（未成 QC），则必须将 $T$ **完整**恢复为 $B_v.\text{reinstated} = T$；
3. **Justification**：若 $v - x \le \rho$，则必须为视图 $x$ 与 $v$ 之间所有**未被 $B_v$ 扩展**的视图附带空证书（EC）。
   - *递归附带优化*：若 $B_v.\text{reinstated} = T$ 存在，由于 $T$ 本身被诚实副本投票时已符合 Carry Rule，视图 $x$ 至 $\text{view}(T)$ 之间的空证书已**递归附带在被恢复区块的链条内**，故 $B_v$ 只需直接附带 $\text{view}(T)$ 到 $v$ 之间各视图的 EC。

### （2）副本投票规则（Voting Rule）
副本接受提案 $B_v$ 并为其投票，当且仅当同时满足：
1. **锁检查（Safety Lock）**：$B_v.qc$ 的视图号 $\ge$ 副本本地的 `lock`；
2. **Carry 合规性检查**：$B_v$ 严格遵守上述 **Carry Rule**。

*(注：Commit Rule 与 Leader Proposal Rule 完全沿用 HotStuff-2。)*

### （3）视图交接协议（Handover Protocol）

```mermaid
sequenceDiagram
    participant R as Replicas (N = 3F + 1)
    participant L as Incoming Leader L_v

    Note over R,L: 视图切换 / 交接阶段 (Handover)
    R->>L: NEW-VIEW (next_view = v, lock = highQC, votes[v-ρ .. v-1] 含空票 ⊥)
    
    Note right of L: 满足 Leader Proposal Rule<br/>(收到 QC(v-1) 或 Pacemaker 超时)<br/>1. 汇总/现场聚合最高 QC(x)<br/>2. 若 v-x ≤ ρ 且存在扩展 B_x 的最高未认证尾部 T:<br/>   设置 B_v.reinstated = T (in full)<br/>3. 聚合 view(T) 到 v 之间各视图的空证书 EC

    L->>R: Broadcast Proposal B_v (payload, B_v.qc = QC(x), B_v.reinstated?, ECs)

    Note left of R: 验证 Voting Rule:<br/>1. view(B_v.qc) ≥ lock<br/>2. B_v 满足 Carry Rule<br/>通过后更新 lock ← B_v.qc，投出对 B_v 的签名分片<br/>(若两连续视图成 QC 则提交前序区块)
```

---

# 四、安全性、活性与复杂度保证梳理

## 1. 安全性保证（Safety）

Carry-the-Tail 的安全性建立在 **HotStuff-2 锁机制**与 **Carry 机制零安全副作用**的双重基石之上，在任意网络异步期（包括 GST 之前）始终成立：

1. **同视图证书唯一性与 QC/EC 互斥性**：
   - 每个诚实副本在每个视图 $v$ 至多签发**一次**投票：要么投给某个唯一合法提案 $B_v$，要么投给空值 `⊥`。
   - 由于总节点数 $N = 3F + 1$，任意两个大小为 $2F+1$ 的法定人数交集至少包含 $(2F+1)+(2F+1)-(3F+1) = F+1$ 个副本，其中至少有 **$1$ 个诚实副本**。
   - 由此同时导出两条核心不变式：
     - **同视图 QC 唯一性**：同一视图 $v$ 不可能对两个冲突提案同时形成 QC；
     - **QC 与 EC 绝对互斥**：同一视图 $v$ 不可能同时存在 $QC(B_v)$ 与 $EC(v)$。
2. **提交不可逆转（Agreement）**：
   - 假设提案 $B_{v-1}$ 按 Two-Chain 规则被提交，则必然存在 $QC(v-1)$ 与 $QC(v)$（满足 $B_v.qc = QC(v-1)$）。
   - 形成 $QC(v)$ 意味着至少 $2F+1$ 个副本（其中至少 **$F+1$ 个诚实副本**）接受并投票给了 $B_v$。按照锁定规则，这至少 $F+1$ 个诚实副本均已更新本地 `lock` 至视图 $\ge v-1$（至少锁定在 $QC(v-1)$ 上）。
   - 对任意更高视图 $v' > v$，若某提案 $B_{v'}$ 能形成新的 $QC(v')$，其投票集合必与上述 $F+1$ 个已锁定诚实副本存在至少 $1$ 个诚实交集。依据 Voting Rule 条件 1，该诚实副本仅在 $\text{view}(B_{v'}.qc) \ge \text{lock} \ge v-1$ 时才会投票。
   - 经对视图号归纳可知，所有视图 $\ge v-1$ 的 QC 均必然扩展 $B_{v-1}$，从而杜绝任何与 $B_{v-1}$ 冲突的提案被提交。
3. **Carry 规则不破坏安全性**：
   - Voting Rule 在 HotStuff-2 原有安全锁检查基础上仅做**逻辑与（AND）收紧**（额外要求符合 Carry Rule），不会放行任何违反锁约束的冲突提案。
   - 被恢复的未认证尾部 $B_v.\text{reinstated} = T$ 并非绕过共识单独生效，而是作为 $B_v$ 载荷的组成部分，严格要求 $T$ 扩展 $B_v.qc$，并随 $B_v$ 一同参与认证与两链提交。

## 2. 活性与抗尾部分叉保证（Liveness & $\rho$-Tail-Resilience）

### （1）活性（Liveness）
在 GST 之后，一旦进入诚实 Leader $L_v$ 的视图，线性 Pacemaker 保证所有诚实副本（至少 $2F+1$ 个）的 `NEW-VIEW` 消息送达 $L_v$：
- **满足锁条件**：$L_v$ 必然收到全网所有诚实副本的 `lock`，选出的最高 $B_v.qc = QC(x)$ 视图号必然 $\ge$ 任意诚实副本的 `lock`，所有诚实副本都会通过 Voting Rule 条件 1。
- **必然可构造满足 Carry Rule 的提案**：
  - 若 $v - x > \rho$，无需 Reinstate 与 EC，自动满足 Carry Rule。
  - 若 $v - x \le \rho$，考虑视图区间 $(x, v)$ 中所有诚实副本的投票记录：
    - 若某区块凑齐 $2F+1$ 票，则 $L_v$ 现场聚合其 QC，直接抬高最高 QC 视图 $x$；
    - 否则，令 $T$ 为扩展 $B_x$ 的**最高获投未认证尾部**（若存在）。由于 $T$ 曾获诚实副本投票，其自身已递归携带 $(x, \text{view}(T))$ 所需的证明，$L_v$ 只需将 $T$ 完整恢复进 $B_v.\text{reinstated}$；
    - 对于 $(\text{view}(T), v)$（或无 $T$ 时的 $(x, v)$）中的每一个中间视图 $u$，既无更高的获投扩展块，诚实副本在这些视图中投出的必然是空票 `⊥`，因此 $L_v$ 必然能收集到至少 $2F+1$ 份空票并聚合出 $EC(u)$！
  - 因此，诚实 Leader $L_v$ 提出的 $B_v$ 必然通过全体诚实副本的 Voting Rule 验证并形成 $QC(v)$。当连续两个视图为诚实 Leader（或形成连续两视图 QC）时，提案立即提交。

### （2）$\rho$-尾部韧性证明直觉
设诚实 Leader $L_u$ 在 GST 之后提出合法区块 $T = B_u$，且 $T$ 不是 $\rho$-孤立的（即在视图 $u+1, \dots, u+\rho$ 内至少出现一位诚实 Leader $L_v$）：
1. 因处于 GST 后且 $L_u$ 诚实，所有 $\ge 2F+1$ 个诚实副本都会收到 $T$ 并为其投票（诚实票数 $\ge 2F+1 \ge F+1$）。
2. 由 QC/EC 互斥性可知，**视图 $u$ 绝不可能形成 $EC(u)$**。
3. 因此，在接下来的 $\rho$ 个视图内，任何企图直接跳过 $T$（既不形成/扩展 $QC(u)$、也不通过 `reinstated` 携带 $T$）的恶意提案都因无法提供 $EC(u)$ 而被所有诚实副本拒签。
4. 截至诚实 Leader $L_v$（$v - u \le \rho$）上任时，$L_v$ 必然从诚实副本的 `NEW-VIEW` 中获得对 $T$ 的投票，从而要么直接聚合 $QC(u)$ 扩展 $T$，要么将 $T$ 完整 Reinstate 进 $B_v$。最终 $T$ 必被纳入全局提交序列。

## 3. 复杂度分析

| 复杂度指标 | Carry-the-Tail 表现 | 说明 |
| :--- | :---: | :--- |
| **单视图词通信复杂度（稳态 / 均摊）** | $O(\rho N)$ $\xrightarrow{\text{常数 }\rho}$ **$O(N)$** | `NEW-VIEW` 含至多 $\rho$ 份投票；提案含 1 个 QC + 至多 $\rho$ 个常量大小 EC + 可能的恢复尾部 |
| **最坏情况通信复杂度（连续 $F$ 坏主级联）** | $O(\rho F N)$ $\xrightarrow{\text{常数 }\rho}$ **$O(N^2)$** | 搭配线性 Pacemaker，匹配 Dolev-Reischuk $\Omega(N^2)$ 最优下界 |
| **密码学计算开销** | 门限签名聚合 / 验签 | 仅需轻量级门限签名，完全免去 SNARK 证明生成开销 |

---

# 五、与普通 HotStuff 及相关协议的对比改进

Carry-the-Tail 的整体提升由两部分叠加而成：**底座升级（普通三阶段 HotStuff $\to$ 两阶段 HotStuff-2）** + **核心增量机制（Carry）**。

## 1. Carry-the-Tail vs. 普通 HotStuff（Chained HotStuff）vs. HotStuff-2

| 对比维度 | 普通 HotStuff<br>（Chained HotStuff, PODC'19） | HotStuff-2（2023） | Carry-the-Tail<br>（HotStuff-2 + Carry, DISC'25） |
| :--- | :--- | :--- | :--- |
| **提交链长 / 正常延迟** | **Three-Chain（3 阶段）**：需连续 3 个视图成 QC 才提交 | **Two-Chain（2 阶段）**：需连续 2 个视图成 QC 即提交 | **Two-Chain（2 阶段）**：沿用 HotStuff-2，较普通 HotStuff 减少 1 轮提交延迟 |
| **上锁时机（Locking）** | 收到 Two-Chain（`precommitQC`）时上锁，多一阶段以换取任意换主时的乐观响应性 | 收到 $B_v$ 直接锁 $B_v.qc$；连续正常视图响应推进，故障换主依赖 Pacemaker 超时同步 | 沿用 HotStuff-2 锁规则，并借 Carry 减少迟缓 Leader 引发的停顿 |
| **投票与证书体系** | 仅支持对提案投票，仅产生 **QC** | 仅支持对提案投票，仅产生 **QC** | 支持提案投票 + **空投票（`⊥`）**，同时支持 **QC** 与 **空证书 EC** |
| **跳过前序提案的约束** | **无约束**：新 Leader 可随意忽略前任已收到的投票，直接用旧 `highQC` 提案（填哑节点） | **无约束**：同左，恶意/迟缓新 Leader 可无成本抛弃前任尾部 | **强约束（Carry Rule）**：过去 $\rho$ 视图内跳过必须出示 **EC**，否则必须 **`reinstated` 完整带走** |
| **`NEW-VIEW` 消息载荷** | 视图号 + 最高 `prepareQC`（1 项） | 视图号 + 最高 QC（`lock`） | 视图号 + 最高 QC（`lock`）+ **过去 $\rho$ 视图投票（含空票）** |
| **抗尾部分叉能力** | **极脆弱**：$F$ 坏主穿插导致 $O(N)$ 吞吐量暴跌与 $O(N)$ 延迟增长 | **极脆弱**：同样面临 $O(N)$ 性能退化 | **$\rho$-尾部韧性**：每轮至多损毁 $\lfloor F_{\text{actual}}/\rho \rfloor$ 个诚实提案，保证高常数比例提交；$\rho=F$ 时等价 AHL |
| **迟缓 Leader（Straggler）容错** | 未凑齐 $2F+1$ 票则提案彻底作废，白白浪费一轮 | 同左，未成 QC 即丢失 | 即使前任迟缓未收满 $2F+1$ 票，只要未成 EC，下任自动 **Reinstate 接棒**，无需等待完整法定人数即可安全推进 |
| **稳态 / 均摊通信复杂度** | $O(N)$ | $O(N)$ | $O(\rho N)$（常数 $\rho$ 下仍为 **$O(N)$**） |
| **最坏情况通信复杂度** | $O(N^2)$（连续 $F$ 坏主） | $O(N^2)$（连续 $F$ 坏主） | $O(\rho N^2)$（常数 $\rho$ 下保持最优 **$O(N^2)$**） |

## 2. 相对普通 HotStuff 的四大核心改进总结

1. **从“无防御尾部分叉”到“$\rho$-尾部韧性”**：
   普通 HotStuff 允许新 Leader 仅凭任意历史 `highQC` 发起提案（并用哑节点跳过未成 QC 的中间视图），给恶意 Leader 留下了直接吞掉前任 $2F+1$ 份诚实投票的攻击面。Carry 通过 **EC 合法跳过证明 + 过去 $\rho$ 视图投票溯源**，彻底剥夺了单个及少于 $\rho$ 个连续恶意 Leader 随意丢弃诚实提案的能力，将最坏吞吐退化从 $O(N)$ 级雪崩遏制为极低的常数损耗（$F_{\text{actual}}/\rho$）。
2. **从“未成 QC 即作废”到“Reinstate 接棒带走”**：
   普通 HotStuff 中若某视图仅收到 $F+1 \sim 2F$ 票（未达法定人数），该提案只能被抛弃。Carry 创新性地用 **`reinstated` 嵌入恢复**替代了高通信开销的“全票跳过证明”，既避免了复杂度膨胀，又顺带解决了迟缓 Leader 导致的频繁停顿问题。
3. **从“三阶段提交”到“两阶段提交”**：
   基于 HotStuff-2 底座，将普通 Chained HotStuff 的 Three-Chain 提交压缩为 Two-Chain 提交，正常路径提交延迟降低一轮。
4. **保持线性通信与极简架构的“即插即用”性**：
   在修补尾部分叉这一重大缺陷的同时，没有像传统防御方案那样牺牲线性通信（无需 $O(N^2)$ 选票广播）或引入沉重密码学假设（无需 SNARK）；且 Carry 本身作为通用插件，不仅可用于 HotStuff-2，也可迁移至其他 HotStuff 家族流式协议中，并通过参数 $\rho$ 在通信开销与抗连环坏主强度之间灵活权衡。

## 3. 横向定位：与主流抗尾部分叉协议对比

| 协议 | 抗尾部分叉保证 | 单视图通信复杂度 | 最坏情况通信复杂度 | 密码学依赖 | 协议灵活性 |
| :--- | :--- | :---: | :---: | :--- | :--- |
| **普通 HotStuff / HotStuff-2** | 无（$O(N)$ 性能退化） | $O(N)$ | $O(N^2)$ | 门限签名 | 极简 |
| **BeeGees（无 SNARK）** | AHL（任意诚实 Leader 提交） | $O(N^2)$ | $O(N^3)$（全票跳过证明） | 门限签名 | 换主逻辑复杂 |
| **BeeGees（SNARK）/ MonadBFT / VBFT** | AHL / 抗分叉 | $O(N)$ | $O(N^2)$ | **高开销 SNARK** | 计算瓶颈明显 |
| **Carry-the-Tail ($\rho$ 为常数)** | **$\rho$-尾部韧性**（高常数比例提交） | **$O(N)$** | **$O(N^2)$** | **门限签名** | **可调参数 $\rho$，逻辑简洁** |
| **Carry-the-Tail ($\rho = F$)** | **AHL**（与 BeeGees 等价） | $O(N^2)$ | $O(N^3)$ | 门限签名 | 统一框架兼容 AHL |
