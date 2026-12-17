---
title: Algorithm Design（算法设计）
aliases:
  - 算法设计
  - Lecture 5 Algorithm Design
course: 并行数据结构与算法
source: "[[并行数据结构与算法/课件/5 - Algorithm design.pdf|5 - Algorithm design.pdf]]"
tags:
  - 并行算法
  - 算法设计
  - 分治
  - 收缩
  - MCSS
created: 2026-11-10
---

# Algorithm Design：从归约、分治到收缩

> [!abstract] 本讲主线
> 本讲讨论并行算法设计的几个基本套路，并用 **最大连续子序列和（MCSS）** 作为贯穿案例：
>
> 1. **基本技术**：Reduction（归约）与 Brute Force（蛮力）；
> 2. **分治（Divide and Conquer）**：把问题拆成独立子问题，递归求解后合并；
> 3. **收缩（Contraction）**：把原问题映射成规模更小的同一问题，递归求解后展开；
> 4. **MCSS**：从 $O(n^3)$ 蛮力，到 $O(n^2)$ 归约，再到 $O(n)$ 工作量的并行算法。
>
> 分析始终围绕两个量：**work（总工作量）** 与 **span（关键路径长度）**。

> [!note] 排版说明
> 文中的 SPARC 伪代码统一用 LaTeX/MathJax 的 `array` 环境排版，便于在 Obsidian 阅读视图中直接渲染。

---

## 0. 先建立坐标系：Work 与 Span

- **Work $W(n)$**：算法执行的全部操作数，相当于单处理器上的总运行时间。
- **Span $S(n)$**：最长依赖链的长度，相当于无限多处理器时的运行时间。
- **并行度**：$\dfrac{W(n)}{S(n)}$，表示平均可同时执行的操作数。

设计并行算法时，不能只看 work：一个 work 很小但 span 很长的算法，实际加速有限；反过来，span 很短但 work 爆炸的算法也不划算。本讲反复比较不同方案的这对指标。

---

## 1. 基本技术

### 1.1 Reduction（归约）

**思想**：把问题 $A$ 的实例变换成问题 $B$ 的实例，调用 $B$ 的算法，再把结果变换回 $A$ 的答案。

```text
A 的实例 ──变换──▶ B 的实例 ──计算──▶ B 的结果 ──变换回来──▶ A 的答案
```

> [!example] 用最大值求最小值
> 若已有 `maxVal`，可以用
> $$
> \min(S)=-\max\{-x:x\in S\}.
> $$
> 也可以先把集合排序，最小元素就是排序结果的首元素。
>
> 这两个例子都说明：归约本身不是“从零解决”，而是**复用已有问题的算法**。

**归约的效率**：

- 如果输入变换和输出变换的总代价，与被归约到的问题本身的代价同阶，则称这个归约是**高效**的。
- 如果已知问题 $A$ 很难（例如需要指数级工作量），并且能把 $A$ 高效地归约到 $B$，那么 $B$ 也一定很难。

> [!warning] 方向不要记反
> 归约 $A\to B$ 表示“**用 $B$ 解决 $A$**”。因此：
> - $B$ 有高效算法 $\Rightarrow$ $A$ 有高效算法；
> - $A$ 很难 $\Rightarrow$ $B$ 也很难。
>
> 不是“$A$ 难，所以 $B$ 容易”。

### 1.2 Brute Force（蛮力）

**思想**：枚举所有候选解，逐一检查是否合法，并保留最好的一个。

蛮力算法通常效率不高，但仍然重要：

1. **容易设计**：直接对应问题定义，适合作为第一版算法；
2. **帮助理解结构**：通过枚举可以看出哪些计算重复，从而导向更高效的算法；
3. **可作为正确性测试的对照**：实现简单、容易保证正确，用来检验复杂算法；
4. **是优化的起点**：很多高效算法都是“消除蛮力中的冗余”得到的。

### 1.3 归纳式算法设计技术

课件把以下方法归入“归纳式”技术：

- 分治（Divide and Conquer）
- 收缩（Contraction）
- 动态规划（Dynamic Programming）
- 贪心（Greedy）
- 随机化（Randomization）

本讲重点展开前两个：**分治**和**收缩**。

---

## 2. 分治（Divide and Conquer）

### 2.1 分治模板

一个分治算法由两部分组成：

1. **Base case（基本情况）**
   - 当实例 $I$ 足够小时，直接返回答案；
   - 或者调用另一个更适合小规模实例的简单算法。

2. **Inductive step（归纳步）**
   1. **Divide**：把 $I$ 划分成若干个规模更小的、同一问题 $P$ 的子实例；
   2. **Recurse**：递归求解每个子实例；
   3. **Combine**：把子实例的答案组合成原实例的答案。

对规模 $n$、划分成 $k>1$ 个子实例 $n_1,\dots,n_k$ 的分治算法：

$$
W(n)=W_{\text{divide}}(n)+\sum_{i=1}^{k}W(n_i)+W_{\text{combine}}(n)+1,
$$

$$
S(n)=S_{\text{divide}}(n)+\max_{i=1}^{k}S(n_i)+S_{\text{combine}}(n)+1.
$$

> [!question] 为什么 work 用求和，span 用 max？
> 子问题是**独立**的：
> - 总工作量要把所有子问题的工作量加起来；
> - 但最长依赖链只需要等待“最慢的那个子问题”，所以取最大值。
>
> 最后的 $+1$ 表示本层的常数级开销。

分治的优点：

- 正确性通常可以用**数学归纳法**直接证明；
- 常常能得到高效的算法；
- work 和 span 可以写成**递推式（recurrence）**；
- 天然适合并行：子问题之间没有依赖。

### 2.2 例子：求最大元素

> **问题**：在序列中找出最大元素。

算法：

1. 如果序列只有一个元素，返回该元素；
2. 否则把序列分成两半，**并行**递归求两半的最大值；
3. 返回两个结果中的较大者。

递推式：

$$
W(n)=
\begin{cases}
\Theta(1), & n\le 1,\\
2W(n/2)+\Theta(1), & n>1,
\end{cases}
\qquad
S(n)=
\begin{cases}
\Theta(1), & n\le 1,\\
S(n/2)+\Theta(1), & n>1.
\end{cases}
$$

解为：

$$
W(n)=\Theta(n), \qquad S(n)=\Theta(\log n).
$$

这就是最典型的“**线性 work、对数 span**”的分治结构。

### 2.3 例子：Sequence Reduce

`reduce` 把序列用一个满足结合律的函数 $f$ 合并成一个值，$id$ 是 $f$ 的单位元。

分治实现：

$$
\begin{array}{l}
\text{\texttt{reduceDC f id a =}}\\
\quad \text{\texttt{if isEmpty a then}}\\
\qquad id\\
\quad \text{\texttt{else if isSingleton a then}}\\
\qquad a[0]\\
\quad \text{\texttt{else}}\\
\qquad \text{\texttt{let}}\\
\qquad\quad (l, r) = \text{\texttt{splitMid }} a\\
\qquad\quad (x, y) = \text{\texttt{reduceDC f id l}}\ \parallel\ \text{\texttt{reduceDC f id r}}\\
\qquad \text{\texttt{in}}\\
\qquad\quad f(x, y)\\
\qquad \text{\texttt{end}}
\end{array}
$$

- **Base case**：空序列返回 $id$；单元素返回该元素。
- **Divide**：`splitMid` 从中间切开。
- **Recurse**：左右两半并行递归。
- **Combine**：用 $f$ 合并两个结果。

递推式（假设 `splitMid` 和 $f$ 都是 $O(1)$）：

$$
W(n)=2W(n/2)+O(1)=\Theta(n),
$$

$$
S(n)=S(n/2)+O(1)=\Theta(\log n).
$$

> [!note] 正确性直觉
> 若 $f$ 满足结合律，则不同的括号化不会改变最终结果：
> $$
> f(f(a_0,a_1),f(a_2,a_3))
> =f(a_0,a_1,a_2,a_3).
> $$
> 分治只是把序列组织成一棵平衡的归约树，因此归纳即可证明结果正确。

### 2.4 例子：Merge Sort（归并排序）

> **排序问题**：给定全序集 $U$ 上的序列 $S$，返回同样元素的一个序列 $R$，使得
> $$
> R_i\le R_{i+1},\qquad 0\le i<|S|-1.
> $$

课件用归并排序和快速排序作对照：

| 算法 | 划分步骤 | 合并步骤 |
|---|---|---|
| 归并排序 | 简单：从中间切开 | 复杂：合并两个有序序列 |
| 快速排序 | 复杂：按 pivot 划分 | 简单：直接拼接 |

课件在此把两者都放在 $\Theta(n\log n)$ work 的层面上比较；快速排序的划分代价取决于 pivot 的选择。

归并排序：

$$
\begin{array}{l}
\text{\texttt{mergeSort a =}}\\
\quad \text{\texttt{if }} |a| \le 1 \text{\texttt{ then}}\\
\qquad a\\
\quad \text{\texttt{else}}\\
\qquad \text{\texttt{let}}\\
\qquad\quad (l, r) = \text{\texttt{splitMid }} a\\
\qquad\quad (l', r') = \text{\texttt{mergeSort }} l\ \parallel\ \text{\texttt{mergeSort }} r\\
\qquad \text{\texttt{in}}\\
\qquad\quad \text{\texttt{merge}}(l', r')\\
\qquad \text{\texttt{end}}
\end{array}
$$

**合并步骤**：同时扫描两个已排序序列，每次取较小的队首元素；一个序列耗尽后，把另一个序列的剩余部分接上。

- 合并的 work：$O(n)$；
- 合并的 span：在并行合并实现下为 $O(\log n)$（课件采用这一假设）。

递推式：

$$
W(n)=2W(n/2)+O(n)=\Theta(n\log n),
$$

$$
S(n)=S(n/2)+O(\log n)=O(\log^2 n).
$$

> [!question] 为什么 span 是 $O(\log^2 n)$，而不是 $O(\log n)$？
> 因为每一层的合并本身需要 $O(\log n)$ 的 span，而递归一共有 $O(\log n)$ 层：
> $$
> \log n+\log n+\cdots+\log n=O(\log^2 n).
> $$
> 如果合并是串行的 $O(n)$ span，那么总 span 会退化到 $O(n)$。

**正确性证明思路**：

1. 归纳假设：递归返回的左右两半都是有序的；
2. `merge` 每次取两个有序序列的最小队首，因此输出有序；
3. `merge` 不丢失、不重复元素，因此输出是原序列的排列；
4. 由归纳法，整个算法正确。

### 2.5 例子：Sequence Scan

`scan` 返回**所有前缀结果**以及整个序列的总结果：

$$
\operatorname{scan}(f,id,\langle a_0,\dots,a_{n-1}\rangle)
=
\left(\left\langle p_0,\dots,p_{n-1}\right\rangle,\ t\right),
$$

其中

$$
p_k=f(\cdots f(f(id,a_0),a_1),\dots,a_{k-1}),\qquad
t=f(\cdots f(f(id,a_0),a_1),\dots,a_{n-1}).
$$

也就是说，$p_k$ 是前 $k$ 个元素的归约值，$t$ 是全部元素的结果。

> [!example] 加法前缀和
> $$
> \operatorname{scan}(+,0,\langle 2,1,3,2,2,5,4,1\rangle)
> =
> (\langle 0,2,3,6,8,10,15,19\rangle,\ 20).
> $$

#### 分治实现

$$
\begin{array}{l}
\text{\texttt{scanDC f id a =}}\\
\quad \text{\texttt{if }} |a| = 0 \text{\texttt{ then}}\\
\qquad (\langle \rangle, id)\\
\quad \text{\texttt{else if }} |a| = 1 \text{\texttt{ then}}\\
\qquad (\langle id \rangle, a[0])\\
\quad \text{\texttt{else}}\\
\qquad \text{\texttt{let}}\\
\qquad\quad (b, c) = \text{\texttt{splitMid }} a\\
\qquad\quad ((l, b'), (r, c')) = \text{\texttt{scanDC f id b}}\ \parallel\ \text{\texttt{scanDC f id c}}\\
\qquad\quad r' = \langle f(b', x) : x \in r \rangle\\
\qquad \text{\texttt{in}}\\
\qquad\quad (\text{\texttt{append}}(l, r'), f(b', c'))\\
\qquad \text{\texttt{end}}
\end{array}
$$

- 左半部分的前缀结果 $l$ 可以直接保留；
- 右半部分的前缀结果 $r$ 需要把左半部分的总结果 $b'$ “加”到每个前缀上，得到 $r'$；
- 总结果是把左右两半的总结果再用 $f$ 合并。

**代价**：

$$
W(n)=2W(n/2)+O(n)=O(n\log n),
$$

$$
S(n)=S(n/2)+O(1)=O(\log n).
$$

> [!warning] 这不是 work-optimal 的 scan
> 每一层都要对右半部分做一次映射，单层代价 $O(n)$，共 $O(\log n)$ 层，所以 work 是 $O(n\log n)$。
>
> 后面用**收缩**可以把 scan 的 work 降到 $O(n)$，同时保持 $O(\log n)$ 的 span。

### 2.6 例子：Euclidean TSP 的分治启发式

#### 问题定义

- **Euclidean space**：带欧氏距离的 $d$ 维空间，点之间的距离为 $\lVert p-q\rVert_2$。
- **Hamiltonian cycle（哈密顿回路）**：经过每个点恰好一次并回到起点的闭合回路。
- **Euclidean TSP**：给定欧氏空间中的点集，求长度最短的哈密顿回路。
- **Planar TSP**：点位于二维平面时的情形。

精确求解 TSP 是 NP-hard 的，因此课件讨论一个**分治启发式/近似算法**：不保证最优，但能在多项式工作量下得到接近最优的回路。

#### 算法

$$
\begin{array}{l}
\text{\texttt{eTSP(P) =}}\\
\quad \text{\texttt{if }} |P| < 2 \text{\texttt{ then}}\\
\qquad \text{\texttt{raise TooSmall}}\\
\quad \text{\texttt{else if }} |P| = 2 \text{\texttt{ then}}\\
\qquad \langle (P[0], P[1]), (P[1], P[0]) \rangle\\
\quad \text{\texttt{else}}\\
\qquad \text{\texttt{let}}\\
\qquad\quad (P_l, P_r) = \text{\texttt{split }} P \text{\texttt{ along the longest dimension}}\\
\qquad\quad (L, R) = \text{\texttt{eTSP }} P_l\ \parallel\ \text{\texttt{eTSP }} P_r\\
\qquad\quad (c, (e, e')) = \text{\texttt{minVal\_first}}\{\\
\qquad\qquad\qquad (\text{\texttt{swapCost}}(e, e'), (e, e')) : e \in L,\ e' \in R\}\\
\qquad \text{\texttt{in}}\\
\qquad\quad \text{\texttt{swapEdges}}(\text{\texttt{append}}(L, R), e, e')\\
\qquad \text{\texttt{end}}
\end{array}
$$

关键步骤：

1. **划分点集**：沿“较长延展方向”（$x$ 方向或 $y$ 方向中跨度更大的那个）在中位数处切开，使左右规模尽量平衡；
2. **递归求子回路**：得到左、右两个点集上的近似巡回 $L$、$R$；
3. **选择要交换的边**：枚举 $L$ 中的边 $e_l=(u_l,v_l)$ 与 $R$ 中的边 $e_r=(u_r,v_r)$；
4. **合并两个回路**：删掉这两条边，用两条跨边把两个回路接成一个回路。

#### Swap Cost

对边 $e_l=(u_l,v_l)$ 和 $e_r=(u_r,v_r)$：

$$
\Delta(e_l,e_r)
=
\text{Cost Added}-\text{Cost Removed},
$$

其中

$$
\text{Cost Added}
=
\min\bigl(
\lVert u_l-u_r\rVert+\lVert v_l-v_r\rVert,\;
\lVert u_l-v_r\rVert+\lVert v_l-u_r\rVert
\bigr),
$$

$$
\text{Cost Removed}
=
\lVert u_l-v_l\rVert+\lVert u_r-v_r\rVert.
$$

两种“交叉连接”方式取较小者，减去原来的两条边，就是这次交换带来的长度增量。选择使 $\Delta$ 最小的边对，就得到当前划分下最好的合并方式。合并后的回路长度为

$$
T_l+T_r+\Delta(e_l,e_r).
$$

由于 $T_l+T_r$ 固定，最小化新回路长度等价于最小化 $\Delta$。

> [!note] 为什么枚举所有边对是 $O(n^2)$？
> 左右两个点集分别约有 $n/2$ 个点，每个巡回有 $O(n)$ 条边，因此边对数量为
> $$
> |L|\cdot |R|=O(n^2).
> $$

分治在这里于递归调用**之前**做划分，在递归调用**之后**做换边合并；这两步都是算法不可省略的组成部分。

#### 代价

$$
W(n)=2W(n/2)+O(n^2)=O(n^2),
$$

$$
S(n)=S(n/2)+O(\log n)=O(\log^2 n).
$$

- 每一层枚举 $O(n^2)$ 个边对并求最小增量；
- 递归深度为 $O(\log n)$；
- 求最小值的 reduce 可以在 $O(\log n)$ span 内完成；
- 因此总 work 由最顶层支配，为 $O(n^2)$；span 为 $O(\log^2 n)$。

> [!warning] 这是启发式，不是精确算法
> 分治加局部换边可以得到一个合法巡回，但不能保证它是全局最短巡回。课件将其放在“近似算法/启发式”的语境下讨论：若愿意投入更多（但仍是多项式级的）工作量，可以提高解的质量。

### 2.7 Strengthening：强化问题定义

有些分治算法无法直接合并子问题的答案，因为子问题返回的信息不够。**Strengthening** 的做法是：

> 定义一个比原问题“返回更多信息”的问题，使得子问题的解可以更容易地组合成原问题的解。

> [!example] 括号匹配
> 原问题只问“括号串是否匹配”。如果只返回 true/false，合并两个子串时信息不够。
>
> 强化后，每个子串返回：
> - 未匹配的右括号数；
> - 未匹配的左括号数。
>
> 合并两个相邻子串时，可以用左子串未匹配的左括号去匹配右子串未匹配的右括号。这样每个子串的摘要可以 $O(1)$ 合并，最后判断两个未匹配数是否都为 0。
>
> 也就是说：**多返回一点信息，换来了可组合性。**

这个思想在后面的 MCSS 分治中会再次出现：为了把合并从 $O(n)$ 降到 $O(1)$，每个子问题额外返回最大前缀和、最大后缀和、总和。

### 2.8 用 Reduce 表达分治

很多分治算法可以写成“先 map，再 reduce”的形式：

$$
\begin{array}{l}
\text{\texttt{myDC A =}}\\
\quad \text{\texttt{if isEmpty A then}}\\
\qquad \text{\texttt{emptyVal}}\\
\quad \text{\texttt{else if isSingleton A then}}\\
\qquad \text{\texttt{base}}(A[0])\\
\quad \text{\texttt{else}}\\
\qquad \text{\texttt{let}}\\
\qquad\quad (L, R) = \text{\texttt{splitMid }} A\\
\qquad\quad (L', R') = \text{\texttt{myDC }} L\ \parallel\ \text{\texttt{myDC }} R\\
\qquad \text{\texttt{in}}\\
\qquad\quad \text{\texttt{my\_combine}}(L', R')\\
\qquad \text{\texttt{end}}
\end{array}
$$

它等价于：

$$
\text{\texttt{reduce my\_combine emptyVal (map base S)}}
$$

其中：

- `base` 处理单个元素；
- `my_combine` 合并两个子结果；
- `emptyVal` 是空序列的单位元。

这说明：**分治和 reduce 不是互斥的**。当合并操作满足结合律时，分治可以看作一棵并行的归约树。

---

## 3. 收缩（Contraction）

### 3.1 收缩算法模板

收缩与分治的结构相似，但核心动作不同：

1. **Base case**：实例足够小时直接求解；
2. **Inductive step**：
   1. **Contract**：把问题 $P$ 的实例映射成一个**规模更小的同一问题 $P$** 的实例；
   2. **Solve**：递归求解这个更小的实例；
   3. **Expand**：用较小实例的解，构造原实例的解。

```text
原实例 ──Contract──▶ 更小的同一问题实例
                         │
                       Solve
                         ▼
原实例答案 ◀──Expand── 较小实例的答案
```

收缩的优点：

- 正确性和复杂度通常可以用归纳法证明；
- 如果 contract 和 expand 的 span 很低，并且规模按几何级数缩小，那么整个算法的 span 也会很低；
- 很适合设计**work-optimal** 的并行算法。

### 3.2 用收缩实现 Reduce

假设 $f$ 满足结合律，$id$ 是单位元，序列长度为 $2$ 的幂（不足时可以用 $id$ 补齐，或单独处理最后一个元素）。

$$
\begin{array}{l}
\text{\texttt{reduceContract f id a =}}\\
\quad \text{\texttt{if }} |a| = 0 \text{\texttt{ then}}\\
\qquad id\\
\quad \text{\texttt{else if }} |a| = 1 \text{\texttt{ then}}\\
\qquad a[0]\\
\quad \text{\texttt{else}}\\
\qquad \text{\texttt{let}}\\
\qquad\quad b = \langle f(a[2i], a[2i+1]) : 0 \le i < |a|/2 \rangle\\
\qquad \text{\texttt{in}}\\
\qquad\quad \text{\texttt{reduceContract f id }} b\\
\qquad \text{\texttt{end}}
\end{array}
$$

**Contract**：把相邻的两个元素用 $f$ 合并，序列长度减半。

> [!example] 对 $\langle 2,1,3,2,2,5,4,1\rangle$ 求和
> $$
> \langle 2,1,3,2,2,5,4,1\rangle
> \to \langle 3,5,7,5\rangle
> \to \langle 8,12\rangle
> \to \langle 20\rangle.
> $$

- **Solve**：递归地对缩短后的序列继续收缩；
- **Expand**：不需要额外操作，因为收缩后的序列的 reduce 值就是原序列的 reduce 值。

**代价**：

$$
W(n)=W(n/2)+O(n)=O(n),
$$

$$
S(n)=S(n/2)+O(1)=O(\log n).
$$

> [!question] 为什么 work 是 $O(n)$？
> $$
> n+\frac n2+\frac n4+\cdots<2n.
> $$
> 每一层的收缩都可以并行完成，所以 span 每层只增加常数，总共 $O(\log n)$ 层。

### 3.3 用收缩实现 Scan

Scan 看起来是“天生串行”的，因为每个前缀都依赖前一个前缀。但收缩可以把它的 work 降到 $O(n)$。

以下同样假设 $n$ 是 $2$ 的幂；一般长度可以补齐或单独处理最后一个元素。

#### Contract

把相邻元素两两合并：

$$
a'=\left\langle f(a[2i],a[2i+1]):0\le i<\frac n2\right\rangle.
$$

#### Solve

递归计算 $a'$ 的 scan：

$$
(r,t)=\operatorname{scan}(f,id,a').
$$

其中 $r$ 是 $a'$ 的前缀结果序列，$t$ 是总结果。

#### Expand

对原序列的每个位置 $i$，构造前缀结果 $p_i$：

$$
p_i=
\begin{cases}
r[i/2], & i\text{ 为偶数},\\[4pt]
f(r[i/2],a[i-1]), & i\text{ 为奇数}.
\end{cases}
$$

最终返回：

$$
\left(\langle p_0,p_1,\dots,p_{n-1}\rangle,\ t\right).
$$

> [!example] 完整展开
> 原序列：
> $$
> a=\langle 2,1,3,2,2,5,4,1\rangle.
> $$
>
> 收缩：
> $$
> a'=\langle 3,5,7,5\rangle.
> $$
>
> 递归 scan：
> $$
> \operatorname{scan}(+,0,a')=(\langle 0,3,8,15\rangle,20).
> $$
>
> 展开：
>
> | $i$ | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
> |---|---|---|---|---|---|---|---|---|
> | $p_i$ | 0 | 2 | 3 | 6 | 8 | 10 | 15 | 19 |
>
> 因此：
> $$
> \operatorname{scan}(+,0,a)
> =
> (\langle 0,2,3,6,8,10,15,19\rangle,20).
> $$

**代价**：

$$
W(n)=W(n/2)+O(n)=O(n),
$$

$$
S(n)=S(n/2)+O(1)=O(\log n).
$$

- Contract 和 Expand 都是对 $O(n)$ 个位置做常数级操作，work 为 $O(n)$、span 为 $O(1)$；
- 递归深度为 $O(\log n)$；
- 因此总 work 为 $O(n)$，span 为 $O(\log n)$。

> [!success] 关键对比
> - 分治 scan：$W=O(n\log n)$，$S=O(\log n)$；
> - 收缩 scan：$W=O(n)$，$S=O(\log n)$。
>
> 收缩 scan 是 work-optimal 的并行前缀和算法。

---

## 4. Maximum Contiguous Subsequence Sum（MCSS）

### 4.1 问题定义

**子序列（subsequence）**：从原序列中删除零个或多个元素，保持剩余元素相对顺序得到的序列。

**连续子序列（contiguous subsequence）**：
对序列 $a$，形如
$$
b=a[i\dots j],\qquad 0\le i\le j<n
$$
的子序列，即下标连续的一段。

**最大连续子序列（MCS）问题**：求使和最大的连续子序列本身（通常返回下标 $i,j$）：

$$
\operatorname{MCS}(a)
=
\arg\max_{0\le i\le j<|a|}
\sum_{k=i}^{j}a[k].
$$

**最大连续子序列和（MCSS）问题**：只求这个最大和：

$$
\operatorname{MCSS}(a)
=
\max_{0\le i\le j<|a|}
\sum_{k=i}^{j}a[k].
$$

课件规定空序列的和为 $-\infty$，这样空候选不会“意外地”成为最大值。

> [!example] 一个具体实例
> $$
> S=\langle 0,-1,2,-1,4,-1,0\rangle.
> $$
> 最大连续子序列是
> $$
> \langle 2,-1,4\rangle,
> $$
> 其和为
> $$
> 2-1+4=5.
> $$
> 因此 $\operatorname{MCSS}(S)=5$。

长度为 $n$ 的序列共有

$$
\frac{n(n+1)}2
$$

个非空连续子序列（若把空序列也算上则再加 1），数量级为 $O(n^2)$。

### 4.2 蛮力算法

最直接的做法：

1. 枚举所有 $O(n^2)$ 个连续子序列 $(i,j)$；
2. 对每个子序列用 `reduce + 0` 求和；
3. 用 `reduce max` 求所有和的最大值。

也可以先把 MCSS 归约到 MCS：用 MCS 算法找出最大子序列，再对这个子序列求和。但后者会重复计算 MCS 搜索过程中已经算过的和，因此更直接的做法是在枚举 $(i,j)$ 时同时记录子序列的和。

MCS 版本可以同时记录下标和和：

$$
\begin{array}{l}
\text{\texttt{MCSBF a =}}\\
\quad \text{\texttt{let}}\\
\qquad \text{\texttt{maxSum}}((i, j, s), (k, l, t)) =\\
\qquad\qquad \text{\texttt{if }} s > t \text{\texttt{ then }} (i, j, s) \text{\texttt{ else }} (k, l, t)\\
\qquad b = \langle (i, j, \text{\texttt{reduce + 0 }} a[i..j]) : 0 \le i \le j < n \rangle\\
\qquad (i, j, s) = \text{\texttt{reduce maxSum }} (-1, -1, -\infty)\ b\\
\quad \text{\texttt{in}}\\
\qquad (i, j)\\
\quad \text{\texttt{end}}
\end{array}
$$

MCSS 版本只需对所有子序列和取最大值。

> [!warning] 冗余在哪里？
> 课件展示的 MCS 蛮力算法先求出最大子序列，再对这个子序列求一次和。但这个和其实在 MCS 的搜索过程中已经算过，属于重复计算。
>
> 更本质的冗余是：**不同子序列之间大量重叠**。例如 $a[i\dots j]$ 与 $a[i\dots j+1]$ 只差一个元素，但蛮力算法会把前缀全部重新加一遍。

**代价**：

- 单个子序列 $(i,j)$ 求和需要 $O(j-i)$ work、$O(\log(j-i))$ span；
- 共有 $O(n^2)$ 个子序列；
- 总 work：
  $$
  W(n)=O(n^3);
  $$
- 所有子序列可以并行求和，最后再做一次 max reduce，因此：
  $$
  S(n)=O(\log n).
  $$

这是一个“**span 很低，但 work 极大**”的算法。

### 4.3 归约到 MCSSS / MCSSE

为了消除部分冗余，先定义两个“固定一端”的子问题。

#### MCSSS：固定起点

**Maximum Contiguous Subsequence Sum with Start**：求从给定位置 $i$ 开始的连续子序列的最大和。

$$
\operatorname{MCSSS}(a,i)
=
\max_{i\le j<n}
\sum_{k=i}^{j}a[k].
$$

做法：对后缀 $a[i\dots n-1]$ 做一次 `scan + 0`，然后取所有非空前缀和的最大值。

- Work：$O(n-i)$；
- Span：$O(\log(n-i))$。

#### MCSSE：固定终点

**Maximum Contiguous Subsequence Sum with Ending**：求以给定位置 $j$ 结尾的连续子序列的最大和。

$$
\operatorname{MCSSE}(a,j)
=
\max_{0\le i\le j}
\sum_{k=i}^{j}a[k].
$$

做法：对前缀 $a[0\dots j]$ 做 `scan + 0`，得到前缀和序列 $b$ 及总和 $v$；再求 $b$ 的最小值 $w$：

$$
\begin{array}{l}
\text{\texttt{MCSSEOpt a j =}}\\
\quad \text{\texttt{let}}\\
\qquad (b, v) = \text{\texttt{scan + 0 }} a[0..j]\\
\qquad w = \text{\texttt{reduce min }} \infty\ b\\
\quad \text{\texttt{in}}\\
\qquad v - w\\
\quad \text{\texttt{end}}
\end{array}
$$

原因是：以 $j$ 结尾的任意子序列和都可以写成“前缀 $j$ 的总和减去它前面的某个前缀和”。为了让差最大，就要减去**最小的前缀和**。

- Work：$O(j)$；
- Span：$O(\log j)$。

#### 归约回 MCSS

$$
\operatorname{MCSS}(a)
=
\max_{0\le i<n}\operatorname{MCSSS}(a,i)
=
\max_{0\le j<n}\operatorname{MCSSE}(a,j).
$$

即：枚举所有起点（或终点），分别求解，再取最大值。

**代价**：

- 所有起点/终点可以并行处理；
- Work：
  $$
  \sum_{i=0}^{n-1}O(n-i)=O(n^2);
  $$
- Span：
  $$
  O(\log n).
  $$

> [!note] 仍然存在的冗余
> 归约到 MCSSS 或 MCSSE 后，work 从 $O(n^3)$ 降到了 $O(n^2)$，但不同起点（或不同终点）对应的 scan 仍然在重复计算重叠部分。要彻底消除冗余，需要利用“相邻终点之间的递推关系”。

### 4.4 MCSSE 的扩展引理与迭代算法（Kadane）

设 $M_i$ 是**以位置 $i$ 结尾**的最大连续子序列和。则：

$$
M_{i+1}
=
\max(M_i+a[i+1],\ a[i+1])
=
a[i+1]+\max(M_i,0).
$$

> [!question] 为什么？
> 考虑以 $i+1$ 结尾的最优子序列：
> - 如果它包含位置 $i$，那么它去掉 $a[i+1]$ 后，必须是以 $i$ 结尾的最优子序列；否则可以把前缀替换成更优的，得到更大的总和。
> - 如果它不包含位置 $i$，那么它只能是单独的 $a[i+1]$。
>
> 两种情况取较大者，就得到上式。

因此可以从左到右迭代：

$$
\begin{array}{l}
\text{\texttt{MCSSIterative a =}}\\
\quad \text{\texttt{let}}\\
\qquad f(\text{\texttt{sum}}, x) =\\
\qquad\qquad \text{\texttt{if }} \text{\texttt{sum}} + x \ge x \text{\texttt{ then}}\\
\qquad\qquad\qquad \text{\texttt{sum}} + x\\
\qquad\qquad \text{\texttt{else}}\\
\qquad\qquad\qquad x\\
\qquad b = \text{\texttt{iteratePrefixes }} f\ (-\infty)\ a\\
\quad \text{\texttt{in}}\\
\qquad \text{\texttt{reduce max }} (-\infty)\ b\\
\quad \text{\texttt{end}}
\end{array}
$$

- `iteratePrefixes` 从左到右计算每个位置结尾的最大和；
- 最后对所有 $M_i$ 取最大值。

**代价**：

$$
W(n)=O(n),\qquad S(n)=O(n).
$$

> [!warning] 这个算法没有并行性
> `iteratePrefixes` 的每一步都依赖前一步的结果，关键路径长度为 $n$。因此它是一个很好的**线性时间串行算法**，但不是并行算法。

### 4.5 基于 Scan 的并行 MCSS

#### 关键观察

任意连续子序列和都可以写成两个前缀和之差：

$$
\sum_{k=i}^{j}a[k]
=
\sum_{k=0}^{j}a[k]-\sum_{k=0}^{i-1}a[k].
$$

因此，以 $j$ 结尾的最大子序列和，等于“前缀 $j$ 的和”减去“$j$ 之前的最小前缀和”。

#### 算法

$$
\begin{array}{l}
\text{\texttt{MCSSOpt a =}}\\
\quad \text{\texttt{let}}\\
\qquad (b, v) = \text{\texttt{scan + 0 }} a\\
\qquad c = \text{\texttt{append }} b\ \langle v \rangle\\
\qquad (d, \_) = \text{\texttt{scan min }} \infty\ c\\
\qquad e = \langle c[i] - d[i] : 1 \le i \le |a| \rangle\\
\quad \text{\texttt{in}}\\
\qquad \text{\texttt{reduce max }} (-\infty)\ e\\
\quad \text{\texttt{end}}
\end{array}
$$

其中：

- `b` 是长度 $n$ 的前缀和序列（不含总和）；
- `c = append b <v>` 长度为 $n+1$，且
  $$
  c[k]=\sum_{t=0}^{k-1}a[t],\qquad c[0]=0;
  $$
- `d` 是 `c` 的前缀最小值序列：
  $$
  d[k]=\min_{0\le t<k}c[t];
  $$
- 对每个 $i$，$c[i]-d[i]$ 就是“以 $i-1$ 结尾的最大子序列和”。

> [!warning] 边界修正
> 课件第 78 页把范围写成 $0<i<|a|$。若严格照此实现，会漏掉“以最后一个元素结尾”的子序列。正确范围应为
> $$
> 1\le i\le |a|.
> $$
> 这样 $e$ 才覆盖所有可能的结尾位置。

#### 正确性

对每个 $i$：

1. $c[i]$ 是前 $i$ 个元素的总和；
2. $d[i]$ 是 $c[0],\dots,c[i-1]$ 中的最小值；
3. 因此 $c[i]-d[i]$ 是“以第 $i-1$ 个元素结尾”的最大子序列和；
4. 对所有 $i$ 取最大值，就得到整个序列的 MCSS。

#### 代价

- 两次 scan：$O(n)$ work，$O(\log n)$ span；
- `append`、逐元素相减、max reduce：$O(n)$ work，$O(\log n)$ span；
- 总代价：

$$
W(n)=O(n),\qquad S(n)=O(\log n).
$$

> [!example] 三个用于检查的例子
> 1. $a=\langle 1,-2,3,-1,2,-3\rangle$：最大和为 $4$，对应子序列 $\langle 3,-1,2\rangle$；
> 2. $a=\langle 1,4,-1,5,-4,0,2\rangle$：最大和为 $9$，对应子序列 $\langle 1,4,-1,5\rangle$；
> 3. $a=\langle -1,4,2,-5,4,0,-2\rangle$：最大和为 $6$，对应子序列 $\langle 4,2\rangle$。

### 4.6 分治解法 I：跨分界点合并

把序列分成左右两半 $L,R$。

递归处理：

- 最优子序列完全在 $L$ 中；
- 最优子序列完全在 $R$ 中。

但还有一种情况：最优子序列**跨过分界点**。这时它由两部分组成：

$$
\text{左半部分的最大后缀和}+\text{右半部分的最大前缀和}.
$$

$$
\begin{array}{l}
\text{\texttt{MCSSDC a =}}\\
\quad \text{\texttt{if }} |a| = 0 \text{\texttt{ then}}\\
\qquad -\infty\\
\quad \text{\texttt{else if }} |a| = 1 \text{\texttt{ then}}\\
\qquad a[0]\\
\quad \text{\texttt{else}}\\
\qquad \text{\texttt{let}}\\
\qquad\quad (b, c) = \text{\texttt{splitMid }} a\\
\qquad\quad (m_b, m_c) = \text{\texttt{MCSSDC }} b\ \parallel\ \text{\texttt{MCSSDC }} c\\
\qquad\quad m_{bc} = \text{\texttt{bestAcross}}(b, c)\\
\qquad \text{\texttt{in}}\\
\qquad\quad \max\{m_b, m_c, m_{bc}\}\\
\qquad \text{\texttt{end}}
\end{array}
$$

`bestAcross(b,c)` 的计算：

1. 求 $b$ 的最大后缀和；
2. 求 $c$ 的最大前缀和；
3. 两者相加。

这两步都可以用一次 scan/reduce 在 $O(n)$ work、$O(\log n)$ span 内完成。

> [!example] 一个小例子
> 对
> $$
> S=\langle -2,-1,2,3,2,-2\rangle
> $$
> 从中间分成 $L=\langle -2,-1,2\rangle$ 和 $R=\langle 3,2,-2\rangle$。
> - 左半部分的最大子序列和是 $2$；
> - 右半部分的最大子序列和是 $3+2=5$；
> - 跨分界点时，左半部分最大后缀和为 $2$，右半部分最大前缀和为 $3+2=5$，合计 $7$。
>
> 因此
> $$
> \operatorname{MCSS}(S)=\max(2,5,7)=7,
> $$
> 对应子序列 $\langle 2,3,2\rangle$。

**代价**：

$$
W(n)=2W(n/2)+O(n)=O(n\log n),
$$

$$
S(n)=S(n/2)+O(\log n)=O(\log^2 n).
$$

> [!note] Work 的代入法证明
> 猜测 $W(n)\le \kappa_1 n\log n+\kappa_2$。则
> $$
> \begin{aligned}
> W(n)
> &\le 2\left(\kappa_1\frac n2\log\frac n2+\kappa_2\right)+kn\\
> &=\kappa_1n(\log n-1)+2\kappa_2+kn\\
> &=\kappa_1n\log n+\kappa_2+(kn+\kappa_2-\kappa_1n).
> \end{aligned}
> $$
> 取 $\kappa_1\ge k+\kappa_2$，并取足够大的 $\kappa_2$ 满足基本情况，即可使最后一项非正，从而 $W(n)=O(n\log n)$。

**瓶颈**：合并需要线性时间。能不能让合并变成常数时间？

### 4.7 分治解法 II：强化子问题，做到线性 Work

答案是 **Strengthening**：让每个子问题不仅返回 MCSS，还返回：

- $m$：最大连续子序列和；
- $p$：最大前缀和；
- $s$：最大后缀和；
- $t$：整个序列的总和。

记一个子问题的摘要为四元组：

$$
(m,p,s,t).
$$

#### 基本情况

- 空序列：
  $$
  (-\infty,-\infty,-\infty,0);
  $$
- 单元素 $x$：
  $$
  (x,x,x,x).
  $$

#### 合并

设

$$
L=(m_1,p_1,s_1,t_1),\qquad R=(m_2,p_2,s_2,t_2).
$$

合并后的四元组为：

$$
\begin{aligned}
m&=\max(m_1,\ m_2,\ s_1+p_2),\\
p&=\max(p_1,\ t_1+p_2),\\
s&=\max(s_1+t_2,\ s_2),\\
t&=t_1+t_2.
\end{aligned}
$$

解释：

- **$m$**：最优子序列要么完全在左，要么完全在右，要么跨分界点（左的最大后缀 + 右的最大前缀）；
- **$p$**：最大前缀要么完全在左，要么包含整个左半部分再加上右半部分的最大前缀；
- **$s$**：最大后缀要么包含整个右半部分再加上左半部分的最大后缀，要么完全在右；
- **$t$**：总和直接相加。

$$
\begin{array}{l}
\text{\texttt{MCSSDCAux a =}}\\
\quad \text{\texttt{if }} |a| = 0 \text{\texttt{ then}}\\
\qquad (-\infty, -\infty, -\infty, 0)\\
\quad \text{\texttt{else if }} |a| = 1 \text{\texttt{ then}}\\
\qquad (a[0], a[0], a[0], a[0])\\
\quad \text{\texttt{else}}\\
\qquad \text{\texttt{let}}\\
\qquad\quad (b, c) = \text{\texttt{splitMid }} a\\
\qquad\quad ((m_1, p_1, s_1, t_1), (m_2, p_2, s_2, t_2)) =\\
\qquad\qquad \text{\texttt{MCSSDCAux }} b\ \parallel\ \text{\texttt{MCSSDCAux }} c\\
\qquad \text{\texttt{in}}\\
\qquad\quad (\max(s_1 + p_2, m_1, m_2),\\
\qquad\qquad \max(p_1, t_1 + p_2),\\
\qquad\qquad \max(s_1 + t_2, s_2),\\
\qquad\qquad t_1 + t_2)\\
\qquad \text{\texttt{end}}\\[6pt]
\text{\texttt{MCSSDC a =}}\\
\quad \text{\texttt{let}}\\
\qquad (m, \_, \_, \_) = \text{\texttt{MCSSDCAux }} a\\
\quad \text{\texttt{in}}\\
\qquad m\\
\quad \text{\texttt{end}}
\end{array}
$$

#### 代价

`splitMid` 在 array/tree sequence 上需要 $O(\log n)$ work 和 span，因此：

$$
W(n)=2W(n/2)+O(\log n),
$$

$$
S(n)=S(n/2)+O(\log n).
$$

初看 work 像是 $O(n\log n)$，但实际上每层的总代价并没有那么大：

- 第 $i$ 层有 $2^i$ 个节点；
- 每个节点的规模是 $n/2^i$；
- 每个节点花费 $O(\log(n/2^i))$；
- 第 $i$ 层总代价约为
  $$
  2^i\log\frac{n}{2^i}.
  $$

求和：

$$
W(n)
\le
\sum_{i=0}^{\log n}k\,2^i\log\frac{n}{2^i}
=
O(n).
$$

> [!note] 代入法证明 $W(n)=O(n)$
> 猜测
> $$
> W(n)\le \kappa_1n-\kappa_2\log n-\kappa_3.
> $$
> 代入：
> $$
> \begin{aligned}
> W(n)
> &\le 2W(n/2)+k\log n\\
> &\le 2\left(\kappa_1\frac n2-\kappa_2\log\frac n2-\kappa_3\right)+k\log n\\
> &=\kappa_1n-2\kappa_2(\log n-1)-2\kappa_3+k\log n\\
> &=(\kappa_1n-\kappa_2\log n-\kappa_3)
>   +(k\log n-\kappa_2\log n+2\kappa_2-\kappa_3).
> \end{aligned}
> $$
> 取 $\kappa_2=k$，并要求
> $$
> 2\kappa_2-\kappa_3\le 0,
> $$
> 即 $\kappa_3\ge 2k$。基本情况下 $W(1)\le k$，猜测要求
> $$
> \kappa_1-\kappa_3\le k.
> $$
> 取
> $$
> \kappa_2=k,\qquad \kappa_3=2k,\qquad \kappa_1=3k
> $$
> 即可满足所有条件。因此 $W(n)=O(n)$。

Span 为：

$$
S(n)=S(n/2)+O(\log n)=O(\log^2 n).
$$

> [!success] 分治解法 II 的意义
> 通过多返回 $p,s,t$ 三个信息，把合并从 $O(n)$ 降到了 $O(1)$；虽然 `splitMid` 每层有 $O(\log n)$ 的代价，但所有层加起来 work 仍然是 $O(n)$。
>
> 这就是 Strengthening 的典型收益：**增加每个子问题的返回信息，换取更便宜的合并**。

### 4.8 MCSS 各算法对比

| 算法 | Work | Span | 说明 |
|---|---:|---:|---|
| 蛮力枚举所有子序列 | $O(n^3)$ | $O(\log n)$ | 大量重复求和 |
| 归约到 MCSSS | $O(n^2)$ | $O(\log n)$ | 枚举所有起点 |
| 归约到 MCSSE | $O(n^2)$ | $O(\log n)$ | 枚举所有终点 |
| 迭代/Kadane | $O(n)$ | $O(n)$ | 线性 work，但无并行性 |
| 基于 scan | $O(n)$ | $O(\log n)$ | work-optimal 的并行解 |
| 分治 I | $O(n\log n)$ | $O(\log^2 n)$ | 合并需要线性时间 |
| 分治 II（强化） | $O(n)$ | $O(\log^2 n)$ | 合并常数时间，work 线性 |

> [!tip] 怎么选？
> - 若只要求串行线性时间：Kadane 最简单；
> - 若要求并行且 work 最优：scan 版本最优，span 为 $O(\log n)$；
> - 若希望用分治框架并保持线性 work：用强化后的分治 II，但 span 会多一个 $\log$ 因子；
> - 分治 I 更适合作为理解“跨分界点合并”的教学版本。

---

## 5. 练习与复习

### 5.1 课件中的练习

1. **改进分析中的界**  
   课件指出某些分析不是紧界：存在被 $O(|a|\cdot|b|)$ 主导的界，能否进一步改进？

2. **把 Strengthening 用到蛮力算法**  
   描述如何修改 `MCS: Brute Force` 和 `MCSS: Brute Force`，使其实现课件中的强化思路；强化后 work 和 span 如何变化？

3. **证明 MCSSE 扩展引理**  
   证明
   $$
   M_{i+1}=\max(M_i+a[i+1],a[i+1]).
   $$
   提示：对“以 $i+1$ 结尾的最优子序列是否包含 $i$”分类讨论；若不包含 $i$，它只能是单元素；若包含 $i$，去掉最后一个元素后必须是以 $i$ 结尾的最优子序列，否则可以替换成更优前缀。

### 5.2 本讲要点

> [!summary] 记住这几句话
> 1. **Work 看总和，Span 看最长依赖链**；分治的 work 递推用求和，span 递推用 max。
> 2. **分治**适合独立子问题；合并代价往往决定总 work。
> 3. **收缩**通过“Contract → Solve → Expand”把规模几何缩小；对 reduce 和 scan 都能做到 work-optimal。
> 4. **Scan 的分治版**是 $O(n\log n)$ work，**收缩版**是 $O(n)$ work、$O(\log n)$ span。
> 5. **MCSS**展示了从蛮力到归约、再到并行最优算法的完整演化：
>    $$
>    O(n^3)\ \longrightarrow\ O(n^2)\ \longrightarrow\ O(n).
>    $$
> 6. **Strengthening** 是分治中的重要技巧：多返回前缀、后缀、总和等信息，可以把合并从线性时间降为常数时间。
> 7. 处理 scan/MCSS 时要注意**空序列、单位元、边界下标**；例如基于 scan 的 MCSS 中，$i$ 应取到 $|a|$，否则会漏掉以最后一个元素结尾的答案。

---

## 6. 一页纸速查

### 分治 vs 收缩

| | 分治 | 收缩 |
|---|---|---|
| 核心 | 拆成多个子问题 | 映射成一个更小的同一问题 |
| 步骤 | Divide → Recurse → Combine | Contract → Solve → Expand |
| 并行性 | 子问题之间并行 | Contract/Expand 内部并行 |
| 典型例子 | reduce、merge sort、scan、TSP、MCSS | reduce、scan |

### 关键递推式

$$
\begin{aligned}
\text{D\&C reduce: }& W(n)=2W(n/2)+O(1)=\Theta(n), && S(n)=S(n/2)+O(1)=\Theta(\log n);\\
\text{D\&C scan: }& W(n)=2W(n/2)+O(n)=O(n\log n), && S(n)=S(n/2)+O(1)=O(\log n);\\
\text{Contraction scan: }& W(n)=W(n/2)+O(n)=O(n), && S(n)=S(n/2)+O(1)=O(\log n);\\
\text{Merge sort: }& W(n)=2W(n/2)+O(n)=\Theta(n\log n), && S(n)=S(n/2)+O(\log n)=O(\log^2 n);\\
\text{MCSS D\&C I: }& W(n)=2W(n/2)+O(n)=O(n\log n), && S(n)=S(n/2)+O(\log n)=O(\log^2 n);\\
\text{MCSS D\&C II: }& W(n)=2W(n/2)+O(\log n)=O(n), && S(n)=S(n/2)+O(\log n)=O(\log^2 n).
\end{aligned}
$$

### 一句话总结

> **分治负责“拆开并行”，收缩负责“缩小规模”；MCSS 则把归约、蛮力、分治、强化和 scan 串成了一条从 $O(n^3)$ 到 $O(n)$ 的优化路径。**
