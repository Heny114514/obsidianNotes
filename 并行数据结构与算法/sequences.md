---
title: 并行数据结构与算法 - Lecture 4 Sequences
source: "[[课件/4 - Sequences.pdf]]"
tags:
  - 并行计算
  - 算法
  - 数据结构
  - 序列
---

# Sequences

> [!info] 课件来源
> 本笔记根据 [[课件/4 - Sequences.pdf]]（共 103 页）整理，按课件的六部分展开：序列的定义、Sequence ADT、数组序列的实现、成本规格、算法例子、易失与单线程序列。标为“补充”的内容是为理解而展开的说明，课件没有逐页给出。

## 1 序列的定义

课件：[[课件/4 - Sequences.pdf#page=3|p3–7]]

### 1.1 关系与函数

- 集合 $A$ 到 $B$ 的**（二元）关系（relation）**是笛卡尔积的子集 $R\subseteq A\times B$。其**定义域（domain）**为 $\{a:(a,b)\in R\}$，**值域（range）**为 $\{b:(a,b)\in R\}$。
- 若 $|R|=|\operatorname{domain}(R)|$，即定义域中的每个 $a$ 只对应一个 $b$，则称 $R$ 为**映射（mapping）**，也称**函数（function）**。

这里的“每个”只针对定义域中的元素。$A$ 中不在定义域里的元素可以没有对应值，因此函数不必覆盖整个 $A$。

### 1.2 序列是定义域连续的函数

对元素类型 $\alpha$，一个 **$\alpha$ 序列（$\alpha$ sequence）**是从 $\mathbb N$ 到 $\alpha$ 的函数，其定义域为 $\{0,1,\ldots,n-1\}$，$n\in\mathbb N$。

- $\mathbb N$ 包含 $0$，序列下标从 $0$ 开始（数学传统通常从 $1$ 开始）。
- 序列中的元素按下标全序排列；下标唯一，元素值可以重复。
- $\langle a_0,a_1,\ldots,a_{n-1}\rangle$ 是集合 $\{(0,a_0),(1,a_1),\ldots,(n-1,a_{n-1})\}$ 的简写。
- $a[i]$ 表示位置 $i$ 的元素；$a[l\cdots h]$ 表示限制在位置 $l$ 到 $h$ 之间的子序列。
- 长度为 $2$ 的序列写作**有序对（ordered pair）** $(a,b)$；字符序列称为**字符串（string）**，写作 `"c0c1…cn-1"`。

课件第 4 页的判断题，取 $A=\{0,1,2,3\}$，$B=\{a,b,c\}$：

| 关系 | 是函数？ | 是序列？ | 理由 |
| --- | --- | --- | --- |
| $R=\{(0,a),(1,b),(3,a)\}$ | 是 | 否 | 定义域 $\{0,1,3\}$ 缺少 $2$，不是从 $0$ 开始的连续区间 |
| $Z=\{(1,b),(3,a),(2,a),(0,a)\}$ | 是 | 是 | 定义域为 $\{0,1,2,3\}$；集合与书写次序无关，$Z=\langle a,b,a,a\rangle$ |

### 1.3 序列的例子

- 整数序列 $A=\langle2,3,5,7,11,13,17,19,23,29\rangle$：$A[0]=2$，$A[2]=5$，$A[1\cdots4]=\langle3,5,7,11\rangle$。
- 字符序列即字符串：$\langle\texttt{'s'},\texttt{'e'},\texttt{'q'}\rangle\equiv\texttt{"seq"}$。
- 元素为有序对的序列：$\langle(10,\texttt{"ten"}),(1,\texttt{"one"}),(2,\texttt{"two"})\rangle$。
- 嵌套序列（字符串序列的序列）：$\langle\langle\texttt{"a"}\rangle,\langle\texttt{"nested"},\texttt{"sequence"}\rangle\rangle$。
- 函数序列，类型为 $(\mathbb Z\to\mathbb Z)$ 序列：$\langle(\lambda x.\,x^2),(\lambda y.\,y+2),(\lambda x.\,x-4)\rangle$。

## 2 Sequence ADT

课件：[[课件/4 - Sequences.pdf#page=9|p9–36]]

### 2.1 接口总览

**Sequence 抽象数据类型（Sequence ADT）**只规定各操作的类型和语义，不规定底层用数组、树还是链表表示。对值类型 $\alpha$，$\mathbb S_\alpha$ 表示全体 $\alpha$ 序列构成的类型；$\mathbb B=\{\mathrm{true},\mathrm{false}\}$，$\mathbb O=\{\mathrm{less},\mathrm{equal},\mathrm{greater}\}$。

| 类别 | 操作 | 类型 |
| --- | --- | --- |
| 查询 | length | $\mathbb S_\alpha\to\mathbb N$ |
| 查询 | nth | $\mathbb S_\alpha\to\mathbb N\to\alpha$ |
| 查询 | isEmpty / isSingleton | $\mathbb S_\alpha\to\mathbb B$ |
| 构造 | empty | $\mathbb S_\alpha$ |
| 构造 | singleton | $\alpha\to\mathbb S_\alpha$ |
| 构造 | tabulate | $(\mathbb N\to\alpha)\to\mathbb N\to\mathbb S_\alpha$ |
| 逐元素 | map | $(\alpha\to\beta)\to\mathbb S_\alpha\to\mathbb S_\beta$ |
| 逐元素 | filter | $(\alpha\to\mathbb B)\to\mathbb S_\alpha\to\mathbb S_\alpha$ |
| 切分与连接 | subseq | $\mathbb S_\alpha\to\mathbb N\to\mathbb N\to\mathbb S_\alpha$ |
| 切分与连接 | append | $\mathbb S_\alpha\to\mathbb S_\alpha\to\mathbb S_\alpha$ |
| 切分与连接 | flatten | $\mathbb S_{\mathbb S_\alpha}\to\mathbb S_\alpha$ |
| 更新 | update | $\mathbb S_\alpha\to(\mathbb N\times\alpha)\to\mathbb S_\alpha$ |
| 更新 | inject / ninject | $\mathbb S_\alpha\to\mathbb S_{\mathbb N\times\alpha}\to\mathbb S_\alpha$ |
| 分组 | collect | $(\alpha\times\alpha\to\mathbb O)\to\mathbb S_{\alpha\times\beta}\to\mathbb S_{\alpha\times\mathbb S_\beta}$ |
| 聚合 | iterate | $(\alpha\times\beta\to\alpha)\to\alpha\to\mathbb S_\beta\to\alpha$ |
| 聚合 | reduce | $(\alpha\times\alpha\to\alpha)\to\alpha\to\mathbb S_\alpha\to\alpha$ |
| 聚合 | scan | $(\alpha\times\alpha\to\alpha)\to\alpha\to\mathbb S_\alpha\to(\mathbb S_\alpha\times\alpha)$ |

课件第 10 页的接口表没有列出 ninject；第 24 页单独定义了它，类型与 inject 相同。

### 2.2 序列推导式记号

**序列推导式（sequence comprehension）**是 ADT 调用的简写。约定：$i$ 取自然数，$x$ 取序列元素，$e$ 是 SPARC 表达式，$e_n,e_n'$ 的值是自然数，$e_s$ 的值是序列，$p$ 是绑定一个或多个变量的模式。

| 记号 | 等价的 ADT 调用 |
| --- | --- |
| $\lvert e_s\rvert$ | $\operatorname{length}\ e_s$ |
| $e_s[i]$ | $\operatorname{nth}\ e_s\ i$ |
| $\langle\,\rangle$ | $\operatorname{empty}$ |
| $\langle e\rangle$ | $\operatorname{singleton}\ e$ |
| $\langle e:0\le i<e_n\rangle$ | $\operatorname{tabulate}\ (\lambda i.\,e)\ e_n$ |
| $\langle e:p\in e_s\rangle$ | $\operatorname{map}\ (\lambda p.\,e)\ e_s$ |
| $\langle p\in e_s\mid e\rangle$ | $\operatorname{filter}\ (\lambda p.\,e)\ e_s$ |
| $e_s[e_n\cdots e_n']$ | $\operatorname{subseq}\ (e_s,e_n,e_n'-e_n+1)$ |
| $e_s\mathbin{+\!\!+}e_s'$ | $\operatorname{append}\ e_s\ e_s'$ |

另有两种扩展写法：

- 下标可以从任意值开始：$\langle e:e_j\le i<e_n\rangle$。
- map 与 filter 可以同时写：$\langle e:x\in e_s\mid e_f\rangle\equiv\operatorname{map}\ (\lambda x.\,e)\ (\operatorname{filter}\ (\lambda x.\,e_f)\ e_s)$。

### 2.3 长度、下标、空序列与单元素序列

$$
\operatorname{length}(A)=|A|,
\qquad
\operatorname{nth}\ A\ i=
\begin{cases}
v,&(i,v)\in A,\\
\bot,&\text{otherwise}.
\end{cases}
$$

课件第 11 页把 nth 的类型写成 $\mathbb S_\alpha\to\mathbb N\to(\alpha\cup\{\bot\})$：下标越界时结果为 $\bot$，即错误。

$$
\operatorname{empty}=\{\},
\qquad
\operatorname{singleton}(v)=\{(0,v)\},
\qquad
\operatorname{isEmpty}\ a=(|a|=0),
\qquad
\operatorname{isSingleton}\ a=(|a|=1).
$$

### 2.4 Tabulate

给定函数 $f$ 和自然数 $n$，**tabulate** 生成长度为 $n$ 的序列：

$$
\operatorname{tabulate}\ (f:\mathbb N\to\alpha)\ (n:\mathbb N):\mathbb S_\alpha
=\langle f(0),f(1),\ldots,f(n-1)\rangle.
$$

各位置的 $f(i)$ 互不依赖，可以并行计算。

**例（Fibonacci）**：设 $\operatorname{fib}\ i$ 返回第 $i$ 个 Fibonacci 数，则

$$
a=\langle\operatorname{fib}\ i:0\le i<9\rangle\equiv\operatorname{tabulate}\ \operatorname{fib}\ 9
=\langle0,1,1,2,3,5,8,13,21\rangle.
$$

> [!note] 课件示例的长度
> 课件第 14 页给出的结果是 $\langle0,1,1,2,3,5,8,13,21,34\rangle$，共 10 项。按定义，$\operatorname{tabulate}\ \operatorname{fib}\ 9$ 只有 9 项，到 $\operatorname{fib}(8)=21$ 为止；要得到 34 需写 $\operatorname{tabulate}\ \operatorname{fib}\ 10$。

### 2.5 Map 与 Filter

**Map** 把 $f$ 应用到每个元素，返回等长序列，下标保持不变：

$$
\operatorname{map}\ (f:\alpha\to\beta)\ (a:\mathbb S_\alpha):\mathbb S_\beta
=\{(i,f(x)):(i,x)\in a\}
=\langle f(a_0),\ldots,f(a_{n-1})\rangle.
$$

例：$A=\langle9,-1,4,11,13,2\rangle$，则 $\langle x^2:x\in A\rangle\equiv\operatorname{map}\ (\lambda x.\,x^2)\ A=\langle81,1,16,121,169,4\rangle$。

Map 可以用 tabulate 实现，这是 3.2 节“参数化实现”的思路：

$$
\operatorname{map}\ f\ A=\langle f(A[i]):0\le i<|A|\rangle
=\operatorname{tabulate}\ (\lambda i.\,f(\operatorname{nth}\ A\ i))\ (\operatorname{length}\ A).
$$

**Filter** 对每个元素计算布尔函数 $f$，只保留 $f(x)=\mathrm{true}$ 的元素，并保持它们原有的相对次序：

$$
\operatorname{filter}\ (f:\alpha\to\mathbb B)\ (a:\mathbb S_\alpha):\mathbb S_\alpha
=\bigl\{\bigl(|\{(j,y)\in a\mid j<i\land f(y)\}|,\ x\bigr):(i,x)\in a\mid f(x)\bigr\}.
$$

保留下来的元素 $x$ 的新下标，等于它左边被保留的元素个数，所以结果仍是下标连续的序列。

例：$A=\langle9,7,13,4,11,21\rangle$，$\operatorname{filter}\ \operatorname{isPrime}\ A\equiv\langle x\in A\mid\operatorname{isPrime}(x)\rangle=\langle7,13,11\rangle$。

对 Fibonacci 序列 $a=\langle0,1,1,2,3,5,8,13,21,34\rangle$：

$$
\langle x^2:x\in a\rangle=\langle0,1,1,4,9,25,64,169,441,1156\rangle,
\qquad
\langle x:x\in a\mid\operatorname{isPrime}\ x\rangle=\langle2,3,5,13\rangle.
$$

> [!note] 课件示例的遗漏
> 课件第 19 页的两个结果分别漏掉了 $3^2=9$ 和质数 $3$，写成了 $\langle0,1,1,4,25,64,169,441,1156\rangle$ 和 $\langle2,5,13\rangle$。

### 2.6 Subseq、Append 与 Flatten

**Subseq** 取出从位置 $i$ 开始、长度为 $j$ 的连续子序列，并重新从 $0$ 编号；越出 $a$ 的部分不返回：

$$
\operatorname{subseq}\ (a:\mathbb S_\alpha)\ (i:\mathbb N)\ (j:\mathbb N):\mathbb S_\alpha
=\{(k-i,x):(k,x)\in a\mid i\le k<i+j\}.
$$

记号 $a[e_i\cdots e_j]\equiv\operatorname{subseq}\ (a,e_i,e_j-e_i+1)$ 包含两端。

**Append** 把 $b$ 接到 $a$ 后面，$b$ 的下标整体右移 $|a|$，简写为 $a\mathbin{+\!\!+}b$：

$$
\operatorname{append}\ (a:\mathbb S_\alpha)\ (b:\mathbb S_\alpha):\mathbb S_\alpha
=a\cup\{(i+|a|,x):(i,x)\in b\},
\qquad
\langle1,2,3\rangle\mathbin{+\!\!+}\langle4,5\rangle=\langle1,2,3,4,5\rangle.
$$

**Flatten** 是 append 的推广：输入为序列的序列 $a=\langle a_1,a_2,\ldots,a_n\rangle$，按次序连接所有 $a_i$ 的元素：

$$
\operatorname{flatten}\ (a:\mathbb S_{\mathbb S_\alpha}):\mathbb S_\alpha
=\Bigl\{\Bigl(i+\sum_{(k,c)\in a,\ k<j}|c|,\ x\Bigr):(i,x)\in b,\ (j,b)\in a\Bigr\}.
$$

第 $j$ 个内层序列中位置 $i$ 的元素，在结果中的下标为“前面所有内层序列的长度之和 $+\,i$”。例如 $\operatorname{flatten}\langle\langle1,2,3\rangle,\langle4\rangle,\langle5,6\rangle\rangle=\langle1,2,3,4,5,6\rangle$。

### 2.7 Update、Inject 与 Ninject

**Update** 把位置 $i$ 的值换成 $x$；位置越界时返回原序列：

$$
\operatorname{update}\ (a:\mathbb S_\alpha)\ (i:\mathbb N,x:\alpha):\mathbb S_\alpha=
\begin{cases}
\{(j,y):(j,y)\in a\mid j\ne i\}\cup\{(i,x)\},&0\le i<|a|,\\
a,&\text{otherwise}.
\end{cases}
$$

**Inject** 一次更新多个位置：$\operatorname{inject}\ a\ b$ 接收“位置—值”对的序列 $b$，用对应值更新各位置。规则有两条：

1. 位置越界的更新被忽略；
2. 多个更新指向同一位置时，$b$ 中排在最前面的更新生效。

**Ninject（nondeterministic inject）**与 inject 相同，区别只在冲突规则：多个更新指向同一位置时，其中任意一个都可能生效。

**例**：$a=\langle\texttt{'the'},\texttt{'cat'},\texttt{'in'},\texttt{'the'},\texttt{'hat'}\rangle$。

- $\operatorname{update}\ a\ (1,\texttt{'rabbit'})=\langle\texttt{'the'},\texttt{'rabbit'},\texttt{'in'},\texttt{'the'},\texttt{'hat'}\rangle$；
- $\operatorname{inject}\ a\ \langle(4,\texttt{'log'}),(1,\texttt{'dog'}),(6,\texttt{'hog'}),(4,\texttt{'bog'}),(0,\texttt{'a'})\rangle=\langle\texttt{'a'},\texttt{'dog'},\texttt{'in'},\texttt{'the'},\texttt{'log'}\rangle$。

位置 $6$ 越界，$(6,\texttt{'hog'})$ 被忽略；位置 $4$ 有两个更新，排在前面的 $\texttt{'log'}$ 生效。若改用 ninject，位置 $4$ 的结果可能是 $\texttt{'log'}$，也可能是 $\texttt{'bog'}$。

### 2.8 Collect

**Collect** 把键值对序列中同一个键的所有值收集到一起：

$$
\operatorname{collect}:(\mathit{cmp}:\alpha\times\alpha\to\mathbb O)\to(a:\mathbb S_{\alpha\times\beta})\to\mathbb S_{\alpha\times\mathbb S_\beta}.
$$

- $\mathit{cmp}$ 比较类型为 $\alpha$ 的键，返回 less、equal 或 greater；
- $a$ 是键值对序列，结果中每个键出现一次，并配上它的全部值组成的序列；
- 同一键下的值保持它们在原序列中的出现次序。

课件第 25 页的选课名单例子：

$$
\begin{aligned}
\mathit{Data}={}&\langle(\texttt{"jack sprat"},\texttt{"15-210"}),\ (\texttt{"jack sprat"},\texttt{"15-213"}),\\
&(\texttt{"mary contrary"},\texttt{"15-210"}),\ (\texttt{"mary contrary"},\texttt{"15-251"}),\ (\texttt{"mary contrary"},\texttt{"15-213"}),\\
&(\texttt{"peter piper"},\texttt{"15-150"}),\ (\texttt{"peter piper"},\texttt{"15-251"}),\ \ldots\rangle
\\[0.6em]
\operatorname{collect}\ \mathit{cmp}\ \mathit{Data}={}&
\langle(\texttt{"jack sprat"},\langle\texttt{"15-210"},\texttt{"15-213"},\ldots\rangle),\\
&(\texttt{"mary contrary"},\langle\texttt{"15-210"},\texttt{"15-251"},\texttt{"15-213"},\ldots\rangle),\\
&(\texttt{"peter piper"},\langle\texttt{"15-150"},\texttt{"15-251"},\ldots\rangle),\ \ldots\rangle
\end{aligned}
$$

课件没有规定输出中各键的先后次序。补充：第 60 页说明 collect 的主要步骤是按键排序，所以按这种实现，结果中的键按 $\mathit{cmp}$ 有序。

### 2.9 Iterate 与 IteratePrefixes

**Iterate** 从左到右遍历序列，同时维护一个逐步变化的“累计值”（running sum）：

$$
\operatorname{iterate}\ (f:\alpha\times\beta\to\alpha)\ (x:\alpha)\ (a:\mathbb S_\beta):\alpha,
\qquad
\operatorname{iterate}\ f\ x\ a=
\begin{cases}
x,&|a|=0,\\
\operatorname{iterate}\ f\ (f(x,a[0]))\ (a[1\cdots|a|-1]),&\text{otherwise}.
\end{cases}
$$

其中 $f$ 把“当前状态”和“下一个元素”映射为新状态，$x$ 是初始状态。状态类型 $\alpha$ 与元素类型 $\beta$ 可以不同。展开后

$$
\operatorname{iterate}\ f\ x\ \langle a_0,\ldots,a_{n-1}\rangle=f(\cdots f(f(x,a_0),a_1)\cdots,a_{n-1}).
$$

课件第 27 页的例子写作“iterate - 0 ⟨2,5,1,6⟩”，按 iterate f x a 的写法，$f$ 为减法：$\operatorname{iterate}\ (-)\ 0\ \langle2,5,1,6\rangle=(((0-2)-5)-1)-6=-14$，状态依次为 $0,-2,-7,-8,-14$。减法不满足结合律，iterate 对 $f$ 没有这一要求。

**IteratePrefixes** 的参数与 iterate 相同，返回一个二元组：第一项是迭代过程中的全部中间状态（不含处理完最后一个元素后的状态），第二项是最终结果。记 $v_0=x$，$v_{k+1}=f(v_k,a_k)$，则结果为 $(\langle v_0,v_1,\ldots,v_{n-1}\rangle,\ v_n)$。它可以用 iterate 实现：

$$
\operatorname{iteratePrefixes}\ f\ x\ a=
\mathbf{let}\ g\ ((b,s),y)=(b\mathbin{+\!\!+}\langle s\rangle,\ f(s,y))\ \mathbf{in}\ \operatorname{iterate}\ g\ (\langle\,\rangle,x)\ a\ \mathbf{end}.
$$

课件写作 $g\,(b,x)\,y=(b\mathbin{+\!\!+}x,f(x,y))$，其中被追加的 $x$ 应理解为单元素序列 $\langle x\rangle$。例：$\operatorname{iteratePrefixes}\ (-)\ 0\ \langle2,5,1,6\rangle=(\langle0,-2,-7,-8\rangle,-14)$。

### 2.10 用 Iterate 做括号匹配

括号串由文法 $p=\langle\,\rangle\mid p\,p\mid\texttt{'('}\,p\,\texttt{')'}$ 生成时称为**匹配（matched）**。**括号匹配问题（parentheses matching problem）**要求判断给定括号串是否匹配，例如 `(())()` 匹配，`())(()` 不匹配。

用 iterate 从左到右扫描，状态 $\mathrm{Some}(n)$ 表示当前有 $n$ 个未匹配的左括号，$\mathrm{None}$ 表示已出现多余的右括号：

$$
\begin{aligned}
&\mathit{matchParens}\ A=\\
&\quad\mathbf{let}\\
&\qquad\mathit{count}\ (s,c)=\mathbf{case}\ (s,c)\\
&\qquad\quad\mid(\mathrm{None},\_)\Rightarrow\mathrm{None}\\
&\qquad\quad\mid(\mathrm{Some}(n),\texttt{')'})\Rightarrow\mathbf{if}\ (n=0)\ \mathbf{then}\ \mathrm{None}\ \mathbf{else}\ \mathrm{Some}(n-1)\\
&\qquad\quad\mid(\mathrm{Some}(n),\texttt{'('})\Rightarrow\mathrm{Some}(n+1)\\
&\quad\mathbf{in}\\
&\qquad(\operatorname{iterate}\ \mathit{count}\ \mathrm{Some}(0)\ A)=\mathrm{Some}(0)\\
&\quad\mathbf{end}
\end{aligned}
$$

- `(())()`：状态依次为 Some(0)、1、2、1、0、1、0，最终为 Some(0)，匹配。
- `())(()`：状态依次为 Some(0)、1、0，第三个字符 `)` 使状态变为 None，此后一直为 None，不匹配。

补充：count 是常数成本，按第 4 节 iterate 的成本规格，该算法的 Work 与 Span 都是 $O(n)$，因为每一步都依赖上一步的状态。

### 2.11 Reduce

**归约（reduction）**指反复对一组元素应用同一个结合的二元运算，直到只剩一个值。函数 $f:\alpha\times\alpha\to\alpha$ 满足**结合律（associative）**，指对所有 $x,y,z$ 有 $f(f(x,y),z)=f(x,f(y,z))$。

$$
\operatorname{reduce}\ (f:\alpha\times\alpha\to\alpha)\ (\mathit{id}:\alpha)\ (a:\mathbb S_\alpha):\alpha
$$

其中 $f$ 结合，$\mathit{id}$ 是 $f$ 的**左单位元（left identity）**，即对所有 $x$ 有 $f(\mathit{id},x)=x$。reduce 返回序列关于 $f$ 的“和”，语义由平衡二分定义：

$$
\operatorname{reduce}\ f\ \mathit{id}\ a=
\begin{cases}
\mathit{id},&|a|=0,\\
a[0],&|a|=1,\\
f\bigl(\operatorname{reduce}\ f\ \mathit{id}\ (a[0\cdots\lfloor\frac{|a|}{2}\rfloor-1]),\ \operatorname{reduce}\ f\ \mathit{id}\ (a[\lfloor\frac{|a|}{2}\rfloor\cdots|a|-1])\bigr),&\text{otherwise}.
\end{cases}
$$

**Iterate 与 Reduce 的关系**（课件第 33 页）：

- iterate 不能总用 reduce 表示。iterate 可以使用在前缀上算出的中间状态，reduce 拿不到这些状态；iterate 的状态类型 $\alpha$ 与元素类型 $\beta$ 也可以不同。
- 当 $f$ 结合且 $\mathit{id}$ 是左单位元时，$\operatorname{reduce}\ f\ \mathit{id}\ a=\operatorname{iterate}\ f\ \mathit{id}\ a$：左单位元消去最左边的 $\mathit{id}$，结合律允许任意改变加括号的方式。
- $f$ 不结合时，结果依赖 reduce 规定的二分结构。例如 $f(x,y)=x^2+y$，$\mathit{id}=0$，$a=\langle1,2,3\rangle$：iterate 得 $f(f(1,2),3)=f(3,3)=12$，reduce 按二分规格先把 $\langle1,2,3\rangle$ 分成 $\langle1\rangle$ 与 $\langle2,3\rangle$，得 $f(1,f(2,3))=f(1,7)=8$。$0$ 满足 $f(0,y)=y$，是左单位元，但 $f$ 不结合，所以两者结果不同（课后习题 2）。
- reduce 的两个递归调用互不依赖，可以并行求值（实现见 3.2 节），递归树深度为 $\lceil\lg n\rceil$；iterate 是长度为 $n$ 的依赖链。这是课件提问“How could we get parallel computing?”的答案。

**板书例**：$B=\langle1,0,0,1,0,1,1,0\rangle$。$\operatorname{iterate}\ (+)\ 0\ B$ 依次计算 $0+1,\ 1+0,\ 1+0,\ 1+1,\ 2+0,\ 2+1,\ 3+1,\ 4+0$，共 8 步串行，结果为 4。$\operatorname{reduce}\ (+)\ 0\ B$ 的递归树如下，同一层的调用可以同时进行：

```text
                 ⟨1,0,0,1,0,1,1,0⟩ → 4
          ⟨1,0,0,1⟩ → 2             ⟨0,1,1,0⟩ → 2
      ⟨1,0⟩ → 1   ⟨0,1⟩ → 1     ⟨0,1⟩ → 1   ⟨1,0⟩ → 1
      ⟨1⟩  ⟨0⟩    ⟨0⟩  ⟨1⟩      ⟨0⟩  ⟨1⟩    ⟨1⟩  ⟨0⟩
```

$n=2^k$ 时，第 $j$ 层有 $2^j$ 个调用，树深为 $k=\lg n$，共 $n-1$ 次合并。

### 2.12 Scan 与 ScanI

$$
\operatorname{scan}\ (f:\alpha\times\alpha\to\alpha)\ (\mathit{id}:\alpha)\ (a:\mathbb S_\alpha):(\mathbb S_\alpha\times\alpha)
$$

其中 $f$ 结合，$\mathit{id}$ 是 $f$ 的左单位元。scan 计算 $a$ 的所有前缀关于 $f$ 的累计“和”，因此也称**前缀和（prefix sums）**：

$$
\begin{aligned}
\operatorname{scan}\ f\ \mathit{id}\ a&=\bigl(\langle\operatorname{reduce}\ f\ \mathit{id}\ a[0\cdots(i-1)]:0\le i<|a|\rangle,\ \operatorname{reduce}\ f\ \mathit{id}\ a\bigr),\\
\operatorname{scanI}\ f\ \mathit{id}\ a&=\langle\operatorname{reduce}\ f\ \mathit{id}\ a[0\cdots i]:0\le i<|a|\rangle.
\end{aligned}
$$

- scan 是**排他（exclusive）**的：第 $i$ 项只归约 $a[0],\ldots,a[i-1]$，不含 $a[i]$；第二分量是整个序列的归约值。
- scanI 是**包含式（inclusive）**的：第 $i$ 项包含 $a[i]$。
- 例：$\operatorname{scan}\ (+)\ 0\ \langle1,0,0,1,0,1,1,0\rangle=(\langle0,1,1,1,2,2,3,4\rangle,4)$，$\operatorname{scanI}\ (+)\ 0\ \langle1,0,0,1,0,1,1,0\rangle=\langle1,1,1,2,2,3,4,4\rangle$。

上式是规格，不是实现：若真的对每个前缀分别调用 reduce，总 Work 为 $\Theta(n^2)$。高效的收缩实现见 3.2 节。补充：$f$ 结合时，scan 的结果与 iteratePrefixes 相同，但 scan 可以并行计算。

### 2.13 例：Copy Scan

scan 还能沿序列向右传递信息。课件第 35 页要求把序列中最近出现的 SOME 值传到后面的每个位置：

$$
\langle\mathrm{NONE},\mathrm{SOME}(7),\mathrm{NONE},\mathrm{NONE},\mathrm{SOME}(3),\mathrm{NONE}\rangle
\ \longrightarrow\
\langle\mathrm{NONE},\mathrm{NONE},\mathrm{SOME}(7),\mathrm{SOME}(7),\mathrm{SOME}(7),\mathrm{SOME}(3)\rangle.
$$

定义 $\mathit{copy}:\alpha\ \mathrm{option}\times\alpha\ \mathrm{option}\to\alpha\ \mathrm{option}$，右参数是 SOME 时返回右参数，否则返回左参数：

$$
\begin{aligned}
&\mathbf{fun}\ \mathit{copy}(a,b)=\\
&\quad\mathbf{case}\ b\ \mathbf{of}\\
&\qquad\mathrm{SOME}(\_)\Rightarrow b\\
&\qquad\mid\mathrm{NONE}\Rightarrow a
\end{aligned}
$$

**结合律**：对 $\mathit{copy}(\mathit{copy}(x,y),z)$ 与 $\mathit{copy}(x,\mathit{copy}(y,z))$ 按 $z$ 分情况。

- $z=\mathrm{SOME}(\_)$：两边都等于 $z$。
- $z=\mathrm{NONE}$：左边为 $\mathit{copy}(x,y)$；右边 $\mathit{copy}(y,\mathrm{NONE})=y$，也得到 $\mathit{copy}(x,y)$。

**单位元**：$\mathit{copy}(\mathrm{NONE},b)=b$，所以 NONE 是左单位元。于是可以写出 scan 表达式：

$$
\operatorname{scan}\ \mathit{copy}\ \mathrm{NONE}\ a
=(\langle\mathrm{NONE},\mathrm{NONE},\mathrm{SOME}(7),\mathrm{SOME}(7),\mathrm{SOME}(7),\mathrm{SOME}(3)\rangle,\ \mathrm{SOME}(3)).
$$

排他 scan 的第 $i$ 项是 $a[0\cdots i-1]$ 中最靠右的 SOME 值。课后习题 1（求每个元素左边最近的正数）正是这一技巧：先 $b=\langle\mathbf{if}\ x>0\ \mathbf{then}\ \mathrm{SOME}(x)\ \mathbf{else}\ \mathrm{NONE}:x\in a\rangle$，再取 $\operatorname{scan}\ \mathit{copy}\ \mathrm{NONE}\ b$ 的第一分量，NONE 解释为 $-\infty$。对 $\langle1,0,-1,2,3,0,-5,7\rangle$ 得 $\langle-\infty,1,1,1,2,3,3,3\rangle$；map 与 scan 合计 $W=O(n)$，$S=O(\lg n)$。

## 3 数组序列的实现

课件：[[课件/4 - Sequences.pdf#page=38|p38–52]]

### 3.1 原语操作

用数组实现 ADT 时，只需直接实现一小组**原语（primitive functions）**，其余操作都可以由它们组合得到：

- nth、length、subseq；
- tabulate、flatten；
- inject、ninject。

### 3.2 参数化实现

**参数化实现（parametric implementation）**只用原语和其他 ADT 操作写出各函数，不依赖具体表示：

$$
\begin{aligned}
\operatorname{empty}&=\operatorname{tabulate}\ (\lambda i.\,i)\ 0,\\
\operatorname{singleton}\ x&=\operatorname{tabulate}\ (\lambda i.\,x)\ 1,\\
\operatorname{map}\ f\ a&=\operatorname{tabulate}\ (\lambda i.\,f(a[i]))\ |a|,\\
\operatorname{isEmpty}\ a&=(|a|=0),\qquad \operatorname{isSingleton}\ a=(|a|=1).
\end{aligned}
$$

**Append** 有两种写法：

$$
\operatorname{append}\ a\ b=\operatorname{flatten}\ \langle a,b\rangle,
\qquad
\operatorname{append}\ a\ b=\operatorname{tabulate}\ (\operatorname{select}\ (a,b))\ (|a|+|b|),
$$

其中 $\operatorname{select}\ (a,b)=\lambda i.\ \mathbf{if}\ i<|a|\ \mathbf{then}\ a[i]\ \mathbf{else}\ b[i-|a|]$。

**Filter** 先把每个元素“压缩”成单元素序列或空序列，再展平：

$$
\operatorname{deflate}\ f\ x=\mathbf{if}\ (f\ x)\ \mathbf{then}\ \langle x\rangle\ \mathbf{else}\ \langle\,\rangle,
\qquad
\operatorname{filter}\ f\ a=\mathbf{let}\ b=\operatorname{map}\ (\operatorname{deflate}\ f)\ a\ \mathbf{in}\ \operatorname{flatten}\ b\ \mathbf{end}.
$$

课件问“能否用 tabulate 实现”。板书给出的做法是：用 scan 算出每个被选元素在结果中的位置，再用 tabulate 写入。以 $a=\langle3,4,5,8,7,11,12,15\rangle$、$f=\mathrm{isEven}$ 为例：

| 步骤 | 结果 |
| --- | --- |
| 标记 $\langle\mathbf{if}\ f(x)\ \mathbf{then}\ 1\ \mathbf{else}\ 0:x\in a\rangle$ | $\langle0,1,0,1,0,0,1,0\rangle$ |
| $\operatorname{scan}\ (+)\ 0$ | $(\langle0,0,1,1,2,2,2,3\rangle,\ 3)$ |
| 被选元素写到 scan 给出的位置，结果长度为总和 3 | $\langle4,8,12\rangle$ |

4、8、12 的 scan 值分别是 0、1、2，正是它们在结果中的下标。scan 的 $O(\lg n)$ Span 就是第 4 节 filter 成本中“压缩（compaction）”那一项的来源。

**Update** 用 tabulate 复制整个序列，只替换位置 $i$：

$$
\operatorname{update}\ a\ (i,x)=\operatorname{tabulate}\ (\lambda j.\ \mathbf{if}\ i=j\ \mathbf{then}\ x\ \mathbf{else}\ a[j])\ |a|.
$$

课件第 42 页的 else 分支写成 $a[i]$，应为 $a[j]$，否则所有位置都会变成 $a[i]$。

**Iterate** 与 **reduce** 直接按语义递归实现，区别在于 reduce 的两个子调用用 `||` 并行：

$$
\begin{aligned}
&\operatorname{iterate}\ f\ x\ a=\\
&\quad\mathbf{if}\ |a|=0\ \mathbf{then}\ x\\
&\quad\mathbf{else\ if}\ |a|=1\ \mathbf{then}\ f(x,a[0])\\
&\quad\mathbf{else}\ \operatorname{iterate}\ f\ (f(x,a[0]))\ a[1\cdots|a|-1]
\\[0.8em]
&\operatorname{reduce}\ f\ \mathit{id}\ a=\\
&\quad\mathbf{if}\ |a|=0\ \mathbf{then}\ \mathit{id}\\
&\quad\mathbf{else\ if}\ |a|=1\ \mathbf{then}\ a[0]\\
&\quad\mathbf{else\ let}\\
&\qquad\mathit{mid}=\lfloor|a|/2\rfloor\\
&\qquad(b,c)=(a[0\cdots\mathit{mid}-1],\ a[\mathit{mid}\cdots|a|-1])\\
&\qquad(r_b,r_c)=(\operatorname{reduce}\ f\ \mathit{id}\ b)\parallel(\operatorname{reduce}\ f\ \mathit{id}\ c)\\
&\quad\mathbf{in}\ f(r_b,r_c)\ \mathbf{end}
\end{aligned}
$$

**Scan** 用**收缩（contraction）**实现，课件假设 $|a|$ 是 2 的幂：

$$
\begin{aligned}
&\operatorname{scan}\ f\ \mathit{id}\ a=\mathbf{case}\ |a|\\
&\quad\mid 0\Rightarrow(\langle\,\rangle,\mathit{id})\\
&\quad\mid 1\Rightarrow(\langle\mathit{id}\rangle,a[0])\\
&\quad\mid n\Rightarrow\mathbf{let}\ a'=\langle f(a[2i],a[2i+1]):0\le i<n/2\rangle,\ (r,t)=\operatorname{scan}\ f\ \mathit{id}\ a'\\
&\qquad\quad\mathbf{in}\ (\langle p_i:0\le i<n\rangle,t)\ \mathbf{end},
\qquad
p_i=\begin{cases}r[i/2],&i\text{ 为偶数},\\ f(r[\lfloor i/2\rfloor],a[i-1]),&i\text{ 为奇数}.\end{cases}
\end{aligned}
$$

1. **收缩**：相邻两项合并，规模减半；
2. **递归**：对 $a'$ 做 scan，得到每一对之前的前缀 $r$ 和总和 $t$；
3. **展开**：偶数位置 $2k$ 的前缀恰为前 $k$ 对之和 $r[k]$；奇数位置 $2k+1$ 再加上 $a[2k]$。

板书例 $B=\langle1,0,0,1,0,1,1,0\rangle$，$f=+$，$\mathit{id}=0$：

| 层 | 输入 | 收缩得 $a'$ | 递归返回 $(r,t)$ | 展开结果 |
| --- | --- | --- | --- | --- |
| 1 | $\langle1,0,0,1,0,1,1,0\rangle$ | $\langle1,1,1,1\rangle$ | $(\langle0,1,2,3\rangle,4)$ | $\langle0,1,1,1,2,2,3,4\rangle$ |
| 2 | $\langle1,1,1,1\rangle$ | $\langle2,2\rangle$ | $(\langle0,2\rangle,4)$ | $\langle0,1,2,3\rangle$ |
| 3 | $\langle2,2\rangle$ | $\langle4\rangle$ | $(\langle0\rangle,4)$ | $\langle0,2\rangle$ |
| 4 | $\langle4\rangle$ | 基本情形 | — | $(\langle0\rangle,4)$ |

最终 $\operatorname{scan}\ (+)\ 0\ B=(\langle0,1,1,1,2,2,3,4\rangle,4)$。补充：$f$ 为常数成本时，收缩和展开都是一次 tabulate，故 $W(n)=W(n/2)+O(n)=O(n)$，$S(n)=S(n/2)+O(1)=O(\lg n)$，与第 4 节 scan 的成本规格一致。

### 3.3 原语的实现

**表示**：数组序列是底层数组的一个连续**切片（slice）** $\langle a_{i+0},\ldots,a_{i+n-1}\rangle$，只需保存底层数组、起点 $i$ 和长度 $n$。多个序列可以共享同一个底层数组。

**良性副作用（benign effects）**：实现原语时谨慎地使用了副作用（写内存），但这些副作用对使用者不可见，ADT 仍是纯函数式的，因此可以安全并行。

| 原语 | 做法 | Work / Span |
| --- | --- | --- |
| nth | 按“起点 + 下标”直接访问底层数组 | $O(1)$ / $O(1)$ |
| length | 由切片边界做简单算术 | $O(1)$ / $O(1)$ |
| subseq | 只计算新切片的边界，不复制边界内的元素 | $O(1)$ / $O(1)$ |
| tabulate | 分配长度为 $n$ 的新数组，各位置并行计算 $f(i)$ 并写入 | $1+\sum_i W(f(i))$ / $1+\max_i S(f(i))$ |

补充（课件问 subseq “How?”）：切片 $(A,s,n)$ 上的 $\operatorname{subseq}(i,j)$ 返回 $(A,\ s+i,\ \max(0,\min(j,n-i)))$，越界部分被截掉。

**Flatten**：输入 $a$ 是序列的序列，记 $\|a\|=\sum_{i=0}^{|a|-1}|a[i]|$。

1. 把 $a$ 的每个元素映射为其长度，得到 $\ell$；
2. 计算 $\operatorname{scan}\ (+)\ 0\ \ell$，得到每个 $a[i]$ 在结果中的起始位置，第二分量是结果总长；
3. 分配能容纳全部元素的数组，把各 $a[i]$ 并行写入对应区段。

$W=O(|a|+\|a\|)$，$S=O(\lg|a|)$。Span 来自第 2 步的 scan，第 3 步各元素的写入互不冲突，Span 为 $O(1)$。板书例：$a=\langle\langle0\rangle,\langle1,0\rangle,\langle1,1,0\rangle,\langle0\rangle\rangle$，$\ell=\langle1,2,3,1\rangle$，$\operatorname{scan}\ (+)\ 0\ \ell=(\langle0,1,3,6\rangle,7)$，结果为长度 7 的 $\langle0,1,0,1,1,0,0\rangle$。

**Inject**：$a$ 长度为 $n$，$b$ 含 $m$ 个更新。$W=O(|a|+|b|)$，$S=O(\lg(\operatorname{degree}(b)))$，其中更新序列的**度（degree）**是指向同一位置的更新数的最大值。

1. 由 $a$ 建新数组 $aa$，$aa[i]=(a[i],|a|)$，第二分量记录“当前生效更新的序号”；
2. 把 $b$ 中所有更新并行写入 $aa$；
3. 位于 $b$ 中位置 $k$ 的更新 $(j,v)$ 执行一次原子更新：

$$
\begin{aligned}
&\mathit{atomicWrite}\ \mathit{aa}\ b\ k=\\
&\quad\mathbf{atomically\ do:}\\
&\qquad(j,v)\leftarrow b[k]\\
&\qquad(w,i)\leftarrow\mathit{aa}[j]\\
&\qquad\mathbf{if}\ k<i\ \mathbf{then}\ \mathit{aa}[j]\leftarrow(v,k)
\end{aligned}
$$

4. 全部更新完成后，取 $aa$ 中每个元素的值分量，得到结果。

序号小者才能覆盖，所以在多个冲突更新中，$b$ 里最靠左的那个最终生效，其余更新要么没发生，要么被覆盖。

> [!note] 补充：实现细节
> - 初始序号必须大于所有更新序号 $k\in\{0,\ldots,|b|-1\}$。课件取 $|a|$，只在 $|b|\le|a|$ 时成立；取 $|b|$ 或 $+\infty$ 总是安全的。
> - 规格要求忽略越界更新，所以 atomicWrite 前还要检查 $0\le j<|a|$。
> - 课件只给出 $O(\lg d)$ Span 的结论。直观理解：同一位置最多有 $d$ 个更新竞争，按树形两两比较序号选出最小者需要 $O(\lg d)$ 轮。

**Ninject**：复制 $a$，再让每个更新独立、并行地对副本做一次原子写，冲突时谁最后写入都可以。若每次原子写为常数成本，则 $W=O(|a|+|b|)$，$S=O(1)$。

## 4 成本规格

课件：[[课件/4 - Sequences.pdf#page=54|p54–77]]

### 4.1 成本规格的支配与选择

课件比较基于数组、树和链表的三类序列实现。

- **支配（domination）**：若对每一个函数，成本规格 $A$ 的渐近成本都不高于规格 $B$，则称 $A$ 支配 $B$。
- **选择**：为同一 ADT 选择成本规格时通常要权衡，某些函数在一种规格下更便宜，另一些函数在另一种规格下更便宜。下面三类规格互不支配（对比见 4.7 节）。

### 4.2 数组序列

| 操作 | Work | Span |
| --- | --- | --- |
| length a、nth a i | $1$ | $1$ |
| singleton x、empty | $1$ | $1$ |
| isSingleton x、isEmpty x | $1$ | $1$ |
| tabulate f n | $1+\sum_{i=0}^{n-1}W(f(i))$ | $1+\max_{i}S(f(i))$ |
| map f a | $1+\sum_{x\in a}W(f(x))$ | $1+\max_{x\in a}S(f(x))$ |
| filter f a | $1+\sum_{x\in a}W(f(x))$ | $\lg\lvert a\rvert+\max_{x\in a}S(f(x))$ |
| subseq a (i, j) | $1$ | $1$ |
| append a b | $1+\lvert a\rvert+\lvert b\rvert$ | $1$ |
| flatten a | $1+\lvert a\rvert+\sum_{x\in a}\lvert x\rvert$ | $1+\lg\lvert a\rvert$ |
| update a (i, x) | $1+\lvert a\rvert$ | $1$ |
| inject a b | $1+\lvert a\rvert+\lvert b\rvert$ | $\lg(\operatorname{degree}(b))$ |
| ninject a b | $1+\lvert a\rvert+\lvert b\rvert$ | $1$ |
| collect f a | $1+W(f)\cdot\lvert a\rvert\lg\lvert a\rvert$ | $1+S(f)\cdot\lg^2\lvert a\rvert$ |

课件把 tabulate 求和、求最大值的上限写成 $n$；$f$ 只在 $0,\ldots,n-1$ 处求值，两者渐近相同。

- **tabulate、map**：Work 是各位置应用 $f$ 的 Work 之和，再加上 tabulate/map 本身的单位成本；Span 是各位置 Span 的最大值加 1。不同位置之间没有依赖，所以 $f$ 可以并行应用。
- **filter**：Work 同 map；Span 多出一项对数，用于**压缩（compaction）**，即把选中的元素连续地放进结果数组。做法见 3.2 节：用 scan 求出每个选中元素的目标位置。
- **append**：Work 与两个输入的长度成正比，Span 为常数。补充：用 $\operatorname{tabulate}\ (\operatorname{select}\ (a,b))\ (|a|+|b|)$ 实现时，每个输出位置只做一次常数成本的选择。
- **flatten**：append 的推广，Work 与被展平序列的总长度成正比，Span 关于被展平序列的个数是对数级的，做法见 3.3 节。
- **update、inject、ninject**：Work 与输入序列的长度成正比，因为接口是纯函数式的，必须复制输入序列，不允许修改旧副本。update 与 ninject 的 Span 为常数；inject 需要 $O(\lg(\operatorname{degree}(b)))$ Span。
- **collect**：主要成本是按键对序列排序，所以 collect 的 Work 与 Span 由以 $f$ 为比较函数的比较排序决定。补充：若用 Work 为 $O(n\lg n)$、Span 为 $O(\lg^2 n)$ 的并行归并排序，就得到表中的界；排序后相同的键相邻，再用 scan、filter 划分各组只需 $O(n)$ Work、$O(\lg n)$ Span。排序是稳定的，所以同一键下的值保持原有次序。

### 4.3 聚合操作的成本

聚合操作中 $f$ 的参数是计算过程中产生的中间值，所以成本不能只看输入长度。记 $\mathcal T(\operatorname{iterate}\ f\ x\ a)$ 为按 2.9 节规格求值时，对 $f(\cdot,\cdot)$ 的全部调用及其参数构成的集合；$\mathcal T(\operatorname{reduce}\ f\ x\ a)$ 按 2.11 节的二分规格定义。表中 $\mathcal T(-)$ 指对应操作的调用集合。

| 操作 | Work | Span |
| --- | --- | --- |
| iterate f x a | $1+\sum_{f(y,z)\in\mathcal T(-)}W(f(y,z))$ | $1+\sum_{f(y,z)\in\mathcal T(-)}S(f(y,z))$ |
| reduce f x a | $1+\sum_{f(y,z)\in\mathcal T(-)}W(f(y,z))$ | $\lg\lvert a\rvert\cdot\max_{f(y,z)\in\mathcal T(-)}S(f(y,z))$ |
| scan f x a | $\lvert a\rvert$ | $\lg\lvert a\rvert$ |

课件的正式写法为

$$
\begin{aligned}
W(\operatorname{iterate}\ f\ x\ a)&=O\Bigl(1+\textstyle\sum_{f(y,z)\in\mathcal T(\operatorname{iterate}\ f\ x\ a)}W(f(y,z))\Bigr),&
S(\operatorname{iterate}\ f\ x\ a)&=O\Bigl(1+\textstyle\sum_{f(y,z)\in\mathcal T(\operatorname{iterate}\ f\ x\ a)}S(f(y,z))\Bigr),\\
W(\operatorname{reduce}\ f\ x\ a)&=O\Bigl(1+\textstyle\sum_{f(y,z)\in\mathcal T(\operatorname{reduce}\ f\ x\ a)}W(f(y,z))\Bigr),&
S(\operatorname{reduce}\ f\ x\ a)&=O\Bigl(\lg|a|\cdot\textstyle\max_{f(y,z)\in\mathcal T(\operatorname{reduce}\ f\ x\ a)}S(f(y,z))\Bigr).
\end{aligned}
$$

- **iterate**：每次调用的参数依赖上一次调用的结果，调用形成一条链，所以 Span 也要求和。
- **reduce**：$\lg|a|$ 项表示 reduce 规格中的递归树深度至多为 $O(\lg|a|)$；树中每个节点的 Span 至多为 $\max S(f(y,z))$，所以任一根到叶路径的 Span 至多为 $O(\lg|a|\cdot\max S(f(y,z)))$。
- **scan**：课件只在 $f(\cdot,\cdot)$ 总是 $O(1)$ Work、Span 的假设下给出成本，对数组序列和树序列都有 $W=O(|a|)$，$S=O(\lg|a|)$。补充：此时 3.2 节的收缩实现满足 $W(n)=W(n/2)+O(n)$、$S(n)=S(n/2)+O(1)$；$f$ 的成本随参数变化时，收缩过程中各次调用的参数不同于 reduce 的调用集合，一般公式较复杂。

### 4.4 例：用 iterate 排序

$$
\operatorname{iterSort}\ a=\operatorname{iterate}\ \operatorname{mergeOne}\ \langle\,\rangle\ a,
$$

其中 $\operatorname{mergeOne}$ 把已排好序的序列与一个新元素归并。各次归并逐个加入元素，彼此之间没有并行性，但每次 mergeOne 内部可以并行。第 $i$ 步把长度为 $i$ 的有序序列与一个元素归并，Work 为 $c(1+i)$，Span 为 $c\lg(1+i)$：

$$
W(\operatorname{iterSort}\ a)\le\sum_{i=1}^{n-1}c\,(1+i)=O(n^2),
\qquad
S(\operatorname{iterSort}\ a)\le\sum_{i=1}^{n-1}c\lg(1+i)=O(n\lg n).
$$

补充：

- 课件问这是数组序列还是树序列。上面的每步成本对应数组序列上的归并，每步都要写出长度为 $i+1$ 的新序列。若用树序列，插入一个元素只需修改一条对数长度的路径，Work 远小于 $O(n^2)$；但相邻两步仍有串行依赖，Span 至少与 $n$ 成正比。
- 对比 $\operatorname{reduce}\ \operatorname{merge}\ \langle\,\rangle\ \langle\langle x\rangle:x\in a\rangle$（归并排序）：调用集合中，自底向上第 $k$ 层有 $n/2^k$ 次长度约 $2^k$ 的归并，每层 Work 为 $O(n)$，共 $\lg n$ 层，$W=O(n\lg n)$；按 reduce 的 Span 公式，$S=O(\lg n\cdot\lg n)=O(\lg^2 n)$。同一个 $f$，调用集合的结构决定了总成本。

### 4.5 树序列

树序列规格描述一类用**平衡树**表示序列的实现。

| 操作 | Work | Span |
| --- | --- | --- |
| length a、singleton x | $1$ | $1$ |
| isSingleton x、isEmpty x | $1$ | $1$ |
| nth a i | $\lg\lvert a\rvert$ | $\lg\lvert a\rvert$ |
| tabulate f n | $1+\sum_{i}W(f(i))$ | $1+\lg n+\max_{i}S(f(i))$ |
| map f a | $1+\sum_{x\in a}W(f(x))$ | $1+\lg\lvert a\rvert+\max_{x\in a}S(f(x))$ |
| filter f a | $1+\sum_{x\in a}W(f(x))$ | $1+\lg\lvert a\rvert+\max_{x\in a}S(f(x))$ |
| subseq(a, i, j) | $1+\lg\lvert a\rvert$ | $1+\lg\lvert a\rvert$ |
| append a b | $1+\lvert\lg(\lvert a\rvert/\lvert b\rvert)\rvert$ | $1+\lvert\lg(\lvert a\rvert/\lvert b\rvert)\rvert$ |
| flatten a | $1+\lvert a\rvert\lg\bigl(\sum_{x\in a}\lvert x\rvert\bigr)$ | $1+\lg\bigl(\lvert a\rvert+\sum_{x\in a}\lvert x\rvert\bigr)$ |
| inject a b、ninject a b | $1+(\lvert a\rvert+\lvert b\rvert)\lg\lvert a\rvert$ | $1+\lg(\lvert a\rvert+\lvert b\rvert)$ |
| collect f a | $1+W(f)\cdot\lvert a\rvert\lg\lvert a\rvert$ | $1+S(f)\cdot\lg^2\lvert a\rvert$ |
| iterate f x a | $1+\sum_{f(y,z)\in\mathcal T(-)}W(f(y,z))$ | $1+\sum_{f(y,z)\in\mathcal T(-)}S(f(y,z))$ |
| reduce f x a | $1+\sum_{f(y,z)\in\mathcal T(-)}W(f(y,z))$ | $\lg\lvert a\rvert\cdot\max_{f(y,z)\in\mathcal T(-)}S(f(y,z))$ |
| scan f x a | $\lvert a\rvert$ | $\lg\lvert a\rvert$ |

单点 update 的成本在第 97 页给出，为 $\Theta(\lg|a|)$ Work，见 6.1 节。

补充（课件在多处标注“How to realize?”“why?”）：

- **length**：每个节点保存子树大小，根节点的大小就是长度。
- **nth**：从根出发，比较 $i$ 与左子树大小，只进入包含位置 $i$ 的一侧，经过的节点数为树高 $O(\lg|a|)$。
- **tabulate**：把下标区间对半分，两半并行建子树再合成。树高为 $\lg n$，所以 Span 多出 $\lg n$；树只有 $O(n)$ 个节点，所以 Work 不多出 $\lg$ 项（课件旁注“+log|A|?”问的正是这一点）。map 与之类似，对左右子树并行递归，深度为 $\lg|a|$。
- **subseq**：沿至多两条根到叶的路径把树切开，成本为 $O(\lg|a|)$。
- **append**：连接两棵平衡树的成本与两树高度差成正比，即 $|\lg|a|-\lg|b||=|\lg(|a|/|b|)|$。两树大小接近时为常数；一棵长 $n$、另一棵长 $1$ 时为 $O(\lg n)$。

### 4.6 链表序列

链表序列用（单向）链表表示序列。访问位置 $i$ 要从表头走到 $i$，Work 与 Span 都是 $O(i)$，所以基于链表的实现几乎不暴露并行性。它的主要优势是能快速取得**表头（head）**和**表尾（tail）**：head 是第一个元素，tail 是从第二个元素开始的后缀。

| 操作 | Work | Span |
| --- | --- | --- |
| length a、singleton x、isSingleton x、isEmpty x | $1$ | $1$ |
| nth a i | $i$ | $i$ |
| tabulate f n | $1+\sum_{i}W(f(i))$ | $1+\sum_{i}S(f(i))$ |
| map f a | $1+\sum_{x\in a}W(f(x))$ | $1+\sum_{x\in a}S(f(x))$ |
| filter f a | $1+\sum_{x\in a}W(f(x))$ | $1+\sum_{x\in a}S(f(x))$ |
| subseq a (i, j) | $1+i$ | $1+i$ |
| append a b | $1+\lvert a\rvert$ | $1+\lvert a\rvert$ |
| flatten a | $1+\lvert a\rvert+\sum_{x\in a}\lvert x\rvert$ | $1+\lvert a\rvert+\sum_{x\in a}\lvert x\rvert$ |
| update a (i, x) | $1+\lvert a\rvert$ | $1+\lvert a\rvert$ |
| inject a b | $1+\lvert a\rvert+\lvert b\rvert$ | $1+\lvert a\rvert+\lvert b\rvert$ |
| collect f a | $1+W(f)\cdot\lvert a\rvert\lg\lvert a\rvert$ | $1+S(f)\cdot\lvert a\rvert\lg\lvert a\rvert$ |
| iterate f x a、reduce f x a | $1+\sum_{f(y,z)\in\mathcal T(-)}W(f(y,z))$ | $1+\sum_{f(y,z)\in\mathcal T(-)}S(f(y,z))$ |
| scan f a | $\lvert a\rvert$ | $\lvert a\rvert$ |

与数组、树相比，链表上 tabulate、map、filter、reduce 的 Span 都由“取最大值”变成“求和”。

补充（课件问“How to realize?”“Can get better answer?”）：

- length 为常数：随链表保存长度。
- subseq：走 $i$ 步到起点，与原链表共享后缀，只记录新长度。
- append：复制 $a$ 的各个节点，让最后一个节点指向 $b$，$b$ 被共享不复制，所以成本只与 $|a|$ 有关。
- flatten 的一种改进：最后一个内层链表可以直接共享，只需复制其余内层链表。
- update：复制位置 $i$ 之前的前缀，共享其余部分，成本至多为 $|a|$。

### 4.7 三种规格的对比

补充：取 $f$ 为常数成本，$n=|a|$，$m=|b|$，由上面三张表整理（格式为 Work / Span）：

| 操作 | 数组序列 | 树序列 | 链表序列 |
| --- | --- | --- | --- |
| nth a i | $O(1)$ / $O(1)$ | $O(\lg n)$ / $O(\lg n)$ | $O(i)$ / $O(i)$ |
| subseq | $O(1)$ / $O(1)$ | $O(\lg n)$ / $O(\lg n)$ | $O(i)$ / $O(i)$ |
| tabulate、map | $O(n)$ / $O(1)$ | $O(n)$ / $O(\lg n)$ | $O(n)$ / $O(n)$ |
| filter | $O(n)$ / $O(\lg n)$ | $O(n)$ / $O(\lg n)$ | $O(n)$ / $O(n)$ |
| append a b | $O(n+m)$ / $O(1)$ | $O(1+\lvert\lg(n/m)\rvert)$ / 同左 | $O(n)$ / $O(n)$ |
| update | $O(n)$ / $O(1)$ | $\Theta(\lg n)$ / $O(\lg n)$ | $O(n)$ / $O(n)$ |
| reduce、scan | $O(n)$ / $O(\lg n)$ | $O(n)$ / $O(\lg n)$ | $O(n)$ / $O(n)$ |

- **数组**：随机访问和批量并行操作最便宜，但持久化 update 必须复制整个数组。
- **树**：nth 变成对数级，换来廉价的 append、subseq 和单点 update。
- **链表**：几乎没有并行性，适合只访问 head、tail 且本身就是顺序执行的算法。

## 5 序列算法例子

课件：[[课件/4 - Sequences.pdf#page=79|p79–93]]

### 5.1 二维点与三维点

**问题（Points in 2D）**：生成坐标为自然数、满足 $0\le x<n$、$1\le y<n$ 的全部点 $(x,y)$。例如 $n=3$ 时结果为 $\langle(0,1),(0,2),(1,1),(1,2),(2,1),(2,2)\rangle$。

$$
\begin{aligned}
\operatorname{points2D}\ n
&=\langle(x,y):0\le x<n,\ 1\le y<n\rangle\\
&=\operatorname{flatten}\ \bigl\langle\langle(x,y):1\le y<n\rangle:0\le x<n\bigr\rangle\\
&=\operatorname{flatten}\ \bigl(\operatorname{tabulate}\ (\lambda x.\ \operatorname{tabulate}\ (\lambda y.\ (x,y+1))\ (n-1))\ n\bigr).
\end{aligned}
$$

多变量推导式隐含一次 flatten，写在前面的变量是外层。课件第 80 页的第一种写法先列出 $y$ 的范围，但展开式和示例输出都以 $x$ 为外层。成本分析（课后习题 4）：外层 tabulate 的 $n$ 次调用并行，每次内层 tabulate 为 $\Theta(n)$ Work、$O(1)$ Span；flatten 处理 $n$ 个序列共 $n(n-1)$ 个点，为 $\Theta(n^2)$ Work、$O(\lg n)$ Span。所以 $W=\Theta(n^2)$，$S=O(\lg n)$；输出本身有 $\Theta(n^2)$ 个点，Work 已是最优。

**问题（Points in 3D）**：生成满足 $0\le x\le n-1$、$1\le y\le n$、$2\le z\le n+1$ 的全部自然数点 $(x,y,z)$。

$$
\begin{aligned}
\operatorname{points3D}\ n
&=\langle(x,y,z):0\le x\le n-1,\ 1\le y\le n,\ 2\le z\le n+1\rangle\\
&=\operatorname{flatten}\ \bigl\langle\operatorname{flatten}\ \bigl\langle\langle(x,y,z):2\le z\le n+1\rangle:1\le y\le n\bigr\rangle:0\le x\le n-1\bigr\rangle.
\end{aligned}
$$

补充（课件问“How to use lambda?”）：仿照二维情形，把下标平移后用 tabulate 写出：

$$
\operatorname{points3D}\ n=\operatorname{flatten}\ \Bigl(\operatorname{tabulate}\ \bigl(\lambda x.\ \operatorname{flatten}\ (\operatorname{tabulate}\ (\lambda y.\ \operatorname{tabulate}\ (\lambda z.\ (x,y+1,z+2))\ n)\ n)\bigr)\ n\Bigr).
$$

结果有 $n^3$ 个点，在数组序列上 $W=\Theta(n^3)$；两层 flatten 各贡献 $O(\lg n)$ Span，所以 $S=O(\lg n)$。

### 5.2 笛卡尔积

**问题**：返回两个序列的笛卡尔积。例如 $a=\langle1,2\rangle$，$b=\langle3.0,4.0,5.0\rangle$ 时，

$$
a\times b=\langle(1,3.0),(1,4.0),(1,5.0),(2,3.0),(2,4.0),(2,5.0)\rangle.
$$

$$
\operatorname{CartesianProduct}\ (a,b)=\langle(x,y):x\in a,\ y\in b\rangle
=\operatorname{flatten}\ \bigl(\operatorname{map}\ (\lambda x.\ \operatorname{map}\ (\lambda y.\ (x,y))\ b)\ a\bigr).
$$

补充：在数组序列上 $W=\Theta(|a|+|a||b|)$，$S=O(\lg|a|)$。同类的课后习题（所有连续子序列、偶数与元音配对）见 7.2 节第 5–7 题。

### 5.3 质数问题：暴力解法

**质数问题（primes problem）**：给定整数 $n$，求不超过 $n$（含 $n$）的全部质数。

若 $n$ 不是质数，它必有一个不超过 $\lceil\sqrt n\rceil$ 的因子。补充证明（课件问“why?”）：合数可写成 $n=uv$，$2\le u\le v$，于是 $u^2\le uv=n$，$u\le\sqrt n$；$u$ 是整数，所以 $u\le\lfloor\sqrt n\rfloor$。因此只需试除到 $\lfloor\sqrt n\rfloor$：

$$
\begin{aligned}
&\mathit{isPrime}\ n=\\
&\quad\mathbf{let}\\
&\qquad\mathit{all}=\langle n\bmod i:1\le i\le\lfloor\sqrt n\rfloor\rangle\\
&\qquad\mathit{divisors}=\langle x:x\in\mathit{all}\mid x=0\rangle\\
&\quad\mathbf{in}\\
&\qquad|\mathit{divisors}|=1\\
&\quad\mathbf{end}
\\[0.8em]
&\mathit{primesBF}\ n=\\
&\quad\mathbf{let}\\
&\qquad\mathit{all}=\langle i:1<i<n\rangle\\
&\qquad\mathit{primes}=\langle x:x\in\mathit{all}\mid\mathit{isPrime}(x)\rangle\\
&\quad\mathbf{in}\\
&\qquad\mathit{primes}\\
&\quad\mathbf{end}
\end{aligned}
$$

$i=1$ 总能整除 $n$，所以“恰有一个余数为 0”表示 $n$ 在 $2,\ldots,\lfloor\sqrt n\rfloor$ 中没有因子，即 $n$ 是质数。补充：$n=1$ 时 isPrime 也返回 true，但 primesBF 只对 $i\ge2$ 调用它。

**isPrime 的成本**：每个 $n\bmod i$ 是常数 Work。

$$
W_{\mathrm{isPrime}}(n)=O\Bigl(1+\sum_{i=1}^{\lfloor\sqrt n\rfloor}O(1)\Bigr)=O(\sqrt n),
\qquad
S_{\mathrm{isPrime}}(n)=O\Bigl(\lg\sqrt n+\max_{i=1}^{\lfloor\sqrt n\rfloor}O(1)\Bigr)=O(\lg n).
$$

$\lg\sqrt n$ 是对长度为 $\sqrt n$ 的序列做 filter 时压缩步骤的 Span。

**primesBF 的成本**：

$$
\begin{aligned}
W_{\mathrm{primesBF}}(n)&=O\Bigl(\sum_{i=2}^{n-1}\bigl(1+W_{\mathrm{isPrime}}(i)\bigr)\Bigr)=O\Bigl(\sum_{i=2}^{n-1}(1+\sqrt i)\Bigr)=O(n^{3/2}),\\
S_{\mathrm{primesBF}}(n)&=O\Bigl(\lg n+\max_{i=2}^{n}S_{\mathrm{isPrime}}(i)\Bigr)=O\Bigl(\lg n+\max_{i=2}^{n}\lg i\Bigr)=O(\lg n).
\end{aligned}
$$

补充：$\sum_{i<n}\sqrt i\le n\sqrt n$；filter 的 Span 是对数级的压缩，再加上各次谓词调用 Span 的最大值。

**并行度**：$P(n)=W(n)/S(n)=n^{3/2}/\lg n$，并行度很高。

**浪费在哪里**：Work 远超必要。每个数都独立试除，同一个除法关系被大量重复检查。下一节的筛法改为直接生成合数。

> [!note] 范围与题意
> 题目要求“含 $n$”，但 primesBF 取 $1<i<n$，下一节的 primeSieve 只用下标 $0,\ldots,n-1$，二者都不检查 $n$ 本身。若要包含 $n$，应改为 $1<i\le n$，并把筛数组长度改为 $n+1$。

### 5.4 质数筛 primeSieve

先并行生成所有合数，再把它们在布尔数组中标记为 false：

$$
\begin{aligned}
&\mathit{primeSieve}\ n=\\
&\quad\mathbf{let}\\
&\qquad(\ast\ \text{Composite numbers.}\ \ast)\\
&\qquad\mathit{cs}=\langle i\ast j:2\le i\le\lfloor\sqrt n\rfloor,\ 2\le j\le n/i\rangle\\
&\qquad\mathit{sieve}=\langle(x,\mathrm{false}):x\in\mathit{cs}\rangle\\
&\qquad\mathit{all}=\langle\mathrm{true}:0\le i<n\rangle\\
&\qquad\mathit{isPrime}=\operatorname{ninject}\ \mathit{all}\ \mathit{sieve}\\
&\qquad\mathit{primes}=\langle i:2\le i<n\mid\mathit{isPrime}[i]=\mathrm{true}\rangle\\
&\quad\mathbf{in}\\
&\qquad\mathit{primes}\\
&\quad\mathbf{end}
\end{aligned}
$$

**例：$n=12$**。$\lfloor\sqrt{12}\rfloor=3$。

- $i=2$，$j=2,\ldots,6$：生成 $4,6,8,10,12$；
- $i=3$，$j=2,3,4$：生成 $6,9,12$。

$cs=\langle4,6,8,10,12,6,9,12\rangle$。all 的下标为 $0,\ldots,11$，所以 $(12,\mathrm{false})$ 越界被忽略；位置 6 被写两次。结果 primes $=\langle2,3,5,7,11\rangle$。

**为什么可以用 ninject**（课件问“Why?”）：all 初始全为 true，sieve 只写 false。多个更新指向同一位置时写入的都是 false，无论哪一个生效结果都相同，因此可以用 Span 为 $O(1)$ 的 ninject 代替 Span 为 $O(\lg(\operatorname{degree}))$ 的 inject。

**成本**（课件第 91–92 页）：设生成的合数个数为 $m$。

| 步骤 | Work | Span |
| --- | --- | --- |
| cs、sieve | $O(m)$ | $O(\lg m)$ |
| all | $O(n)$ | $O(1)$ |
| ninject | 与 sieve 的长度 $m$ 成正比 | $O(1)$ |
| primes（filter） | $O(n)$ | $O(\lg n)$ |

补充：ninject 还要复制长度为 $n$ 的 all，严格写是 $O(n+m)$；仅 $i=2$ 就生成约 $n/2$ 个数，所以仍是 $O(m)$。cs 是二重推导式，其 Span 来自隐含的 flatten。

合数个数的估计（课件第 92 页）：

$$
m=\sum_{i=2}^{\lfloor\sqrt n\rfloor}\Bigl\lceil\frac ni\Bigr\rceil
\le(n+1)\sum_{i=2}^{\lfloor\sqrt n\rfloor}\frac1i
\le(n+1)H(\lfloor\sqrt n\rfloor)
\le(n+2)\ln n^{1/2}
=\frac{n+2}{2}\ln n.
$$

> [!note] 关于这串不等式
> 中间两步并不总成立：例如 $n=10$、$i=3$ 时 $\lceil n/i\rceil=4>(n+1)/i$；调和数 $H(k)=\ln k+\gamma+o(1)$ 也大于 $\ln k$。结论 $m=O(n\lg n)$ 是对的，更直接的写法是：对固定的 $i$，$j$ 取 $2,\ldots,\lfloor n/i\rfloor$，共 $\lfloor n/i\rfloor-1\le n/i$ 个；而 $\sum_{i=2}^{k}1/i\le\int_1^k\frac{dx}{x}=\ln k$，所以
> $$m\le n\sum_{i=2}^{\lfloor\sqrt n\rfloor}\frac1i\le n\ln\sqrt n=\frac n2\ln n.$$

**总成本**：$W=O(n+m)=O(n\lg n)$，$S=O(\lg n)$。与暴力解法的 $O(n^{3/2})$ Work 相比显著降低，Span 仍为对数级。

### 5.5 进一步改进：只用质数生成倍数

**primeSieve 还有浪费吗**（课件第 93 页）：$i$ 不是质数时，不必使用它的倍数，因为这些倍数已经是 $i$ 的某个质因子的倍数。课件以 $n=12$ 为例，此时 $i$ 只取 2、3，能看到同一合数被重复生成（6 与 12 各两次）。合数 $i$ 的浪费要在更大的 $n$ 上才出现：例如 $n=20$ 时，$i=4$ 生成的 $8,12,16,20$ 都已由 $i=2$ 生成。$i$ 只需取到 $\sqrt n$ 的理由见 5.3 节（课后习题 8）。

课件给出的递归版本（这一版的范围包含 $n$）：

$$
\begin{aligned}
&\mathbf{function}\ \mathit{primes}(n)=\\
&\quad\mathbf{if}\ (n<2)\ \mathbf{then}\ \langle\,\rangle\\
&\quad\mathbf{else\ let}\\
&\qquad\mathbf{val}\ P=\mathit{primes}(\lceil\sqrt n\rceil)\\
&\qquad\mathbf{val}\ \mathit{sieves}=\langle(p\times i,\mathrm{false}):p\in P,\ 1\le i\le\lceil n/p\rceil\rangle\\
&\qquad\mathbf{val}\ R=\operatorname{inject}(\{\mathrm{true}:0\le i\le n\},\ \mathit{sieves})\\
&\quad\mathbf{in}\\
&\qquad\langle i:2\le i\le n\mid R[i]\rangle\\
&\quad\mathbf{end}
\end{aligned}
$$

> [!warning] 课件版本的两处问题
> 1. **$i$ 从 1 开始**：$p\times1=p$ 会把质数 $p$ 本身标记为 false，所有不超过 $\sqrt n$ 的质数都会被错误删除。应取 $2\le i\le\lfloor n/p\rfloor$。
> 2. **递归用 $\lceil\sqrt n\rceil$**：$\lceil\sqrt2\rceil=\lceil\sqrt3\rceil=2$，primes(2) 会调用 primes(2) 自身，任何 $n\ge2$ 最终都会陷入无限递归。应改用 $\lfloor\sqrt n\rfloor$，此时 primes(2)、primes(3) 调用 primes(1) $=\langle\,\rangle$ 后终止。$\lfloor\sqrt n\rfloor$ 足够，因为不超过 $n$ 的合数一定有不超过 $\lfloor\sqrt n\rfloor$ 的质因子。

修正后的版本（冲突写入都是 false，也可以用 ninject）：

$$
\begin{aligned}
&\mathit{primes}(n)=\\
&\quad\mathbf{if}\ n<2\ \mathbf{then}\ \langle\,\rangle\\
&\quad\mathbf{else\ let}\\
&\qquad P=\mathit{primes}(\lfloor\sqrt n\rfloor)\\
&\qquad\mathit{sieves}=\langle(p\cdot i,\mathrm{false}):p\in P,\ 2\le i\le\lfloor n/p\rfloor\rangle\\
&\qquad R=\operatorname{ninject}\ \langle\mathrm{true}:0\le i\le n\rangle\ \mathit{sieves}\\
&\quad\mathbf{in}\\
&\qquad\langle i:2\le i\le n\mid R[i]\rangle\\
&\quad\mathbf{end}
\end{aligned}
$$

例：primes(12) 先求 primes(3) $=\langle2,3\rangle$，再用 $p=2$ 生成 $4,6,8,10,12$，用 $p=3$ 生成 $6,9,12$，结果为 $\langle2,3,5,7,11\rangle$。

补充（课件把分析留作练习）：

- **Work**：一层标记的总数为 $\sum_{p\le\sqrt n,\ p\text{ 为质数}}\lfloor n/p\rfloor=O(n\lg\lg n)$（Mertens 定理：$\sum_{p\le x}1/p=\ln\ln x+O(1)$），建 $R$ 与 filter 另需 $O(n)$。于是 $W(n)=W(\sqrt n)+O(n\lg\lg n)=O(n\lg\lg n)$。
- **Span**：每层的 flatten、filter 为 $O(\lg n)$，ninject 为 $O(1)$；递归结果 $P$ 必须先算出，所以 $S(n)=S(\sqrt n)+O(\lg n)$。由于 $\lg\sqrt n=\frac12\lg n$，各层 Span 几何递减，$S(n)=O(\lg n)$，递归深度为 $O(\lg\lg n)$。

## 6 易失序列与单线程序列

课件：[[课件/4 - Sequences.pdf#page=95|p95–101]]

### 6.1 持久化实现

**纯（pure）或持久化（persistent）实现**是“非破坏性”的：操作返回新版本，旧版本仍然可用。

- 优点：对并行是安全的。
- 代价：不允许破坏性地更新数据。在数组序列中，$\operatorname{update}\ a\ (i,v)$ 和 $\operatorname{inject}\ a\ b$ 需要 $\Omega(|a|)$ Work，因为必须复制。
- 课件第 97 页对树序列给出两组界：一处写 update 为 $\Theta(\lg|a|)$、inject 为 $\Theta(\lg|a|+\lg|b|)$ Work；另一处写 update 为 $\Theta(|a|\lg|a|)$、inject 为 $\Theta((|a|+\lg|b|)\lg|a|)$ Work。

> [!note] 树序列的两组界
> 两组界互相矛盾，也都与 4.5 节表中 inject 的 Work $1+(|a|+|b|)\lg|a|$ 不一致。补充：持久化平衡树的单点 update 只需复制一条根到叶的路径，Work 为 $\Theta(\lg|a|)$；inject 要处理 $|b|$ 个更新，Work 不可能低于 $\Omega(|b|)$。复习时建议以 4.5 节的成本表为准。

### 6.2 易失实现

**易失数据结构（ephemeral data structure）**的实现会破坏已有实例，对并行不安全。课件第 95 页的例子：

$$
a=\langle0,1,\ldots,n-1\rangle,\quad
b=\langle(0,0),(1,2),(2,4),\ldots,(n-1,2n-2)\rangle,\quad
c=\langle(0,1),(1,3),(2,5),\ldots,(n-1,2n-1)\rangle,
$$

并行执行 $\operatorname{inject}\ a\ b\ \|\ \operatorname{inject}\ a\ c$。

- 持久化实现：两个分支分别得到 $\langle0,2,4,\ldots,2n-2\rangle$ 和 $\langle1,3,5,\ldots,2n-1\rangle$，$a$ 不变。
- 易失实现：两个分支原地写同一个数组 $a$，构成数据竞争（data race：多个线程访问同一数据，且至少一个在写）。每个位置的最终值取决于调度，可能是 $2i$，也可能是 $2i+1$；两个分支拿到的还是同一个数组，各自的“结果”没有意义。

**常数 Work 的更新**：把 update、inject、ninject 原语改成破坏性地更新输入数组，就得到易失数组序列。对长度为 $m$ 的更新序列：

| 操作 | Work | Span |
| --- | --- | --- |
| update | $O(1)$ | $O(1)$ |
| inject，度为 $d$ | $O(m)$ | $O(\lg d)$ |
| ninject | $O(m)$ | $O(1)$ |

补充（课件问“how?”）：不再复制输入数组，所以 Work 中的 $|a|$ 项消失，只剩与更新个数成正比的部分；inject 仍要在冲突更新中选出最靠左的那个，所以 Span 保持 $O(\lg d)$。代价是只有在每个版本只被使用一次、不会被并行分支共享时才安全。

### 6.3 单线程序列 stseq

**单线程序列（single-threaded sequence, stseq）**保持持久化的接口；只要始终操作最新版本，就能达到易失实现的成本。对任意元素类型 $\alpha$，$\alpha$ stseq 的类型记为 $\mathbb T_\alpha$，提供以下函数，其中 $\mathbb S_\alpha$ 是普通序列，nth、update、inject 的行为与普通序列相同：

$$
\begin{aligned}
\operatorname{fromSeq}&:\mathbb S_\alpha\to\mathbb T_\alpha,&
\operatorname{toSeq}&:\mathbb T_\alpha\to\mathbb S_\alpha,&
\operatorname{nth}&:\mathbb T_\alpha\to\mathbb N\to\alpha,\\
\operatorname{update}&:\mathbb T_\alpha\to(\mathbb N\times\alpha)\to\mathbb T_\alpha,&
\operatorname{inject}&:\mathbb T_\alpha\to\mathbb S_{\mathbb N\times\alpha}\to\mathbb T_\alpha.
\end{aligned}
$$

**成本规格（单线程数组序列）**：

| 操作 | Work | Span |
| --- | --- | --- |
| fromSeq a | $O(\lvert a\rvert)$ | $O(1)$ |
| toSeq a | $O(\lvert a\rvert)$ | $O(1)$ |
| nth a i | $O(1)$ | $O(1)$ |
| update a (i, v) | $O(1)$ | $O(1)$ |
| inject a b | $O(\lvert b\rvert)$ | $O(\lg(\operatorname{degree}(b)))$ |

课件表中 inject 的 Span 写作 $\lg(\operatorname{degree}(d))$，应指更新序列 $b$ 的度。这些成本只对最新版本成立。

**实现**：

1. 每个序列保存一个**版本号（version number）**，每次 update 或 inject 都把它加一；
2. 每个位置保存一个**版本链表（version list）**：对该位置的全部更新组成的链表，每项附带更新时的版本号；
3. 最新的更新放在链表头，其余按版本号递减排列；
4. 用一个可变（不纯）数组保存各链表头的指针，版本号也是可变的。

**在最新版本上查找与更新**：

- **查找**：到给定位置，取链表头的值，常数 Work。
- **更新**：(1) 更新版本号；(2) 取出对应位置的链表；(3) 把新值和版本号加到链表前端；(4) 用修改操作写回新的链表头。处理得当时这是良性副作用，常数 Work。
- 查找或更新旧版本更昂贵。补充：查找旧版本要沿链表找到第一个版本号不超过目标版本的项。

**适用场景**（课件问“适合用在什么场景？”）：算法在逻辑上需要持久化序列，但每个版本只被更新一次，之后总在最新版本上继续操作。例如图搜索中的访问标记数组、哈希表，以及逐步填写的动态规划表。

## 7 小结与课后习题

课件：[[课件/4 - Sequences.pdf#page=102|p102–103]]

### 7.1 小结

- 序列是定义域为 $\{0,\ldots,n-1\}$ 的函数；ADT 只规定语义，成本由具体实现的成本规格给出。
- tabulate、map、filter、flatten 等批量操作各位置互不依赖，是并行性的主要来源。
- iterate 是串行的依赖链；reduce 与 scan 依靠结合律把依赖链缩短到对数深度，Work 不变。
- 数组、树、链表三种成本规格互不支配，应按算法实际调用的操作选择。
- 纯函数接口下，数组的 update/inject 必须复制；易失实现更快但不能共享；stseq 在只使用最新版本时兼得两者。

### 7.2 课后习题

下表列出各题的思路与关键式子。

| 题号 | 题目 | 思路 |
| --- | --- | --- |
| 1 | 对整数序列的每个元素，求其左边最靠右的正数，没有则返回 $-\infty$。例如 $\langle1,0,-1,2,3,0,-5,7\rangle$ 的结果为 $\langle-\infty,1,1,1,2,3,3,3\rangle$ | 正数映射为 SOME，其余为 NONE，再做 2.13 节的 copy scan |
| 2 | 给出 $f$、左单位元 $x$ 和序列 $a$，使 iterate 与 reduce 结果不同 | 取不结合的 $f(x,y)=x^2+y$，$x=0$，$a=\langle1,2,3\rangle$，见 2.11 节 |
| 3 | reduce 与 iterate 对结合函数等价，为什么还用 reduce | Work 相同，Span 从 $O(n)$ 降到 $O(\lg n)$ |
| 4 | 分析 2D 点算法的成本 | $W=\Theta(n^2)$，$S=O(\lg n)$，见 5.1 节 |
| 5 | 生成给定序列的所有连续子序列 | 对每个起点 $i$ 用 tabulate 生成各长度的 subseq，再 flatten |
| 6 | 分析第 5 题算法的成本 | 数组 subseq 不复制元素，$W=\Theta(n^2)$，$S=O(\lg n)$ |
| 7 | 把自然数序列 $a$ 中每个偶数与字母序列 $b$ 中的每个元音配对 | 两次 filter 后求 5.2 节的笛卡尔积 |
| 8 | 证明生成 $2$ 到 $n$ 的合数时，只需考虑 $1\le i\le\sqrt n$ 及 $i$ 的不超过 $n/i$ 的倍数 | 合数 $m=uv$ 中较小因子 $u\le\sqrt m\le\sqrt n$，见 5.3 节 |

