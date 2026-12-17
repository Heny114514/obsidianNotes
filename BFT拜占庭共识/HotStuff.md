> 参考论文：[[BFT拜占庭共识/papers/Yin 等 - 2019 - HotStuff BFT Consensus with Linearity and Responsiveness.pdf|Yin 等 - 2019 - HotStuff: BFT Consensus with Linearity and Responsiveness (PODC '19)]]

# 一、背景与核心贡献

## 1. 传统 BFT 的扩展性困境（The Scaling Challenge）

在部分同步网络模型（Partial Synchrony）下，以 [[BFT拜占庭共识/PBFT.md|PBFT]] 为代表的经典 BFT 状态机复制（SMR）协议大多围绕**两阶段（Two-Phase）范式**构建：
- **第一阶段**：通过收集 $(n-f)$ 个投票形成法定人数证书（Quorum Certificate, QC），保证同一视图内提案的唯一性；
- **第二阶段**：确保下一个 Leader 能够说服副本为安全提案投票。

但在节点规模扩大到数百甚至上千个的联盟链场景下，两阶段范式的核心痛点在于**视图切换（View-Change）**：
1. **高通信复杂度**：新 Leader 必须收集并转发来自 $(n-f)$ 个副本的视图切换证明（各自报告其已知最高的 QC），以向全网自证所选提案的安全性。仅统计认证器（签名/MAC）数量：
   - PBFT 单次 View-Change 需 $O(n^3)$ 个认证器，连续 $f$（即 $O(n)$）次换主达 $O(n^4)$；
   - 即使结合门限签名（如 SBFT），单次 View-Change 仍需 $O(n^2)$，连续换主达 $O(n^3)$。
2. **协议复杂且易出错**：稳态路径与换主路径割裂，工程实现极易引入安全或活性漏洞（如 Zyzzyva 曾被发现的安全性缺陷）。
3. **简化换主协议牺牲了响应性**：区块链领域的 Tendermint 与 Casper 虽然简化了换主逻辑（引入门限签名优化后可实现线性通信），但为了避免“诚实节点持有的最高 QC 未被新 Leader 感知”导致的死锁，被迫在关键步骤引入**等待最大网络延迟上界 $\Delta$** 的同步等待机制，从而放弃了**乐观响应性（Optimistic Responsiveness）**。

## 2. HotStuff 的核心突破

HotStuff 是**首个在部分同步模型下同时实现以下两大特性的 BFT SMR 协议**：

- **线性视图切换（Linear View Change）**：在全局稳定时间（GST）之后，任何正确 Leader（**包括换主后的新 Leader**）驱动一次共识决策仅需发送 $O(n)$ 个认证器；即使在最坏情况下发生连续 $f$ 次 Leader 故障，达成一次共识的总认证器复杂度也仅为 $O(fn) = O(n^2)$。
- **乐观响应性（Optimistic Responsiveness）**：在 GST 之后，任何正确 Leader 一旦被指定，只需等待最先到达的 $(n-f)$ 个响应即可构造出能够推进共识的提案，共识推进速度仅取决于**实际网络延迟**，完全独立于已知最大网络延迟上界 $\Delta$。

> [!tip] 核心设计直觉：以“多一阶段”换“线性 + 响应性 + 极简架构”
> HotStuff 将传统两阶段扩展为**三阶段投票核心（PREPARE / PRE-COMMIT / COMMIT）**。新增的 `PRE-COMMIT` 阶段允许副本在投票后“安全地改变主意”，使新 Leader 只需直接挑选自己见过的最高 QC 即可提案，无需携带 $O(n)$ 份证明材料。
> - 换主成本与稳态运行成本完全一致，天然支持**高频轮换 Leader**（有利于区块链的链质量 Chain Quality）；
> - 新增阶段只耗费实际网络延迟（远小于 $\Delta$），且各阶段高度对称，极易通过**流水线化（Chained HotStuff）**消除吞吐量影响；
> - 安全性规则（投票与提交规则）与活性机制（**Pacemaker**）彻底解耦。

## 3. 主流 BFT 协议对比（论文 Table 1）

下表对比了各协议在 **GST 之后**达成一次共识的认证器复杂度与响应性：

| 协议 | 正确 Leader（稳态） | Leader 故障（单次 View-Change） | $f$ 次连续 Leader 故障 | 乐观响应性（Responsiveness） |
| :--- | :---: | :---: | :---: | :---: |
| DLS | $O(n^4)$ | $O(n^4)$ | $O(n^4)$ | ✗ |
| PBFT | $O(n^2)$ | $O(n^3)$ | $O(fn^3)$ | ✓ |
| SBFT | $O(n)$ | $O(n^2)$ | $O(fn^2)$ | ✓ |
| Tendermint / Casper | $O(n^2)$ | $O(n^2)$ | $O(fn^2)$ | ✗ |
| Tendermint\* / Casper\* | $O(n)$ | $O(n)$ | $O(fn)$ | ✗ |
| **HotStuff** | **$O(n)$** | **$O(n)$** | **$O(fn)$** | **✓** |

*\*注：Tendermint\* / Casper\* 指采用门限签名聚合选票后的优化版本（原论文未提及该优化）。*

---

# 二、系统模型与密码学原语

## 1. 节点与网络模型
- **节点配置**：固定集合共 $n = 3f + 1$ 个副本（Replica），其中至多 $f$ 个为拜占庭故障节点（由协调敌手控制，敌手知晓其全部内部状态与密钥），其余至少 $2f + 1$ 个为诚实节点。
- **通信信道**：点对点（point-to-point）、经认证（authenticated）且可靠（reliable）。文中“广播（broadcast）”指诚实发送者向所有副本（包括自身）发送相同的点对点消息。
- **部分同步模型（Partial Synchrony, DLS）**：存在已知的消息传输时间上界 $\Delta$ 与未知的**全局稳定时间（GST）**。在 GST 之后，任意两个诚实副本间的消息均在 $\Delta$ 时间内到达。
  - **安全性（Safety）**：在任意异步/同步时期**始终成立**；
  - **活性（Liveness）**：在 GST 之后的有界时间内**保证推进**（依据 FLP 不可能定理，GST 之前无法确定性保证活性）。

## 2. 密码学原语
1. **$(k, n)$-门限签名（Threshold Signatures）**：
   - 全网共享一个公钥，每个副本 $i$ 持有独立私钥，阈值取 $k = 2f + 1 = n - f$。
   - **部分签名**：$\rho_i \leftarrow \text{tsign}_i(m)$；
   - **签名聚合**：收集 $k$ 个不同副本对同一消息 $m$ 的有效部分签名，通过 $\sigma \leftarrow \text{tcombine}(m, \{\rho_i\}_{i \in I})$ 合成**单个常量大小**的数字签名 $\sigma$；
   - **验证**：任意副本可通过全局公钥执行 $\text{tverify}(m, \sigma)$ 验证；
   - **不可伪造性**：敌手若对诚实节点预言机查询次数严格少于 $k - f = f + 1$ 次，则伪造出有效签名的概率可忽略。
2. **抗碰撞哈希函数（Collision-Resistant Hash Function）** $h(\cdot)$：用于生成唯一消息摘要与树节点的父指针。

## 3. 复杂度度量：认证器复杂度（Authenticator Complexity）
定义为 GST 之后为达成一次共识决策，所有副本收到的**认证器**（单个部分签名或完整门限签名）总数。论文采用该指标而非单纯的比特复杂度或消息复杂度，原因有三：
1. 与比特复杂度类似，屏蔽无关的传输拓扑细节（$n$ 条各含 1 个认证器的消息与 1 条含 $n$ 个认证器的消息等价）；
2. 持续运行的状态机复制中视图号单调递增导致比特长度无界，认证器复杂度不受此影响；
3. 密码学签名/验签是实际系统中最耗时的计算瓶颈，该指标同时直观反映了计算开销。

---

# 三、Basic HotStuff 协议设计

HotStuff 面向状态机复制（SMR）问题：客户端向副本发送命令并等待 $f+1$ 个一致回复，副本则通过一系列单调递增编号的**视图（View）**对命令日志达成全序共识。每个 `viewNumber` 都有全网公认的唯一 Leader。

## 1. 核心数据结构与本地状态

1. **树与分支（Tree & Branches）**：
   - 每个副本本地维护一棵待定命令树。每个树节点 `node` 封装提案命令（或一批命令）`cmd`、协议元数据及指向父节点的哈希链接 `parent`（`createLeaf(parent, cmd)`）。
   - 从某节点沿 `parent` 指针回溯至根节点的路径称为该节点引导的**分支（branch）**。
   - **冲突（Conflicting）**：若两个分支互不为对方的扩展（即不存在祖先-后代关系），则称这两个分支（及对应节点）相互冲突。
   - *交付前提*：副本仅在本地树中已存在某节点引导的完整分支后，才会交付对应消息（落后副本可通过拉取缺失节点追赶）。
2. **消息格式（Messages）**：
   - 统一通过 `Msg(type, node, qc)` 构造，包含字段：
     - `m.type` $\in \{\texttt{NEW-VIEW}, \texttt{PREPARE}, \texttt{PRE-COMMIT}, \texttt{COMMIT}, \texttt{DECIDE}\}$
     - `m.viewNumber`：发送者当前视图号 `curView`
     - `m.node`：提案节点（所提议分支的叶子节点）
     - `m.justify`：可选字段，Leader 用其携带各阶段的 QC，副本在 `NEW-VIEW` 中用其携带本地最高的 `prepareQC`
   - 副本投票消息由 `voteMsg(type, node, qc)` 构造，附加部分签名：`m.partialSig` $\leftarrow \text{tsign}_r(\langle m.\text{type}, m.\text{viewNumber}, m.\text{node} \rangle)$。
3. **法定人数证书（QC, Quorum Certificate）**：
   - 针对同一三元组 $\langle \text{type}, \text{viewNumber}, \text{node} \rangle$，收集 $(n-f) = 2f+1$ 份有效投票后，经 `tcombine` 合成的单一聚合签名凭证。
   - 合法性定义：称一个 $qc$ 是**有效的（valid）**，当且仅当 $\text{tverify}(\langle qc.\text{type}, qc.\text{viewNumber}, qc.\text{node} \rangle, qc.\text{sig}) = \text{true}$。
4. **本地簿记变量（Bookkeeping Variables）**：
   - `curView`：当前视图号，初始为 1，在完成一次决策或触发 `nextView` 超时中断时递增；
   - `prepareQC`：初始为 $\bot$，记录副本曾投过 `PRE-COMMIT` 票的最高 `prepareQC`；
   - `lockedQC`：初始为 $\bot$，记录副本曾投过 `COMMIT` 票的最高 `precommitQC`（即**锁**）。

## 2. 协议执行流程（星型通信 + 四阶段）

Basic HotStuff（论文 Algorithm 2）在每个视图内采用**星型通信模式**（所有阶段均由 Leader 广播、副本单播回复 Leader），包含三个投票阶段（`PREPARE`、`PRE-COMMIT`、`COMMIT`）和一个提交广播阶段（`DECIDE`）：

```mermaid
sequenceDiagram
    participant R as Replicas (n = 3f + 1)
    participant L as Leader (curView)

    Note over R,L: 1. PREPARE 阶段（含视图切换收集）
    R->>L: NEW-VIEW (prepareQC) [收集 n-f 个]
    Note right of L: highQC = 视图最高的 prepareQC<br/>curProposal = createLeaf(highQC.node, cmd)
    L->>R: Broadcast PREPARE (curProposal, highQC)
    Note left of R: 检查 extends 且 safeNode(...) 为真
    R->>L: Vote PREPARE (partialSig) [收集 n-f 个]

    Note over R,L: 2. PRE-COMMIT 阶段（更新 prepareQC）
    Note right of L: prepareQC = QC(PREPARE votes)
    L->>R: Broadcast PRE-COMMIT (⊥, prepareQC)
    Note left of R: 更新 prepareQC ← m.justify
    R->>L: Vote PRE-COMMIT (partialSig) [收集 n-f 个]

    Note over R,L: 3. COMMIT 阶段（上锁 lockedQC）
    Note right of L: precommitQC = QC(PRE-COMMIT votes)
    L->>R: Broadcast COMMIT (⊥, precommitQC)
    Note left of R: 上锁 lockedQC ← m.justify (Line 25)
    R->>L: Vote COMMIT (partialSig) [收集 n-f 个]

    Note over R,L: 4. DECIDE 阶段（提交执行）
    Note right of L: commitQC = QC(COMMIT votes)
    L->>R: Broadcast DECIDE (⊥, commitQC)
    Note left of R: 执行分支命令并回复客户端<br/>curView++，向下一 Leader 发送 NEW-VIEW
```

各阶段核心逻辑如下：

### （1）`PREPARE` 阶段
- **Leader 侧**：等待收集来自上一视图 `curView - 1` 的 $(n-f)$ 条 `NEW-VIEW` 消息，从中选出 `viewNumber` 最高的 `prepareQC` 记为 `highQC`。由于 `highQC` 是 $(n-f)$ 个副本中的最高者，任何更高视图都不可能已达成提交决策，因此 `highQC.node` 引导的分支是安全的。Leader 调用 `createLeaf(highQC.node, cmd)` 在其尾部追加新命令生成 `curProposal`，并广播 `Msg(PREPARE, curProposal, highQC)`。
- **Replica 侧**：收到当前视图 Leader 的 `PREPARE` 消息 $m$ 后，验证：
  1. `m.node` 扩展自 `m.justify.node`；
  2. 核心谓词 `safeNode(m.node, m.justify)` 返回 `true`。
  若均满足，则向 Leader 回复带部分签名的 `PREPARE` 投票。

> [!important] 核心谓词：`safeNode(node, qc)`（Algorithm 1, Lines 25–27）
> ```text
> function safeNode(node, qc)
>     return (node extends from lockedQC.node)       // 安全性规则 (Safety Rule)
>         ∨  (qc.viewNumber > lockedQC.viewNumber)   // 活性规则 (Liveness Rule)
> ```
> - **安全性规则（Line 26）**：新提案分支直接扩展自本地当前锁定的节点 `lockedQC.node`；
> - **活性规则（Line 27）**：新提案携带的 `m.justify`（即 `highQC`）的视图号严格高于本地锁 `lockedQC` 的视图号——允许副本安全地“解锁/覆盖”一个陈旧的锁以保证活性。
> - 两条规则取**逻辑或**，满足其一即可投票。

### （2）`PRE-COMMIT` 阶段
- **Leader 侧**：收集到 $(n-f)$ 个当前视图的 `PREPARE` 投票后，聚合生成 `prepareQC`，广播 `Msg(PRE-COMMIT, ⊥, prepareQC)`。
- **Replica 侧**：验证 `m.justify` 匹配 `(PREPARE, curView)` 后，更新本地变量 **`prepareQC ← m.justify`**（Line 17），并向 Leader 发送 `PRE-COMMIT` 投票。

### （3）`COMMIT` 阶段
- **Leader 侧**：收集到 $(n-f)$ 个当前视图的 `PRE-COMMIT` 投票后，聚合生成 `precommitQC`，广播 `Msg(COMMIT, ⊥, precommitQC)`。
- **Replica 侧**：验证 `m.justify` 匹配 `(PRE-COMMIT, curView)` 后，**更新本地锁 `lockedQC ← m.justify`**（Line 25），并向 Leader 发送 `COMMIT` 投票。
  - **关键作用**：副本在此刻才被锁定在 `precommitQC` 上，而非在 `PRE-COMMIT` 阶段就上锁。这是保护已提交提案安全、同时又不破坏乐观响应性的关键。

### （4）`DECIDE` 阶段与 `Finally` 视图切换
- **Leader 侧**：收集到 $(n-f)$ 个当前视图的 `COMMIT` 投票后，聚合生成 `commitQC`，广播 `Msg(DECIDE, ⊥, commitQC)`。
- **Replica 侧**：收到合法的 `DECIDE` 消息后，确认 `commitQC` 对应的分支已提交，按序执行新提交的命令并回复客户端。
- **`nextView` 中断与 `Finally`**：在任一阶段的等待期间，若超时触发 `nextView(curView)` 中断（或正常完成 `DECIDE`），副本立即跳转至 `Finally` 块，向 `leader(curView + 1)` 发送 `Msg(NEW-VIEW, ⊥, prepareQC)`，并递增 `curView` 进入下一视图。

---

# 四、安全性、活性与复杂度严格证明

## 1. 安全性保证（Safety）

安全性要求：**任意两个冲突的节点绝不可能被诚实副本同时提交**。证明由以下两个核心结论完成（论文 Section 4.4）：

### Lemma 1（同视图同阶段唯一性）
> **引理 1**：对于任意两个有效的法定人数证书 $qc_1, qc_2$，若 $qc_1.\text{type} = qc_2.\text{type}$ 且 $qc_1.\text{node}$ 与 $qc_2.\text{node}$ 冲突，则必有 $qc_1.\text{viewNumber} \ne qc_2.\text{viewNumber}$。

**证明（反证法 + 法定人数交集）**：
假设 $qc_1.\text{viewNumber} = qc_2.\text{viewNumber} = v$。由于每个有效 QC 至少需要 $n - f = 2f + 1$ 个不同副本的部分签名，而全网共 $n = 3f + 1$ 个副本，根据抽屉原理，两个投票集合至少有 $(2f+1) + (2f+1) - (3f+1) = f + 1$ 个重叠副本。由于拜占庭节点至多有 $f$ 个，这 $f+1$ 个副本中**至少存在 1 个诚实副本**在视图 $v$ 的同一阶段投了两次票。但协议伪代码规定每个诚实副本在每个视图的每个阶段至多投票一次，导出矛盾。$\square$

---

### Theorem 2（全局安全性：无双提交）
> **定理 2**：若节点 $w$ 与 $b$ 相互冲突，则不可能两者均被诚实副本提交。

**证明（反证法 + 最小冲突切换点）**：
1. **假设存在双提交**：假设存在有效 `commitQC` 记为 $qc_1$（节点 $w$，视图 $v_1$）与有效 `commitQC` 记为 $qc_2$（节点 $b$，视图 $v_2$）。由 **Lemma 1** 可知 $v_1 \ne v_2$，不失一般性假设 $v_1 < v_2$。
2. **定义第一个切换点（First Switching Point）$qc_s$**：
   定义关于任意 `prepareQC` 的谓词：
   $$E(\text{prepareQC}) \triangleq (v_1 < \text{prepareQC.viewNumber} \le v_2) \land (\text{prepareQC.node 与 } w \text{ 冲突})$$
   令 $qc_s$ 为所有满足 $E$ 的有效 `prepareQC` 中视图号最小的一个，记其视图号为 $v_s = qc_s.\text{viewNumber}$：
   $$qc_s \triangleq \arg\min_{\text{prepareQC}} \left\{ \text{prepareQC.viewNumber} \mid \text{prepareQC 有效} \land E(\text{prepareQC}) \right\}$$
   *存在性*：由于视图 $v_2$ 中为 $b$ 形成了 `commitQC`，此前必然形成了关于 $b$ 的 `prepareQC`（且 $b$ 与 $w$ 冲突），因此满足条件的 $qc_s$ 必然存在。
3. **法定人数相交定位诚实副本 $r$**：
   形成 $qc_1$（`COMMIT` 阶段）需要 $2f+1$ 个部分签名，形成 $qc_s$（`PREPARE` 阶段）也需要 $2f+1$ 个部分签名。两者交集中必然至少存在 1 个诚实副本；令 $r$ 为既参与签发了 $qc_1$、又最早参与签发了 $qc_s$ 的诚实副本。（若不存在这样的 $r$，则 $qc_1.\text{sig}$ 或 $qc_s.\text{sig}$ 必有一个无法凑齐 $2f+1$ 票而被伪造，与门限签名安全性矛盾。）
4. **追踪副本 $r$ 的锁状态**：
   - 在视图 $v_1$ 中，$r$ 为 $qc_1$ 投 `COMMIT` 票之前，已在 Algorithm 2 Line 25 将本地 `lockedQC` 更新为关于 $w$ 的 `precommitQC`（视图为 $v_1$）。
   - 在 $qc_s$ 形成之前，$r$ 对 $w$（或 $w$ 的后代）的锁**不可能被替换为冲突分支上的锁**。理由如下：根据协议顺序，副本只有先在 `PRE-COMMIT` 阶段见过对应 `prepareQC`（Line 17），后续才能在 `COMMIT` 阶段更新 `lockedQC`（Line 25）；若 $r$ 在视图 $v_s$ 之前已改锁到冲突分支，说明存在视图介于 $(v_1, v_s)$ 之间的冲突 `prepareQC`，这与 $v_s$ 的**最小性**矛盾！
   - 因此，当视图 $v_s$ 到达 `PREPARE` 阶段时，$r$ 的 `lockedQC` 视图号满足 $\text{lockedQC.viewNumber} \ge v_1$，且 `lockedQC.node` 为 $w$ 或 $w$ 的扩展分支。
5. **在 `safeNode` 处导出矛盾**：
   考察 $r$ 在视图 $v_s$ 的 `PREPARE` 阶段收到携带 $m.\text{node} = qc_s.\text{node}$ 的提案消息 $m$ 时调用 `safeNode(m.node, m.justify)`：
   - **安全性规则（Line 26）**：因 $m.\text{node} = qc_s.\text{node}$ 与 $w$ 冲突，必然不扩展自 `lockedQC.node`，故为 **`false`**；
   - **活性规则（Line 27）**：$m.\text{justify}$ 是视图 $< v_s$ 的有效 `prepareQC`，且 $m.\text{node}$ 必须扩展自 $m.\text{justify.node}$。若 $m.\text{justify.viewNumber} > v_1$，则该 `prepareQC` 与 $w$ 冲突（因为其后代 $m.\text{node}$ 与 $w$ 冲突），违背 $v_s$ 的最小性！故必有 $m.\text{justify.viewNumber} \le v_1 \le \text{lockedQC.viewNumber}$，活性规则也为 **`false`**。
   - 两条析取条件皆假，`safeNode` 必返回 `false`，因此 $r$ 不可能为 $qc_s$ 投 `PREPARE` 票，与前提矛盾！

由此得证，冲突节点不可同时提交。$\square$

---

## 2. 活性保证（Liveness）与乐观响应性

协议中的 `leader()` 与 `nextView()` 不影响安全性，只影响活性。称两个有效 QC 相互**匹配（match）**，若它们的 `node` 与 `viewNumber` 均相同。

### Lemma 3（锁与 `prepareQC` 的传播不变量）
> **引理 3**：若存在任意一个诚实副本处于锁定状态 `lockedQC = precommitQC`，则至少有 $f + 1$ 个诚实副本曾为匹配该 `lockedQC` 的 `prepareQC` 投过票（即在本地保存了该 `prepareQC`）。

**证明**：诚实副本要将 `lockedQC` 设置为 `precommitQC`，必须收到了有效的 `precommitQC`，这要求有 $(n-f) = 2f+1$ 个副本在 `PRE-COMMIT` 阶段针对匹配的 `prepareQC` 投了 `PRE-COMMIT` 票（在投票前于 Line 17 将本地 `prepareQC` 更新为该值）。在这 $2f+1$ 个副本中，至多有 $f$ 个拜占庭节点，因此**至少有 $f+1$ 个诚实副本**已经持有该 `prepareQC`（或在更高视图更新为更高的 `prepareQC`）。$\square$

### Theorem 4（GST 后的活性与乐观响应性）
> **定理 4**：在 GST 之后，存在有界时间段 $T_f$，只要所有诚实副本在 $T_f$ 时间内都停留在视图 $v$ 且视图 $v$ 的 Leader 是诚实的，系统必将达成一次共识决策。

**证明**：
1. 设全网所有副本（含 Leader 自身）中持有的最高锁为 $\text{lockedQC} = \text{precommitQC}^*$。
2. 根据 **Lemma 3**，至少存在 $f+1$ 个诚实副本持有与之匹配的 $\text{prepareQC}^*$（或视图更高的 `prepareQC`），并在切入视图 $v$ 时通过 `NEW-VIEW` 消息发送给新 Leader。
3. 新 Leader 只需等待**最先到达的 $(n-f) = 2f+1$ 条** `NEW-VIEW` 消息。由法定人数交集，这 $2f+1$ 条消息中必至少包含上述 $f+1$ 个诚实副本之一，因此新 Leader 选出的 `highQC` 必满足 $\text{highQC.viewNumber} \ge \text{precommitQC}^*.\text{viewNumber}$。
4. 新 Leader 携带该 `highQC` 广播 `PREPARE` 消息：
   - 对持有陈旧锁的诚实副本，满足 `safeNode` 的活性规则（Line 27：`highQC.viewNumber > lockedQC.viewNumber`），覆盖旧锁并投票；
   - 对恰好持有最高锁 $\text{precommitQC}^*$ 的诚实副本，由于同一视图的 `prepareQC` 唯一（Lemma 1），`highQC` 要么与最高锁匹配（提案扩展自 `lockedQC.node`，满足 Line 26 安全性规则），要么视图更高（满足 Line 27 活性规则），同样投票。
5. 所有诚实副本在 `PREPARE` 阶段全部投票后，后续 `PRE-COMMIT`、`COMMIT`、`DECIDE` 阶段均无障碍完成，在 GST 后仅需有界时间 $T_f$ 即可达成新决策。
6. **乐观响应性**：整个过程没有任何“显式等待 $\Delta$”的步骤，推进完全由收集到最先到达的 $n-f$ 条消息驱动。$\square$

### `leader` 与 `nextView` 的基础构造
- `leader(v)`：采用确定性映射（如按视图号轮询所有副本），保证总能轮到诚实 Leader；
- `nextView(v)`：采用**指数退避（Exponential Back-off）**超时机制——每次未达成决策而超时，就将本地超时时间翻倍并递增视图。在 GST 之后，各诚实副本的等待区间最终必然在某个诚实 Leader 的视图内产生长度至少为 $T_f$ 的公共重叠窗口，从而保证系统持续推进。

---

## 3. 为什么两阶段 HotStuff 会失去活性？（反例剖析）

如果为了减少一轮延迟而去掉 `PRE-COMMIT` 阶段（即副本收到 `prepareQC` 时直接上锁 `lockedQC ← prepareQC`），在没有同步等待 $\Delta$ 的前提下，敌手可以构造**无限无法达成决策的活锁场景（Livelessness）**：

1. **初始诱因（视图 $v$）**：Leader 提议节点 $b$ 并凑齐 `prepareQC`（记作 $qc$）。异步网络调度使**仅有 1 个诚实副本 $r_v$** 收到了 $qc$ 并上锁，其余所有副本均未收到 $qc$ 就超时进入视图 $v+1$。
2. **无限循环的单视图剧本（视图 $v+1$）**：
   - 视图 $v+1$ 开始时，全网只有 $r_v$ 持有最高 `prepareQC`（即视图 $v$ 的 $qc$）。
   - 新 Leader $l$ 收集了**不含 $r_v$ 的** $2f+1$ 条 `NEW-VIEW` 消息，从中选出的最高 QC 为视图 $v-1$ 的 $qc'$（对应节点 $b'$ 与 $b$ 冲突）。
   - $l$ 提议扩展 $b'$ 的新节点 $b''$。$2f$ 个诚实副本投了票，但 $r_v$ 拒绝投票（因 $r_v$ 锁在视图 $v$ 的 $b$ 上，$b''$ 与 $b$ 冲突且 $qc'$ 视图低于 $qc$）。
   - 迟迟凑不齐 $2f+1$ 票，这 $2f$ 个诚实副本最终超时并切入视图 $v+2$。
   - **就在此时**，1 个拜占庭副本向 $l$ 补交第 $2f+1$ 票！$l$ 立即拼出 `prepareQC(v+1, b'')`，并只发给 1 个诚实副本 $r_{v+1}$ 使其上锁。
   - 于是视图 $v+2$ 开始时，局面完全复现（只有 $r_{v+1}$ 持有最高锁），如此循环往复至无穷，系统永远无法达成共识！

> [!note] 深刻启示
> - **两阶段 + 线性通信**（Tendermint/Casper）：由于不知道是否只有单个诚实节点上了锁，新 Leader 在收齐 $2f+1$ 个消息后必须**显式等待 $\Delta$**，以确信所有诚实节点的最高锁信息都已送达——从而丧失乐观响应性；
> - **两阶段 + 乐观响应性**（PBFT/SBFT）：必须在 View-Change 中携带 $2f+1$ 份证明来说服被锁节点，导致 $O(n^2) \sim O(n^3)$ 复杂度；
> - **三阶段 HotStuff**：通过 `PRE-COMMIT` 阶段把“让多数诚实节点记住 `prepareQC`”与“让节点上锁 `lockedQC`”彻底剥离，用 **Lemma 3** 根除了上述反例，首次兼得**线性复杂度**与**乐观响应性**！

## 4. 复杂度分析
在 Basic HotStuff 的每一个阶段中：
- Leader 向 $n$ 个副本广播消息，每条消息仅携带 **1 个**门限聚合签名（QC），共产生 $O(n)$ 个认证器；
- 每个副本向 Leader 回复 **1 条**携带 **1 个**部分签名的投票，共产生 $O(n)$ 个认证器。

由于每个视图仅含常数个阶段（4 个阶段 + 1 次 `NEW-VIEW`），因此**每个视图（无论是否换主）的总认证器复杂度均为 $O(n)$**。在最坏情况下连续经历 $f$ 个故障 Leader 后进入诚实 Leader 视图，达成一次共识的总复杂度为 $O(fn) = O(n^2)$。

---

# 五、Chained HotStuff：流水线化设计

Basic HotStuff 中，`PREPARE`、`PRE-COMMIT`、`COMMIT` 三个阶段做的事情高度雷同（广播带 QC 的消息 $\to$ 收集 $n-f$ 个投票 $\to$ 合成新 QC），且三轮投票才产出一个命令决策。**Chained HotStuff**（论文 Section 5, Algorithm 3）的核心思想是：**在每一个 `PREPARE` 阶段都切换一次视图**，让后续视图的提案阶段自动兼任前面视图的投票确认阶段，实现高度简洁的流水线（Pipelining）。

## 1. 阶段合并与消息精简

- **消息类型缩减为 2 种**：`NEW-VIEW` 与通用阶段消息 `GENERIC`。
- **QC 类型统一为 1 种**：`genericQC` 在逻辑上同时扮演不同历史提案的 `prepareQC`、`precommitQC` 和 `commitQC`：
  - 视图 $v_1$ 提议 $cmd_1$，其收集的投票合成 $QC_{v_1}$ 并交给 $v_2$ 的 Leader；
  - 视图 $v_2$ 携带 $QC_{v_1}$ 提议 $cmd_2$：**同时作为 $cmd_2$ 的 `PREPARE` 与 $cmd_1$ 的 `PRE-COMMIT`**；
  - 视图 $v_3$ 携带 $QC_{v_2}$ 提议 $cmd_3$：**同时作为 $cmd_3$ 的 `PREPARE`、$cmd_2$ 的 `PRE-COMMIT` 与 $cmd_1$ 的 `COMMIT`**；
  - 视图 $v_4$ 携带 $QC_{v_3}$ 提议 $cmd_4$：收到该节点即意味着 $cmd_1$ 完成 `COMMIT`，进入 **`DECIDE`** 并提交执行！

| 逻辑视图 | 节点携带的 QC | $cmd_1$ 所处阶段 | $cmd_2$ 所处阶段 | $cmd_3$ 所处阶段 | $cmd_4$ 所处阶段 |
| :---: | :---: | :---: | :---: | :---: | :---: |
| $v_1$ | $QC$ | **PREPARE** | — | — | — |
| $v_2$ | $QC_{v_1}$ | **PRE-COMMIT** | **PREPARE** | — | — |
| $v_3$ | $QC_{v_2}$ | **COMMIT** | **PRE-COMMIT** | **PREPARE** | — |
| $v_4$ | $QC_{v_3}$ | **DECIDE（提交）** | **COMMIT** | **PRE-COMMIT** | **PREPARE** |
| $v_5$ | $QC_{v_4}$ | 已提交 | **DECIDE（提交）** | **COMMIT** | **PRE-COMMIT** |

## 2. 哑节点（Dummy Nodes）与一/二/三链规则

- **哑节点填充**：若前序某个视图的 Leader 宕机或产生分叉未能凑出 QC，新 Leader 选用的 `genericQC.node` 可能并非来自紧邻的 `curView - 1`。为了使**视图号与树节点高度（height）保持一一对应**，`createLeaf` 会在 `genericQC.node` 与当前视图高度之间填充空白的**哑节点（blank/dummy nodes）**。此时可能出现 `b.justify.node ≠ b.parent`（祖先链存在视图间隙）。
- **One-Chain、Two-Chain 与 Three-Chain 判定规则**（Algorithm 3）：
  记新收到节点为 $b^*$，沿 QC 指针回溯三级：
  $$b'' \leftarrow b^*.\text{justify.node}, \quad b' \leftarrow b''.\text{justify.node}, \quad b \leftarrow b'.\text{justify.node}$$
  副本验证 `safeNode(b*, b*.justify)` 通过并投出 `GENERIC` 票后，按链的连续性推进各阶段状态：
  1. **One-Chain**（$b^*.\text{parent} = b''$）：说明 $b''$ 的 `PREPARE` 已完成 $\implies$ 更新 **`genericQC ← b*.justify`**；
  2. **Two-Chain**（$(b^*.\text{parent} = b'') \land (b''.\text{parent} = b')$）：说明 $b'$ 的 `PRE-COMMIT` 已完成 $\implies$ 更新锁 **`lockedQC ← b''.justify`**；
  3. **Three-Chain**（$(b^*.\text{parent} = b'') \land (b''.\text{parent} = b') \land (b'.\text{parent} = b)$）：说明 $b$ 的 `COMMIT` 已完成 $\implies$ **提交并执行 $b$ 及其所有未执行的祖先命令**。

```text
   b (v3)  <===QC===  b' (v4)  <===QC===  b'' (v5)  <===QC===  b* (v6)   <--- [dummy v7] <--- (v8, 含 QC_v6)
   └─ parent ─────────┘└─ parent ─────────┘└─ parent ─────────┘
   |<================ 形成合法的 Three-Chain（提交 b）================>|   |<-- v8 在 Alg 3 中非 One-Chain，
                                                                               但在 Alg 4 放宽规则下仍更新 qc_high -->|
```

> [!info] 链式规则的进一步放宽
> 论文指出，更新 `genericQC`（One-Chain）与更新 `lockedQC`（Two-Chain）其实**不必强制要求直接父子相连**，只要新 QC 指向更高视图/高度，更新它们绝不会破坏安全性。这一放宽直接落地在工程实现（Section 6）中。

---

# 六、工程架构：事件驱动 HotStuff 与 Pacemaker 解耦

为了直接转化为实际可用的工程原型，论文第 6 节将 Chained HotStuff 重构为**事件驱动（Event-driven）架构**，并实现**安全性核心与活性机制的彻底解耦**：

## 1. 安全核心：Event-driven HotStuff（Algorithm 4）

每个副本维护以下状态变量（均从全网共享的创世节点 $b_0$ 及其硬编码 QC 初始化）：
- `V[·]`：节点到已收集投票集合的映射；
- `vheight`：上次投票节点的高度（**保证单调投票，杜绝同高度双签**）；
- `b_lock`：当前锁定的节点（等价于 `lockedQC`）；
- `b_exec`：最后已执行的节点；
- `qc_high` / `b_leaf`：Pacemaker 维护的已知最高 QC 与最新叶子节点。

核心事件处理流程：
1. **`onReceiveProposal(Msg(GENERIC, b_new, ⊥))`**：
   - 检验单调性与安全/活性谓词：
     $$b_{\text{new}}.\text{height} > \text{vheight} \;\land\; \Big( (b_{\text{new}} \text{ extends } b_{\text{lock}}) \;\lor\; (b_{\text{new}}.\text{justify.node.height} > b_{\text{lock}}.\text{height}) \Big)$$
   - 通过则更新 `vheight ← b_new.height`，向 `getLeader()` 发送 `GENERIC` 投票，并调用 `update(b_new)`。
2. **`update(b*)`（放宽后的提交逻辑）**：
   令 $b'' \leftarrow b^*.\text{justify.node}$，$b' \leftarrow b''.\text{justify.node}$，$b \leftarrow b'.\text{justify.node}$：
   - **PRE-COMMIT on $b''$**：直接调用 `updateQCHigh(b*.justify)`（不再要求 $b^*.\text{parent} = b''$）；
   - **COMMIT on $b'$**：若 $b'.\text{height} > b_{\text{lock}}.\text{height}$，直接更新锁 $b_{\text{lock}} \leftarrow b'$（不再要求直接父子关系）；
   - **DECIDE on $b$**：若满足 **$(b''.\text{parent} = b') \land (b'.\text{parent} = b)$**（$b''$ 已由 $b^*.\text{justify}$ 证明拥有 QC，因此不再要求 $b^*.\text{parent} = b''$），则递归调用 `onCommit(b)` 执行从 `b_exec` 到 $b$ 的所有未执行节点，并更新 `b_exec ← b`。
3. **`onReceiveVote`**：收集同一节点的非重复投票，达到 $n-f$ 个后合成 `qc` 并调用 `updateQCHigh(qc)`。

> [!important] 绝对的安全解耦
> 即使外部的 Pacemaker 模块完全恶作剧——任意调用 `onPropose`、随意挑选父节点或 QC、甚至配合任意网络调度延迟——**Algorithm 4 自身仍能 100% 保证共识安全性（Safety）不被破坏**。

## 2. 活性封装：Pacemaker（Algorithm 5）

Pacemaker 独立负责在 GST 之后保证系统活性，包含两大组件：
1. **同步与选主（Synchronization & Leader Election）**：
   - 将所有诚实副本与唯一 Leader 同步到同一高度足够长时间（例如通过逐步增加在更高高度停留的 $\Delta$ 倍数）；
   - 通过 `getLeader()` 实现确定性轮换选主（预定义 Leader 调度表，故障降级后轮换至下一位）。
2. **提案驱动（Proposal Generation）**：
   - **换主场景**：副本通过 `onNextSyncView()` 向新 Leader 发送携带 `qc_high` 的 `NEW-VIEW` 消息，新 Leader 在 `onReceiveNewView()` 中调用 `updateQCHigh` 汇总最高 QC，从而满足 `onReceiveProposal` 中的活性条件；
   - **稳态同视图场景**：现任 Leader 无需等待 `NEW-VIEW`，可直接由启发式策略触发 `onBeat(cmd)`，顺着自己维护的 `b_leaf` 连续流水线出块（`onPropose(b_leaf, cmd, qc_high)`）。

## 3. 框架灵活性：两阶段 HotStuff 变体（Algorithm 6）

在 Event-driven HotStuff 框架下，**仅需替换 5 行 `update(b*)` 代码**，即可瞬间切换为两阶段 HotStuff（类 Tendermint / Casper）：
- **One-Chain 上锁**：$b' \leftarrow b^*.\text{justify.node}$，若 $b'.\text{height} > b_{\text{lock}}.\text{height}$ 则 $b_{\text{lock}} \leftarrow b'$；
- **Two-Chain 提交**：$b \leftarrow b'.\text{justify.node}$，若 $b'.\text{parent} = b$ 则提交执行 $b$。
- **权衡**：减少了一个共识阶段，但失去乐观响应性，必须在 Pacemaker 中引入基于最大网络延迟 $\Delta$ 的显式等待来保障活性。

---

# 七、核心要点速览（Summary）

| 维度 | HotStuff 设计要点 |
| :--- | :--- |
| **容错与网络假设** | $n = 3f + 1$，部分同步模型（存在已知上界 $\Delta$ 与未知 GST）；依赖 $(2f+1, n)$ 门限签名与抗碰撞哈希 |
| **通信模式** | 星型拓扑（Leader 广播 + 副本单播投票），每阶段认证器复杂度均为 $O(n)$ |
| **三阶段核心作用** | `PREPARE`（提案与验签）$\to$ `PRE-COMMIT`（全网固化 `prepareQC`）$\to$ `COMMIT`（固化 `lockedQC` 锁）$\to$ `DECIDE`（执行） |
| **安全性核心** | `Lemma 1`（同视图唯一性）+ `Theorem 2`（最小冲突切换点 $qc_s$ 反证法 + `safeNode` 双规则 + `lockedQC` 锁） |
| **活性与响应性核心** | `Lemma 3`（任一诚实节点上锁 $\implies$ 至少 $f+1$ 个诚实节点持有匹配 `prepareQC`）+ `Theorem 4`（任意 $2f+1$ 个 `NEW-VIEW` 必获最高 `prepareQC`，配合 `safeNode` 活性规则覆盖陈旧锁，无需等待 $\Delta$） |
| **工程优化** | **Chained HotStuff**（Three-Chain 流水线化，仅 2 种消息类型）+ **Pacemaker**（安全性与活性完全解耦，支持稳定 Leader 连续出块与高频换主） |
