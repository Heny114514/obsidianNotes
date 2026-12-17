# Carry-the-Tail 协议构造与安全性保证 {#carry-the-tail}

`Carry-the-Tail` 将轻量插件 `Carry` 嵌入 `HotStuff-2`，在稳态线性通信 `O(ρN)` 下同时保证**提交安全**与 **`ρ`-尾分叉弹性**。[](source:disc25)

- 副本在 `NEW-VIEW` 中附带过去 `ρ` 个视图的投票或空票 `⊥`，封堵恶意首领静默跳过前块的漏洞。[](source:disc25)
- 首领跳过失败尾部须出示 `2F+1` 空票聚合的 `EC`，否则必须完整复活（`reinstate`）该未认证尾部。[](source:disc25)
- 协议保留 `HotStuff-2` 的锁定与两轮连续 `QC` 提交规则，且 `QC` 与 `EC` 依靠仲裁交集天然互斥。[](source:disc25)
- 在 `N = 3F+1` 部分同步模型下，非 `ρ`-孤立诚实提案在 GST 后必被提交，最坏通信保持最优 `O(N^2)`。[](source:disc25)

@answer scope="DISC 2025 · HotStuff-2 + Carry · N = 3F+1"
@meta locale=zh-CN
@source disc25 title="Brief Announcement: Carry the Tail in Consensus Protocols (DISC 2025, LIPIcs 59:1–59:7)" url=https://doi.org/10.4230/LIPIcs.DISC.2025.59
@source disc25-full title="Carry the Tail in Consensus Protocols (Full Version, arXiv:2508.12173)" url=https://arxiv.org/abs/2508.12173

## 协议如何在单视图内完成交接与提案？ {#protocol-handover}

`Carry-the-Tail` 沿用流水线视图结构，每个视图仅执行一次首领与副本间的仲裁交互。[](source:disc25)

@sequence id=handover-seq title="Carry-the-Tail 视图 v 交接、提案与提交时序"
| role frontend | 副本群体 |
| role cloud | 视图同步器 |
| role backend | 轮换首领 |
| actor replicas | 诚实副本群体 | frontend | source:disc25 |
| actor pacemaker | 线性 Pacemaker | cloud | source:disc25 |
| actor leader_v | 视图 v 首领 Lv | backend | source:disc25 |
| actor leader_next | 下任首领 Lv+1 | backend | source:disc25 |
| phase | 阶段 1：视图交接（NEW-VIEW 携带 ρ 视图历史） |
| replicas | leader_v | NEW-VIEW(v, lock, 过去 ρ 视图投票或 ⊥) | emphasis |
| pacemaker | leader_v | 超时信号（未收到 QC(v-1) 时） | dashed |
| phase | 阶段 2：按 Carry Rule 构造并广播提案 |
| leader_v | replicas | 提案 Bv(qc, reinstated?, EC[]) | emphasis |
| phase | 阶段 3：按 Voting Rule 验签、锁定并推向下一视图 |
| replicas | leader_next | NEW-VIEW(v+1, 新 lock, vote(Bv) 或 ⊥) | return |
| leader_next | replicas | 聚合 QC(v) 并广播 Bv+1（提交 Bv-1） | emphasis |

@steps id=handover-steps
| step-nv | 诚实副本群体 | 视图结束时发送 `NEW-VIEW`，附带下一视图号 `v`、本地最高 `lock` 与过去 `ρ` 个视图的投票或空票 `⊥`。 | handover-seq | replicas |
| step-pm | 线性 Pacemaker | 缺失 `QC(v-1)` 时触发超时，保证所有诚实副本已进入视图 `v` 且其 `NEW-VIEW` 已送达 `Lv`。 | handover-seq | pacemaker |
| step-propose | 视图 v 首领 Lv | 收到 `QC(v-1)` 或超时后，按 `Carry Rule` 填入最高 `qc`、必要时的 `reinstated` 与空证书 `EC`。 | handover-seq | leader_v |
| step-next | 下任首领 Lv+1 | 收集 `2F+1` 票聚合 `QC(v)`；当 `Bv.qc` 恰为 `QC(v-1)` 时，任何观测者即确认 `Bv-1` 已提交。 | handover-seq | leader_next |

## 首领如何按 Carry Rule 处理失败或未认证尾部？ {#carry-rule-flow}

`Carry Rule` 迫使首领对最近 `ρ` 个视图内每个未扩展的尾部给出证明，彻底消除无代价的静默跳过。[](source:disc25)

@callout level=note title="什么是 EC（空证书，Empty Certificate）？"
| `EC`（空证书）由 `2F+1` 份空票 `⊥` 聚合而成，是证明某视图失败的门限签名。副本未收到合法提案或超时时，在 `NEW-VIEW` 中改投 `⊥` 代替区块投票。[](source:disc25) |
| `EC` 与 `QC` 同样只有常量大小，广播开销为线性 `O(N)`，首领凭它合法跳过失败视图。若有至少 `F+1` 个诚实副本投过实票，空票总数至多 `2F`，恶意首领无法伪造 `EC`。[](source:disc25) |

@workflow id=carry-workflow title="Carry Rule 三分支提案构造与副本验票流程"
| role frontend | 交接输入 |
| role backend | 提案构造 |
| role security | 安全与合规校验 |
| role database | 状态锁定 |
| nv_in | 收集 NEW-VIEW | frontend | source:disc25 |
| tail_check | 尾部票数状态? | security | source:disc25 |
| branch_qc | 扩展新 QC(v-1) | backend | source:disc25 |
| branch_ec | 附带 EC 跳过 | backend | source:disc25 |
| branch_re | 完整复活尾部 T | backend | source:disc25 |
| vote_gate | 符合锁与 Carry? | security | source:disc25 |
| lock_vote | 更新 lock 并投票 | database | source:disc25 |
| reject_blk | 拒绝提案投 ⊥ | security | source:disc25 |
| nv_in > tail_check | 聚合投票 |
| tail_check > branch_qc | 2F+1 实票 | emphasis |
| tail_check > branch_ec | 2F+1 空票 | dashed |
| tail_check > branch_re | 无证且在 ρ 内 | security |
| branch_qc > vote_gate | 广播 Bv | emphasis |
| branch_ec > vote_gate | 附 EC 列表 |
| branch_re > vote_gate | 附 T 与递归 EC | security |
| vote_gate > lock_vote | 是 | emphasis |
| vote_gate > reject_blk | 否 | dashed |

@steps id=carry-steps
| step-collect | 收集 NEW-VIEW | 首领汇总所有 `NEW-VIEW` 中的历史票据，找出最高已认证 `QC(x)` 与其后未认证尾部。 | carry-workflow | nv_in |
| step-qc | 扩展新 QC(v-1) | 正常路径下收齐 `2F+1` 实票形成 `QC(v-1)`，直接将其写入 `Bv.qc` 并推进共识。 | carry-workflow | branch_qc |
| step-ec | 附带 EC 跳过 | 前序视图失败且凑齐 `2F+1` 空票 `⊥` 时，聚合空证书 `EC` 证明此次跳过合法。 | carry-workflow | branch_ec |
| step-re | 完整复活尾部 T | 既无 `QC` 也无 `EC` 且 `v - x <= ρ` 时，将最高投票尾部 `T` 完整写入 `Bv.reinstated`，并递归补齐前序 `EC`。 | carry-workflow | branch_re |
| step-gate | 符合锁与 Carry? | 副本验证 `Bv.qc` 视图不低于本地 `lock`，同时逐项核验 `Highest QC`、`Reinstate` 与 `EC` 合法性。 | carry-workflow | vote_gate |
| step-lock | 更新 lock 并投票 | 校验通过后，副本锁定 `Bv.qc`，在下一视图的 `NEW-VIEW` 中为 `Bv` 投出签名份额。 | carry-workflow | lock_vote |

## 安全性与抗尾分叉机制如何相互咬合？ {#safety-architecture}

`Carry` 将尾部保护解耦为可验证的提案格式约束，不改动 `HotStuff-2` 原有的锁定与提交安全根基。[](source:disc25)

@architecture id=safety-map title="Carry-the-Tail 安全性与 ρ-尾分叉弹性保证机制"
| role database | 仲裁基础 |
| role security | 安全规则 |
| role backend | 尾部保护 |
| role frontend | 最终保证 |
| quorum | N=3F+1 仲裁交集 | database | source:disc25 |
| lock_rule | 副本锁定规则 | security | source:disc25 |
| commit_rule | 两轮连续 QC 提交 | security | source:disc25 |
| ec_mutex | QC 与 EC 互斥 | backend | source:disc25 |
| rho_window | ρ 视图投票与复活 | backend | source:disc25 |
| commit_safety | 提交安全性 | frontend | source:disc25 |
| tail_resilience | ρ-尾分叉弹性 | frontend | source:disc25 |
| quorum > lock_rule | 至少 1 诚实重叠 | security |
| quorum > ec_mutex | 票数上限互斥 | security |
| lock_rule > commit_rule | 锁于 Bv.qc | emphasis |
| commit_rule > commit_safety | 阻断冲突分叉 | emphasis |
| ec_mutex > rho_window | 禁止伪造 EC | emphasis |
| rho_window > tail_resilience | 强制携带尾部 | emphasis |
| lock_rule > tail_resilience | 复活须扩展最高 QC | dashed |

@steps id=safety-steps
| step-quorum | N=3F+1 仲裁交集 | 任意两个 `2F+1` 仲裁集至少重叠 `F+1` 个副本，其中至少包含 `1` 个诚实副本。 | safety-map | quorum |
| step-commit | 提交安全性 | 提交 `Bv-1` 需连续形成 `QC(v-1)` 与 `QC(v)`，此时至少 `F+1` 个诚实副本已锁定 `QC(v-1)`，未来任何分支都无法绕开。 | safety-map | commit_safety |
| step-mutex | QC 与 EC 互斥 | 诚实副本单视图仅投实票或空票之一；至少 `F+1` 诚实实票会彻底阻断 `EC`，避免恶意首领伪造跳过证明。 | safety-map | ec_mutex |
| step-rho | ρ-尾分叉弹性 | 结合 `ρ` 视图投票历史与强制 `reinstate`，只要提案不落入连续 `ρ` 个坏首领区间，GST 后必然纳入全局序列。 | safety-map | tail_resilience |

## 为什么 EC 与 QC 绝不同时成立？ {#quorum-exclusion}

在 `N = 3F+1` 网络中，单个诚实副本对同一视图只签实票或空票 `⊥`。下表列出全部三种票数分布下的安全边界。[](source:disc25)

| 诚实副本对 `Bv` 投票数 | `QC(v)` 与 `EC(v)` 可行性 | 协议行为与安全结论 |
| --- | --- | --- |
| 至少 `2F+1` 票 | 可成 `QC(v)`，必无 `EC(v)` {good:正常推进} | 首领聚合 `QC(v)` 直接扩展，链条不发生跳过 |
| `F+1` 至 `2F` 票 | 必无 `EC(v)`，可能无 `QC(v)` {caution:强制复活} | 空票总数至多 `2F` 无法成 `EC(v)`；首领必须 `reinstate` `Bv` |
| 不超过 `F` 票 | 必无 `QC(v)`，可成 `EC(v)` {good:互斥安全} | 实票总数至多 `2F` 无法成 `QC(v)`；形成 `EC(v)` 不损安全与活性 |

算术验证：若至少 `F+1` 个诚实副本投给 `Bv`，剩余诚实副本至多 `F` 个。即便叠加全部 `F` 个拜占庭副本，空票上限仍为 `2F`，严格小于 `2F+1`，故 `EC(v)` 不可形成。反之若诚实实票不超过 `F` 个，实票上限同为 `2F`，`QC(v)` 不可形成，两者绝不同时成立。[](source:disc25)

## 边界条件：为什么需要 ρ 视图窗口？ {#rho-boundary}

@callout level=warning title="单视图保护（ρ = 1）会被连续两个坏首领击穿"
当仅保护最近 `1` 个视图时，坏首领 `Lv+1` 可故意沉默导致视图 `v+1` 失败，紧随其后的坏首领 `Lv+2` 再聚合 `EC(v+1)` 合法跳过 `Bv+1`。由于 `Bv` 已超出 `1` 视图窗口且无人锁定，坏首领即可直接丢弃 `Bv`。将 `NEW-VIEW` 历史与 `Carry Rule` 扩展到过去 `ρ` 个视图后，攻击者必须连续占据 `ρ` 个视图才能跳过诚实提案。[](source:disc25)

@facts
| 系统规模与容错 | `N = 3F+1`，单次执行实际故障数 `F_actual <= F` |
| 稳态通信复杂度 | 每视图 `O(ρN)` 字；取常数 `ρ`（如 `ρ = 6`）时保持线性 `O(N)` |
| 最坏通信复杂度 | 连续坏首领级联下仍保持最优二次复杂度 `O(N^2)` |
| 尾分叉保护比例 | 每轮视图轮换中，除至多 `F_actual / ρ` 个提案外全部受保护 |
| 参数退化关系 | 设置 `ρ = F` 时等价于 `BeeGees` 的 `AHL` 性质，且逻辑更简洁 |

完整伪代码与形式化正确性证明收录于论文完整版。[](source:disc25-full)

## Carry-the-Tail 与现有方案对比 {#comparison}

相比无保护的流水线协议，`Carry-the-Tail` 在不牺牲稳态线性通信的前提下消除交错坏首领造成的 `O(N)` 吞吐量衰减。[](source:disc25)

| 对比维度 | HotStuff-2（无尾部保护） | Carry-the-Tail |
| --- | --- | --- |
| 抗尾分叉能力 | 单坏首领可静默跳过前块 {bad:易受攻击} | 满足 `ρ`-尾分叉弹性 {good:常数比例提交} |
| 交错坏首领影响 | 吞吐降 `O(N)`，延迟增 `O(N)` {bad:线性退化} | 仅连续 `ρ` 个坏首领区间受影响 {good:稳健} |
| 稳态每视图通信 | 线性 `O(N)` {good:线性} | `O(ρN)`，常数 `ρ` 时线性 {good:线性} |
| 迟缓首领表现 | 票数不足即触发停滞 | `reinstate` 挽救未认证尾部 {good:积极响应} |

相比既有抗尾分叉方案，`Carry-the-Tail` 避免每视图二次通信与重型零知识证明，并提供生产环境可调参数 `ρ`。[](source:disc25)

| 对比维度 | BeeGees / SNARK 方案 | Carry-the-Tail |
| --- | --- | --- |
| 抗尾分叉属性 | 满足 `AHL` | `ρ`-尾分叉弹性（`ρ = F` 时等价 `AHL`） {good:可调权衡} |
| 通信与计算开销 | 每视图 `O(N^2)` 或高开销 `SNARK` {bad:代价高} | 稳态 `O(ρN)`，无须 `SNARK` {good:轻量实用} |
| 协议实现复杂度 | 首领交接复杂或依赖证明系统 | 作为即插插件保留 `HotStuff-2` 核心规则 {good:简洁} |
