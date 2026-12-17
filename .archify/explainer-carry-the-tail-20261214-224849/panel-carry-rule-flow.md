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
