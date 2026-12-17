# Exercise — Algorithm Analysis

> 参考课件：[[并行数据结构与算法/课件/3 - Algorithm Analysis.pdf#page=55|3 - Algorithm Analysis，p55–56]]
>
> 约定：$f$ 渐近支配 $g$ 指存在常数 $c>0$ 与 $n_0$，使得对所有 $n\ge n_0$ 有 $|g(n)|\le c|f(n)|$。题目中的 $\ln^k n$ 表示 $(\ln n)^k$；对数底数只影响常数因子，不改变渐近结论。

## 1. Linear growth versus polylogarithmic growth

> **Problem.** Prove that for all $k$, $f(n)=n$ asymptotically dominates $g(n)=\ln^k n$.

### Solution

对固定的实数 $k$ 分情况讨论。

**情形 1：$k\le 0$。** 当 $n\ge e$ 时，$\ln n\ge 1$，因此

$$
0<\ln^k n\le 1.
$$

取 $c=1$、$n_0=e$，便有 $|g(n)|\le 1\le n=|f(n)|$，所以 $f$ 渐近支配 $g$。

**情形 2：$k>0$。** 令 $m=\lceil k\rceil$。当 $n\ge e$ 时，$\ln n\ge 1$，故

$$
\ln^k n\le \ln^m n.
$$

因此只需证明 $\ln^m n=o(n)$。对整数 $m$ 连续使用 $m$ 次洛必达法则：

$$
\begin{aligned}
\lim_{n\to\infty}\frac{\ln^m n}{n}
&=\lim_{n\to\infty}\frac{m\ln^{m-1}n}{n}\\
&=\lim_{n\to\infty}\frac{m(m-1)\ln^{m-2}n}{n}\\
&=\cdots\\
&=\lim_{n\to\infty}\frac{m!}{n}=0.
\end{aligned}
$$

所以存在 $n_0$，使得对所有 $n\ge n_0$ 有 $\ln^m n\le n$。于是

$$
|g(n)|=\ln^k n\le \ln^m n\le n=|f(n)|,
$$

即 $f(n)=n$ 渐近支配 $g(n)=\ln^k n$。

> [!note]
> 若题目只要求 $k$ 为非负整数，上面的情形 2 已经足够；把 $k$ 推广到任意固定实数只需用 $\lceil k\rceil$ 过渡。若 $k$ 随 $n$ 变化，则结论不一定成立：例如取 $k(n)=2\ln n/\ln\ln n$（$n>e$），则
> $$
> \ln^{k(n)}n=\exp(k(n)\ln\ln n)=\exp(2\ln n)=n^2,
> $$
> 它不被 $n$ 支配。

## 2. Transitivity of asymptotic dominance

> **Problem.** Prove that asymptotic dominance is transitive.

### Solution

设 $f$ 渐近支配 $g$，$g$ 渐近支配 $h$。根据定义，存在常数 $c_1,c_2>0$ 与 $n_1,n_2$，使得

$$
|g(n)|\le c_1|f(n)|\qquad(n\ge n_1),
$$

$$
|h(n)|\le c_2|g(n)|\qquad(n\ge n_2).
$$

令 $n_0=\max\{n_1,n_2\}$。对所有 $n\ge n_0$，两条不等式同时成立，因此

$$
|h(n)|\le c_2|g(n)|\le c_1c_2|f(n)|.
$$

因为 $c_1c_2>0$，按定义 $f$ 渐近支配 $h$。故渐近支配具有传递性。

> [!note]
> 这正好说明 $O(\cdot)$ 的传递性：若 $g\in O(f)$ 且 $h\in O(g)$，则 $h\in O(f)$。渐近支配还具有自反性（取 $c=1$），但一般不具有反对称性或完全性。

## 3. Extending an asymptotic bound to every input size

> **Problem.** Prove or disprove the following statement: if $g(n)\in O(f(n))$ and $g(n)$ is a finite function ($g(n)$ is finite for all $n$), then it follows that there exist constants $k_1$ and $k_2$ such that, for all $n\ge 1$,
> $$
> g(n)\le k_1f(n)+k_2.
> $$

### Solution

**结论：命题按字面并不成立；但在算法分析通常采用的“$f,g$ 为非负成本函数”假设下成立。**

#### 反例：允许 $f$ 变号时命题为假

取

$$
f(n)=(-1)^n n,\qquad g(n)=n.
$$

因为 $|g(n)|=|f(n)|$，所以 $g\in O(f)$（取 $c=1$、$n_0=1$）。假设存在常数 $k_1,k_2$，使得对所有 $n\ge 1$ 有

$$
n\le k_1(-1)^n n+k_2.
$$

当 $n$ 取偶数时，

$$
n\le k_1n+k_2
\quad\Longrightarrow\quad
(1-k_1)n\le k_2.
$$

令偶数 $n\to\infty$，必须有 $k_1\ge 1$。

当 $n$ 取奇数时，

$$
n\le -k_1n+k_2
\quad\Longrightarrow\quad
(1+k_1)n\le k_2.
$$

但 $1+k_1\ge 2>0$，令奇数 $n\to\infty$ 会得到矛盾。因此不存在这样的 $k_1,k_2$。

#### 在非负成本函数假设下命题成立

设 $f(n)\ge 0$、$g(n)\ge 0$ 对所有 $n\ge 1$ 成立。由 $g\in O(f)$，存在 $c>0$ 与正整数 $n_0$，使得

$$
g(n)\le |g(n)|\le c|f(n)|=cf(n)\qquad(n\ge n_0).
$$

取

$$
k_1=c,
\qquad
k_2=\max\left(0,\ \max_{1\le n<n_0}\bigl(g(n)-cf(n)\bigr)\right),
$$

其中若 $n_0=1$（初始段为空），约定内层最大值为 $0$。由于 $1\le n<n_0$ 只包含有限多个整数，且 $g(n)$ 处处有限，所以 $k_2$ 是有限常数。于是：

- 当 $n\ge n_0$ 时，$g(n)\le cf(n)\le k_1f(n)+k_2$；
- 当 $1\le n<n_0$ 时，由 $k_2$ 的定义同样有 $g(n)\le cf(n)+k_2=k_1f(n)+k_2$。

故不等式对所有正整数 $n$ 成立。

> [!warning] 关键条件
> 证明只用到“$f$ 最终非负”和“$g$ 在有限初始段上有限”。算法分析中的 Work、Span、运行时间都满足这两个条件，所以该结论在课程语境下可以直接使用；但若把 $f$ 当作任意实值函数，则必须加上非负性或最终正性，否则反例成立。

## 4. Conditions for near-perfect speedup

> **Problem.** Describe the conditions under which a parallel algorithm would obtain near-perfect speedups.

### Solution

设并行算法的 Work 为 $W$、Span 为 $S$，使用 $P$ 个处理器；$T_S$ 是解决同一问题的最优顺序算法的运行时间。贪心调度满足

$$
\max\left(\frac WP,S\right)\le T_P<\frac WP+S.
$$

**加速比**定义为

$$
S_P=\frac{T_S}{T_P}.
$$

完美加速是 $S_P=P$；近乎完美的加速指 $S_P\approx P$。

#### 两个基本上界

1. **处理器上界：** $S_P\le P$，因为 $P$ 个处理器最多把工作量缩小 $P$ 倍。
2. **Span 上界：** 因为 $T_P\ge S$，所以
   $$
   S_P=\frac{T_S}{T_P}\le\frac{T_S}{S}.
   $$
   因此要接近 $P$，至少需要 $T_S/S\gtrsim P$，即 $S\lesssim T_S/P$。

#### 获得近乎完美加速的条件

1. **工作高效（work-efficient）：** $W=\Theta(T_S)$，即并行算法的总工作量与最优顺序算法同阶。若 $W\gg T_S$，即使处理器无限多，加速比也被 $T_S/W$ 限制。
2. **并行度充足：**
   $$
   \mathcal P=\frac WS\gg P,
   $$
   等价于 $S\ll W/P$。此时贪心上界中的 $S$ 项相对于 $W/P$ 可以忽略。
3. **负载均衡：** 可并行的任务能较均匀地分配到各处理器，避免“一部分处理器忙碌、其余空闲”。
4. **调度高效：** 调度器接近 work-conserving/greedy，即只要有就绪任务，就不让处理器闲置；同时调度本身的开销要小。
5. **并行开销足够小：** 任务创建、调度、同步、通信、内存访问、缓存失效和资源争用等开销，相对于每个处理器的有效工作量 $W/P$ 可以忽略。
6. **问题规模足够大：** 每个任务包含足够多的有效计算，能够摊薄固定的并行管理开销。

在这些条件下，贪心上界给出

$$
T_P<\frac WP+S=\frac WP\left(1+\frac{P}{\mathcal P}\right)\approx\frac WP,
$$

于是

$$
T_P\approx\frac WP\approx\frac{T_S}{P},
\qquad
S_P=\frac{T_S}{T_P}\approx P.
$$

> [!note]
> “近乎完美”是渐近意义下的结论。实际机器上还受内存带宽、缓存、同步延迟和处理器异构性影响；Work-Span 模型给出的是可达到的上界，而不是对具体运行时间的精确预测。

## 5. Classifying and solving recurrences

> **Problem.** For each of the following recurrences, state whether it is leaf dominated, root dominated, or balanced, and then solve the recurrence:
> $$
> \begin{aligned}
> W(n)&=3W(n/2)+n,\\
> W(n)&=2W(n/3)+n,\\
> W(n)&=3W(n/3)+n,\\
> W(n)&=W(n-1)+n,\\
> W(n)&=\sqrt n\,W(\sqrt n)+n^2,\\
> W(n)&=W(\sqrt n)+W(n/2)+n.
> \end{aligned}
> $$

### Solution

假设基本情况的成本为 $\Theta(1)$；取整只改变常数因子，不影响下列渐近结果。砖块法的判定依据是：对规模为 $m$ 的节点，比较其本地成本 $C(m)$ 与所有子节点的本地成本之和。

#### (1) $W(n)=3W(n/2)+n$

父节点成本为 $n$，三个子节点的成本之和为

$$
3\cdot\frac n2=\frac32n>n.
$$

层成本向叶部按因子 $3/2$ 几何增长，因此是 **leaf dominated（叶支配）**。

第 $i$ 层有 $3^i$ 个规模为 $n/2^i$ 的节点，层成本为

$$
3^i\cdot\frac{n}{2^i}=\left(\frac32\right)^i n.
$$

树深为 $\log_2 n$，故

$$
W(n)=\sum_{i=0}^{\log_2 n}\left(\frac32\right)^i n
=\Theta\left(n^{\log_2 3}\right).
$$

也可用主定理：$a=3$、$b=2$、$f(n)=n=O(n^{\log_2 3-\varepsilon})$，其中 $\varepsilon=\log_2 3-1>0$，属于情形 1，故

$$
\boxed{W(n)=\Theta\left(n^{\log_2 3}\right)}.
$$

#### (2) $W(n)=2W(n/3)+n$

两个子节点的成本之和为

$$
2\cdot\frac n3=\frac23n<n.
$$

层成本向叶部几何减小，因此是 **root dominated（根支配）**。第 $i$ 层成本为 $(2/3)^i n$，总和为

$$
W(n)=\sum_{i=0}^{\log_3 n}\left(\frac23\right)^i n=\Theta(n).
$$

主定理中 $a=2$、$b=3$、$f(n)=n=\Omega(n^{\log_3 2+\varepsilon})$，且正则条件 $2(n/3)\le(2/3)n$ 成立，属于情形 3，故

$$
\boxed{W(n)=\Theta(n)}.
$$

#### (3) $W(n)=3W(n/3)+n$

三个子节点的成本之和为

$$
3\cdot\frac n3=n.
$$

每层成本都是 $\Theta(n)$，因此是 **balanced（平衡）**。树深为 $\log_3 n$，所以

$$
W(n)=\Theta(n\log_3 n)=\Theta(n\lg n).
$$

主定理属于情形 2，故

$$
\boxed{W(n)=\Theta(n\lg n)}.
$$

#### (4) $W(n)=W(n-1)+n$

父节点成本为 $n$，唯一子节点的成本为 $n-1$。二者之比

$$
\frac{C(n)}{C(n-1)}=\frac{n}{n-1}\to 1
$$

不存在固定常数 $\alpha>1$，使层成本按几何级数增大或减小，因此按砖块法的分类属于 **balanced（平衡）**。注意这里的“平衡”只表示不属于根支配或叶支配，并不意味着 $\Theta(n\lg n)$。

展开递推式：

$$
\begin{aligned}
W(n)
&=W(1)+\sum_{k=2}^{n}k\\
&=W(1)+\frac{n(n+1)}2-1.
\end{aligned}
$$

所以

$$
\boxed{W(n)=\Theta(n^2)}.
$$

#### (5) $W(n)=\sqrt n\,W(\sqrt n)+n^2$

对一个规模为 $m$ 的节点，父节点本地成本为 $m^2$，而 $\sqrt m$ 个子节点的成本之和为

$$
\sqrt m\cdot(\sqrt m)^2=m^{3/2}.
$$

因为 $m^2/m^{3/2}=\sqrt m\to\infty$，父节点成本至少是子节点成本之和的固定倍数（对足够大的 $m$），所以是 **root dominated（根支配）**。

更具体地，第 $i$ 层有 $n^{1-1/2^i}$ 个规模为 $n^{1/2^i}$ 的节点，层成本为

$$
n^{1-1/2^i}\left(n^{1/2^i}\right)^2
=n^{1+1/2^i}.
$$

从根部的 $n^2$ 开始，层成本按 $n^{1/2},n^{1/4},\ldots$ 的因子几何衰减，故

$$
\boxed{W(n)=\Theta(n^2)}.
$$

#### (6) $W(n)=W(\sqrt n)+W(n/2)+n$

对一个规模为 $m$ 的节点，父节点本地成本为 $m$，两个子节点的成本之和为

$$
\sqrt m+\frac m2.
$$

当 $m\ge 16$ 时，$\sqrt m\le m/4$，因此

$$
\sqrt m+\frac m2\le\frac34m.
$$

层成本向叶部几何减小，因此是 **root dominated（根支配）**。第 $i$ 层总成本至多为 $(3/4)^i n$，故

$$
W(n)\le\sum_{i\ge0}\left(\frac34\right)^i n=4n.
$$

根节点本身贡献 $n$ 的成本，所以

$$
\boxed{W(n)=\Theta(n)}.
$$

#### 汇总

| 递推式 | 父成本 vs 子成本之和 | 类型 | 解 |
| --- | --- | --- | --- |
| $3W(n/2)+n$ | $n<\frac32n$ | Leaf dominated | $\Theta(n^{\log_2 3})$ |
| $2W(n/3)+n$ | $n>\frac23n$ | Root dominated | $\Theta(n)$ |
| $3W(n/3)+n$ | $n=n$ | Balanced | $\Theta(n\lg n)$ |
| $W(n-1)+n$ | 比值 $\to1$ | Balanced | $\Theta(n^2)$ |
| $\sqrt n\,W(\sqrt n)+n^2$ | $n^2>n^{3/2}$ | Root dominated | $\Theta(n^2)$ |
| $W(\sqrt n)+W(n/2)+n$ | $n>\sqrt n+\frac n2$ | Root dominated | $\Theta(n)$ |

> [!note]
> 对 (4)，砖块法只能判定“平衡”，具体解仍需展开或代入。对 (5)、(6)，递归调用的规模不按常数比例缩小，不能直接套用基础主定理；递归树或砖块法更合适。
