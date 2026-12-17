# Exercise — Graphs and Graph Search

> 参考课件：[[并行数据结构与算法/课件/7 - Graphs and Graph Search.pdf#page=115|7 - Graphs and Graph Search，p115]]
>
> 记号：$n=|V|$，$m=|E|$，$d=d^+(v)$，$d^-=d^-(v)$，$N^+(U)=\bigcup_{u\in U}N^+(u)$。$W$ 表示 Work，$S$ 表示 Span。$\lg$ 以 $2$ 为底，底数不影响渐近结论。
>
> 图算法的成本高度依赖**表示方式**；下面每题都先说明所采用的表示与假设。

## 1. Prove that for a graph with n vertices and m edges, O(lg m) = O(lg n)

> **Problem.** Prove that for a graph with $n$ vertices and $m$ edges, $O(\lg m)=O(\lg n)$.

### Solution

题目中的等号应理解为两个函数类相等：

$$
O(\lg m)=O(\lg n)
\iff
\lg m=O(\lg n)\ \text{且}\ \lg n=O(\lg m).
$$

对一般简单图，只能无条件得到第一个方向；第二个方向需要附加条件。

#### 方向一：$\lg m=O(\lg n)$

设图是简单图（没有平行边；允许自环也不影响下面的上界）。任意两个顶点之间至多一条边，因此

$$
m\le \binom n2=\frac{n(n-1)}2<n^2\qquad(n\ge2).
$$

当 $m\ge2$ 时，

$$
\lg m\le \lg(n^2)=2\lg n,
$$

所以 $\lg m=O(\lg n)$，即

$$
O(\lg m)\subseteq O(\lg n).
$$

$m=0$ 时 $\lg m$ 无定义，$m=1$ 时 $\lg m=0$；这些退化情形单独处理，不影响渐近结论。

#### 方向二：$\lg n=O(\lg m)$ 所需的条件

若图中**没有孤立顶点**且 $m\ge2$，则每个顶点至少关联一条边。按无向意义计算度数和：

$$
2m=\sum_{v\in V}\deg(v)\ge n,
$$

因此

$$
\lg n\le \lg(2m)=1+\lg m=O(\lg m).
$$

若图是连通无向图（$n\ge2$）且 $m\ge2$，则 $m\ge n-1$，同样有

$$
\lg n\le \lg(m+1)=O(\lg m).
$$

对没有孤立顶点的有向简单图，每个顶点至少有一条入边或出边，故入度与出度之和至少为 $n$，而总和等于 $2m$，仍有 $n\le2m$。

在这些条件下，两个方向都成立，于是

$$
\boxed{\lg m=\Theta(\lg n),\qquad O(\lg m)=O(\lg n).}
$$

#### 反例：有孤立顶点时等号不成立

取 $n$ 个顶点，其中只有两条边，其余顶点全部孤立。则 $m=2$，$\lg m=1$ 为常数，而 $\lg n\to\infty$。此时

$$
\lg n\ne O(\lg m),
$$

所以两个 $O$ 类不相等。若允许任意多平行边，连 $m\le n^2$ 也不成立。

> [!important] 结论的准确表述
> - 对任意简单图（$m\ge2$）：$\lg m=O(\lg n)$，所以任何 $O(\lg m)$ 的上界都可以写成 $O(\lg n)$；
> - 只有在无孤立顶点、连通、或 $m=\Omega(n^c)$（某个固定 $c>0$）等条件下，才有 $\lg n=O(\lg m)$，从而两个类相等。
>
> 课件在分析基于集合的图算法时通常默认图没有孤立顶点，或只关心可达部分，因此可以直接写 $O(\lg m)=O(\lg n)$。

## 2. Cost of deleting a vertex with out-degree d

> **Problem.** What is the cost of deleting a vertex with out-degree $d$?

### Solution

**不能脱离表示方式，仅凭出度 $d$ 给出唯一答案。** 删除顶点 $v$ 通常分两步：

1. 删除所有与 $v$ 关联的边；
2. 删除已经孤立的顶点 $v$。

记 $d=d^+(v)$、$d^-=d^-(v)$。出度只告诉我们 $v$ 有多少条出边，**没有告诉我们入边数量**；在有向图中，若没有反向索引，寻找入边往往才是主要成本。

#### 常见表示下的成本

| 表示 | 删除出边 | 删除入边 | 总 Work（常见假设） |
| --- | --- | --- | --- |
| 树式边集 | 需扫描边集找到；已知时删除 $O(d\lg n)$ | 同一次扫描中找出；已知时 $O(d^-\lg n)$ | $O(m+(d+d^-)\lg n)$；若关联边已知，$O((d+d^-+1)\lg n)$ |
| 树式邻接表（只存出邻接） | $O(d\lg n)$，或直接丢弃整个集合 | 需扫描其余 $n-1$ 个集合：$O(n\lg n+d^-\lg n)$ | $O((n+d+d^-)\lg n)$ |
| 树式邻接表 + 反向表 | $O(d\lg n)$ | $O(d^-\lg n)$ | $O((d+d^-+1)\lg n)$ |
| 数组邻接序列（只存出邻接） | 丢弃 $G[v]$：$O(d)$ | 扫描所有内层序列：$\Theta(n+m)$ | $\Theta(n+m)$ |
| 数组邻接序列（无向图，双向存储） | 丢弃 $G[v]$：$O(d)$ | 在 $d$ 个邻接序列中删除 $v$，总长可达 $\Theta(m)$ | $O\bigl(n+\sum_{u\in N(v)}d(u)\bigr)=O(n+m)$ |
| 邻接矩阵（持久化） | 重建 $v$ 所在行 | 重建 $v$ 所在列 | $\Theta(n^2)$ |
| 邻接矩阵（原地/活动标记） | $O(n)$ 清空一行一列 | — | $O(n)$，但会留下陈旧表项 |

#### 最常用的答案

- **无向图、树式邻接表：** $d$ 就是该顶点的度。删除 $d$ 条关联边，每次 $O(\lg n)$；再删除顶点项 $O(\lg n)$。因此
  $$
  \boxed{W=O\bigl((d+1)\lg n\bigr)}.
  $$
  这是顺序逐边实现的 Work；Span 也是 $O((d+1)\lg n)$，若并行批量删除，Span 可降到 polylog，取决于集合实现的冲突处理。

- **有向图、树式邻接表且只有出邻接：** 必须额外扫描其余顶点来找入边，因此
  $$
  \boxed{W=O\bigl((n+d+d^-)\lg n\bigr)}.
  $$
  若维护反向邻接表，则可降为
  $$
  W=O\bigl((d+d^-+1)\lg n\bigr).
  $$

- **数组邻接序列：** 删除顶点要复制外层序列，$\Theta(n)$；若还要从其它内层序列中删去 $v$，则要扫描全部内层序列，总计 $\Theta(n+m)$。无向图双向存储时，需要从 $v$ 的每个邻居 $u$ 的邻接序列中删除 $v$；每条这样的序列长度为 $d(u)$，总成本为
  $$
  O\Bigl(n+\sum_{u\in N(v)}d(u)\Bigr)=O(n+m),
  $$
  最坏情况下仍是 $\Theta(n+m)$，不能只写成 $\Theta(n+d)$。Span 为 $O(\lg n)$（`filter` 的压缩步骤），若只重建外层则为 $\Theta(1)$。

- **邻接矩阵：** 删除一行一列并重建 $(n-1)\times(n-1)$ 矩阵，$\Theta(n^2)$ Work、$\Theta(1)$ Span（数组序列的嵌套 `tabulate`）。若只把顶点标记为不活动，可以做到 $O(n)$ 或 $O(1)$，但逻辑上的边仍残留在矩阵中。

> [!warning] 只给出 $d$ 是不够的
> 即使 $d=0$，$v$ 仍可能有 $n-1$ 条入边。若表示只存出邻接集合而没有反向索引，删除顶点就必须扫描所有邻接集合或所有边。因此“删除出度为 $d$ 的顶点需要 $O((d+1)\lg n)$”只适用于无向图、或已经能直接取得全部关联边的实现。

## 3. Cost of finding the out-neighbors of a vertex

> **Problem.** What is the cost of finding the out-neighbors of a vertex?

### Solution

要区分两件事：

1. **取得出邻居集合的引用**（知道“去哪里找”）；
2. **逐个访问或输出全部 $d$ 个出邻居**（真正处理 $d$ 个元素）。

设 $v$ 的出度为 $d$。

| 表示 | 取得引用 | 输出全部 $d$ 个出邻居 | Span |
| --- | --- | --- | --- |
| 树式边集 | 需扫描边集 | $\Theta(m)$ | $O(\lg n)$ |
| 树式邻接表 | $O(\lg n)$ | $O(\lg n+d)$ | $O(\lg n)$ |
| 数组邻接序列 | $\Theta(1)$ | $\Theta(d)$ | $\Theta(1)$ |
| 邻接矩阵 | 取行引用 $O(1)$ | 扫描一行 $\Theta(n)$ | $\Theta(1)$ |
| 邻接数组 | $O(1)$ | $\Theta(d)$ | $\Theta(1)$ |

#### 说明

- **树式边集：** 边集只保存“边”，没有按顶点建索引。要找 $v$ 的出邻居，必须扫描全部 $m$ 条边并筛出首端为 $v$ 的边。Work 为 $\Theta(m)$，Span 为 $O(\lg n)$（并行筛选/归约）。即使 $d$ 很小，也无法避免扫描整个边集。
- **树式邻接表：** 先在平衡树中查找键 $v$，花费 $O(\lg n)$；拿到邻点集合后，再对 $d$ 个元素做操作，总 Work 为 $O(\lg n+d)$。若只是返回集合引用而不遍历，则只需 $O(\lg n)$。Span 为 $O(\lg n)$（树查找与集合遍历的深度）。
- **数组邻接序列：** $G[v]$ 是直接下标访问，$\Theta(1)$ 取得引用；遍历 $d$ 个元素为 $\Theta(d)$ Work、$\Theta(1)$ Span。这是邻接序列相对邻接表的最大优势。
- **邻接矩阵：** 取得第 $v$ 行是 $O(1)$，但该行长度为 $n$，并不是紧凑的邻居序列。要找出所有出邻居，必须检查 $n$ 列，Work 为 $\Theta(n)$；若要把为真的列号压紧成邻居序列，还需要 `filter`/`scan`，Span 为 $O(\lg n)$，不能仅凭“逐格检查”断言常数 Span。
- **邻接数组：** 偏移数组给出起点，$O(1)$ 定位；邻居连续存放，遍历 $d$ 个元素为 $\Theta(d)$，Span 为 $\Theta(1)$。

> [!note] 课件所说的“常数成本找到出邻居”
> 这指的是邻接序列或邻接数组中**直接取得邻接序列的引用**，不代表能用常数 Work 输出任意多个邻居。输出 $d$ 个邻居至少需要 $\Omega(d)$ Work；若内层用链表，遍历的 Span 还会变成 $\Theta(d)$。

## 4. Why does mapping over all edges require Ω(n) work?

> **Problem.** Why does the cost of mapping over all edges require $\Omega(n)$ work?

### Solution

这个问题针对**邻接序列（或邻接表）的嵌套遍历实现**，不是所有图表示的普遍下界。

在邻接序列中，“对所有边映射”通常写成

```text
parallel map over u = 0, ..., n-1:
    parallel map over v in G[u]:
        f(u, v)
```

外层有 $n$ 个邻接序列，即使某个顶点没有出边，也必须访问它的空序列。因此：

- **外层：** 需要检查 $n$ 个顶点，Work 至少为 $\Omega(n)$；
- **内层：** 所有邻接序列的长度之和等于边数 $m$，Work 为 $\Theta(m)$。

所以总 Work 为

$$
\boxed{W=\Theta(n+m),\qquad S=\Theta(1)}
$$

其中假设 $f$ 的 Work、Span 都是常数，Span 采用数组序列模型。

#### 为什么不能写成 $\Theta(m)$

当图中没有边时，$m=0$，但外层仍要遍历 $n$ 个空邻接序列，成本是 $\Theta(n)$，不是 $0$。类似地，若图很稀疏、$m\ll n$，$n$ 项仍然不可忽略。

#### 这不是所有表示的普遍下界

如果使用**边集或边列表**，可以直接遍历 $m$ 条边，无需访问 $n$ 个顶点表项，成本为 $\Theta(m)$；当 $m=0$ 时甚至可以做到 $0$（或常数初始化）。因此 $\Omega(n)$ 是邻接序列/邻接表这种“按顶点组织”的表示所特有的开销，而不是“映射所有边”这一操作的普遍下界。

> [!note]
> 若只关心可达部分，可以把 $n$ 换成可达顶点数；但在最坏情况下可达顶点数仍是 $n$，结论不变。

## 5. Constant-span algorithm for deleting an edge

> **Problem.** Give a constant-span algorithm for deleting an edge from a graph.

### Solution

选择**邻接矩阵 + 持久化数组序列**表示。以下先处理有向边 $(u,v)$；输入为 $n\times n$ 的布尔矩阵 $A$。

```text
deleteEdge(A, u, v):
    n = length(A)
    row = tabulate(n, j => if j == v then false else A[u][j])
    B   = tabulate(n, i => if i == u then row else A[i])
    return B
```

#### 正确性

- 新的第 $u$ 行在位置 $v$ 为 `false`，其余位置与 $A[u]$ 相同；
- 其它行直接共享 $A$ 的对应行，完全不变；
- 因此 $B[u][v]=\mathrm{false}$，其余元素均等于 $A$ 的对应元素，恰好删除目标边。
- 若该边原本不存在，把该位置置为 `false` 是幂等操作，逻辑上的图不变。

#### 复杂度

两次 `tabulate` 的函数体都只有常数成本，且两层之间只有常数层依赖，所以在数组序列成本模型下：

$$
\boxed{W=\Theta(n),\qquad S=\Theta(1)}.
$$

额外空间为 $\Theta(n)$：只复制了第 $u$ 行和外层序列，其余 $n-1$ 行共享。

#### 无向图

无向图需要同时把 $A[u][v]$ 和 $A[v][u]$ 置为 `false`。可以并行构造两条新行，再用一次外层 `tabulate` 组装：

```text
deleteEdgeUndirected(A, u, v):
    n = length(A)
    rowU = tabulate(n, j => if j == v then false else A[u][j])
    rowV = tabulate(n, j => if j == u then false else A[v][j])
    B = tabulate(n, i =>
            if i == u then rowU
            else if i == v then rowV
            else A[i])
    return B
```

仍然有 $W=\Theta(n)$、$S=\Theta(1)$。若 $u=v$（自环），两条新行都基于 $A[u]$ 且都把对角线置为 `false`，结果相同，外层取 `rowU` 即可；简单图通常不允许自环。

> [!note] 模型限制
> “常数 Span”依赖数组序列的 `tabulate` 成本模型（线性 Work、常数 Span）。若用二叉 fork-join 逐级创建任务，调度深度可能是 $O(\lg n)$。若允许原地修改矩阵，则直接赋值 $A[u][v]=\mathrm{false}$ 即可，Work 和 Span 都是 $O(1)$，但这不是持久化实现。用邻接序列的 `update` 删除一条边也是 $O(n)$ Work、$O(1)$ Span；用单线程序列（stseq）则可做到 $O(1)$ Work 和 Span。

## 6. Constant-span algorithm for computing the complement of a graph

> **Problem.** Give a constant-span algorithm for computing the complement of a graph.

### Solution

考虑无自环简单图。补图保留相同的顶点集，边集为

$$
\overline E=\{(i,j):i\ne j\ \land\ (i,j)\notin E\}.
$$

使用邻接矩阵，对所有位置并行计算：

```text
complement(A):
    n = length(A)
    return tabulate(n, i =>
               tabulate(n, j =>
                   (i != j) and (not A[i][j])))
```

#### 正确性

- 当 $i\ne j$ 时，$B[i][j]=\neg A[i][j]$：原来存在的边被删除，原来不存在的边被加入；
- 当 $i=j$ 时，$B[i][i]=\mathrm{false}$，不引入自环；
- 若 $A$ 对称（无向图），则 $B$ 也对称，因为 $\neg A[i][j]=\neg A[j][i]$。

#### 复杂度

共计算 $n^2$ 个常数成本元素，嵌套 `tabulate` 只有常数层依赖。在与第 5 题相同的数组序列模型下：

$$
\boxed{W=\Theta(n^2),\qquad S=\Theta(1)}.
$$

输出矩阵需要 $\Theta(n^2)$ 空间。

> [!note] 自环约定
> 这里采用“简单图无自环”的约定，所以对角线强制为 `false`。若题目允许自环，且补图是相对于整个 $V\times V$ 定义的，则应去掉 `i != j` 条件，连对角线一起取反。邻接矩阵是计算补图最直接的表示；用邻接序列求补图需要输出所有非邻居，最坏情况下输出规模本身就是 $\Theta(n^2)$。

## 7. Does the algorithm visit all the vertices in the graph?

> **Problem.** Does the algorithm visit all the vertices in the graph?

### Solution

**不一定。** 这里的“algorithm”指**单源图搜索**（BFS 或 DFS）。它恰好访问从源 $s$ 可达的顶点集合

$$
R(s)=\{v\in V:s\leadsto v\}.
$$

#### 不会访问不可达顶点

初始只访问源 $s$。之后每个被访问的顶点 $v$ 都是通过某个已访问顶点 $u$ 的出边 $(u,v)$ 被发现的，因此存在路径

$$
s\leadsto u\to v.
$$

由归纳法，所有被访问的顶点都从 $s$ 可达。

#### 不会漏掉可达顶点

假设搜索终止时仍有某个从 $s$ 可达的顶点未被访问。取一条从 $s$ 到该顶点的最短路径，令 $v$ 是路径上**第一个未访问**的顶点。$v\ne s$，所以它的前驱 $u$ 已经访问，且 $(u,v)\in E$。于是

$$
v\in N^+(X)\setminus X=F,
$$

其中 $X$ 是终止时的已访问集合。但终止条件是 $F=\varnothing$，矛盾。因此所有可达顶点都被访问。

#### 什么时候会访问全图

$$
\text{访问全图}
\iff R(s)=V.
$$

- **无向图：** 只访问 $s$ 所在的连通分量；只有图连通时才访问全图。
- **有向图：** 只访问从 $s$ 沿出边可达的顶点；即使底层无向图连通，也可能有些顶点无法从 $s$ 到达。
- **要访问全图：** 可以使用多源搜索，把所有顶点作为源；或在一次搜索结束后，从尚未访问的顶点中另选源继续搜索，最终得到覆盖全图的搜索森林。拓扑排序正是对每个顶点启动一次 DFS（或加入超级源）来覆盖全图。

> [!note]
> BFS 和 DFS 的“访问集合”相同，都是 $R(s)$；区别只在访问顺序和搜索树形状。若题目问的是“某个从固定源出发的算法是否访问所有顶点”，答案取决于图的可达性，而不是算法本身。

## 8. Multi-source version of single-source graph search

> **Problem.** Present a multi-source version of the single-source graph search algorithm.

### Solution

设源集合为 $Q\subseteq V$，$X$ 为已访问顶点集合，$F$ 为待访问的前沿。参照单源搜索的 `let—explore—in` 递归结构，多源版本为

$$
\begin{array}{r l}
1 & \mathit{multiSourceGraphSearch}(G,Q)=\\
2 & \quad\text{let}\\
3 & \qquad\mathit{explore}\;X\;F=\\
4 & \qquad\quad\text{if }|F|=0\text{ then }X\\
5 & \qquad\quad\text{else}\\
6 & \qquad\qquad\text{let}\\
7 & \qquad\qquad\quad\text{choose }U\subseteq F\text{ such that }|U|\geq1\\
8 & \qquad\qquad\quad\mathit{visit}\;U\\
9 & \qquad\qquad\quad X'=X\cup U\\
10 & \qquad\qquad\quad F'=(Q\cup N_G^+(X'))\setminus X'\\
11 & \qquad\qquad\text{in }\mathit{explore}\;X'\;F'\text{ end}\\
12 & \quad\text{in}\\
13 & \qquad\mathit{explore}\;\varnothing\;Q\\
14 & \quad\text{end}
\end{array}
$$

#### 算法说明

1. **初始化（第 13 行）：** 尚未访问任何顶点，$X=\varnothing$；所有源进入前沿，$F=Q$。
2. **终止（第 4 行）：** 前沿为空时返回已访问集合 $X$。
3. **访问与扩展（第 7–10 行）：** 从前沿任选非空子集 $U$，访问其中顶点，得到 $X'=X\cup U$。新的前沿由“所有源与已访问顶点的出邻居”去掉已访问顶点构成，因此尚未访问的源不会丢失。
4. **递归（第 11 行）：** 对新状态继续搜索，直到前沿为空。

整个过程中保持不变量

$$
F=(Q\cup N^+(X))\setminus X.
$$

#### 为什么更新中要保留 Q

如果把单源算法的初始 $\{s\}$ 直接换成 $Q$，但每轮只访问 $U\subsetneq F$，那么尚未访问、且没有已访问入邻居的源可能从 frontier 中丢失。第 10 行显式保留 $Q$，保证所有源最终都会被访问。

#### 等价写法

也可以先一次性访问所有源：

$$
X=Q,\qquad F=N^+(Q)\setminus Q,
$$

此后直接使用原来的通用更新规则。两种写法等价；第一种写法更接近单源算法的递归结构，第二种写法实现更简单。

#### 正确性

- **可靠性：** 每个被访问的顶点要么是源，要么通过已访问顶点的出边发现，因此从某个源可达。
- **完备性：** 终止时 $F=\varnothing$，即 $(Q\cup N^+(X))\setminus X=\varnothing$。这蕴含 $Q\subseteq X$（所有源都已访问）且 $N^+(X)\subseteq X$（没有从已访问集合指向未访问顶点的边）。若仍有从某个源可达的顶点未访问，取最短路径上第一个未访问顶点，其前驱已访问，故它应在 $N^+(X)\setminus X$ 中，矛盾。
- **终止性：** 每轮至少访问一个顶点，$|X|$ 严格增加，至多 $n$ 轮。

#### 多源 BFS

若每轮取 $U=F$，就得到**多源 BFS**，按

$$
\delta(Q,v)=\min_{q\in Q}\delta(q,v)
$$

非递减的顺序访问顶点。记录唯一父节点时，各源均无父节点，得到多源搜索森林。初始化时把所有源的距离设为 $0$ 并全部入队即可。

> [!note]
> 若 $Q=\varnothing$，算法直接返回 $\varnothing$。若只关心某个源集合的可达性，多源搜索与“加入一个超级源、令它指向所有源”的单源搜索等价；超级源本身不计入结果。

## 9. Consistency of the new frontier computation

> **Problem.** The computation of the new $F$ is not quite defined in the same way as in the generic graph search. Prove that the technique used here is consistent with that of the generic algorithm.

### Solution

区分更新前后的变量：旧访问集合为 $X$，旧前沿为 $F$。并行 BFS 访问整个前沿，于是

$$
X'=X\cup F.
$$

通用图搜索计算的新前沿是

$$
F'_{\mathrm{generic}}=N^+(X')\setminus X',
$$

而并行 BFS 只计算

$$
F'_{\mathrm{BFS}}=N^+(F)\setminus X'.
$$

需要证明二者相等。

#### 关键不变式

除第一轮外，旧状态满足

$$
F=N^+(X)\setminus X.
$$

因此

$$
N^+(X)\subseteq X\cup F=X'.
$$

也就是说，已访问顶点的所有出邻居要么已经访问，要么已经在当前前沿中；更早访问的顶点不可能再提供尚未发现的邻居。

于是

$$
\begin{aligned}
N^+(X')\setminus X'
&=N^+(X\cup F)\setminus X'\\
&=(N^+(X)\cup N^+(F))\setminus X'\\
&=(N^+(X)\setminus X')\cup(N^+(F)\setminus X').
\end{aligned}
$$

因为 $N^+(X)\setminus X'=\varnothing$，所以

$$
\boxed{
N^+(X')\setminus X'
=N^+(F)\setminus X'
}.
$$

#### 第一轮单独检查

第一轮开始时 $X=\varnothing$、$F=\{s\}$。此时 $F$ 是人为加入的源，并不满足 $F=N^+(\varnothing)\setminus\varnothing$。访问后

$$
X'=\{s\},
$$

两种公式都给出

$$
N^+(\{s\})\setminus\{s\},
$$

所以第一轮同样成立。从第二轮起可以沿用上述不变式。

#### 更一般地：只访问 U ⊆ F

若本轮只访问 $U\subseteq F$，令 $X'=X\cup U$，则

$$
\begin{aligned}
N^+(X')\setminus X'
&=(N^+(X)\cup N^+(U))\setminus X'\\
&=(F\setminus U)\cup(N^+(U)\setminus X').
\end{aligned}
$$

因此只需保留旧前沿中未访问的部分，再加入 $U$ 的未访问出邻居并去重。顺序 BFS 取 $U=\{u\}$ 时，正是这个更新；并行 BFS 取 $U=F$ 时，$F\setminus U=\varnothing$，退化为 $N^+(F)\setminus X'$。两种实现都与通用搜索一致。

> [!note]
> 这一步是并行 BFS 能“只展开上一层”的依据。若丢掉不变式，可能会错误地反复扫描所有已访问顶点，增加不必要的 Work；但从正确性看，重复扫描也不会引入错误，只是效率更低。

## 10. Correctness of BFS: reachability in distance order

> **Problem.** Prove that the algorithm is correct, i.e., visits all reachable vertices from the source in the order of their distances to the source.

### Solution

记 $\delta(s,v)$ 为从 $s$ 到 $v$ 的最短路径边数；若 $v$ 不可达，则 $\delta(s,v)=\infty$。考虑并行 BFS，在第 $i$ 轮开始、访问本轮前沿之前，证明不变式

$$
\boxed{
X_i=\{v:\delta(s,v)<i\},\qquad
F_i=\{v:\delta(s,v)=i\}.
}
$$

#### 基础情形

$i=0$ 时，$X_0=\varnothing$、$F_0=\{s\}$。只有 $s$ 到自己的距离为 $0$，没有顶点的距离小于 $0$，所以不变式成立。

#### 归纳步骤

假设第 $i$ 轮成立。算法访问整个前沿后更新为

$$
X_{i+1}=X_i\cup F_i,\qquad
F_{i+1}=N^+(F_i)\setminus X_{i+1}.
$$

首先，

$$
X_{i+1}
=\{v:\delta(s,v)\le i\}
=\{v:\delta(s,v)<i+1\}.
$$

对前沿证明两个方向：

- **$F_{i+1}\subseteq\{v:\delta(s,v)=i+1\}$：** 若 $v\in F_{i+1}$，则存在 $u\in F_i$ 使 $(u,v)\in E$。由归纳假设，$\delta(s,u)=i$，故
  $$
  \delta(s,v)\le i+1.
  $$
  又因 $v\notin X_{i+1}$，有 $\delta(s,v)>i$。二者合并得到 $\delta(s,v)=i+1$。

- **$\{v:\delta(s,v)=i+1\}\subseteq F_{i+1}$：** 若 $\delta(s,v)=i+1$，在一条最短路径上取 $v$ 的前驱 $u$。则
  $$
  \delta(s,u)=i;
  $$
  否则可以缩短通向 $v$ 的路径。由归纳假设 $u\in F_i$，从而 $v\in N^+(F_i)$。同时 $\delta(s,v)=i+1$ 说明 $v\notin X_{i+1}$，所以 $v\in F_{i+1}$。

因此

$$
F_{i+1}=\{v:\delta(s,v)=i+1\},
$$

归纳完成。

#### 访问顺序与完备性

- **顺序正确：** 第 $i$ 轮恰好访问距离为 $i$ 的顶点，所以任意距离较小的顶点都先于距离较大的顶点访问；同一距离内不要求特定顺序。
- **不重不漏：** 不同距离层互不相交，每个可达顶点恰在其距离对应的一轮被访问。不可达顶点的距离为 $\infty$，不会进入任何前沿；若某个不可达顶点出现在 $N^+(F_i)$ 中，它就会从某个可达顶点可达，矛盾。
- **不会过早终止：** 若还有距离大于等于 $i$ 的可达顶点，则它的一条最短路径上必有距离恰为 $i$ 的顶点，所以 $F_i$ 不可能为空。
- **有限终止：** 最短路径可以取简单路径，故有限距离至多为 $n-1$。因此至多有 $n$ 个非空访问轮次；若最大可达距离为 $D$，则访问第 $0,\ldots,D$ 层后终止，返回可达集合和最大距离 $D$。

综上，并行 BFS 恰好按距离非递减的顺序访问所有且仅有从源可达的顶点。

> [!note] 顺序 BFS 的对应关系
> 顺序 BFS 用优先队列或 FIFO 队列实现同样的分层访问。它的正确性证明见下一题；核心不变量相同，只是“一次访问整个前沿”变成了“每次取出距离最小的一个顶点”。

## 11. Correctness of the queue-based sequential BFS

> **Problem.** Prove that the queue based implementation of sequential BFS is correct.

### Solution

队列版顺序 BFS 如下：

```text
BFS(G, s):
    for each v in V:
        visited[v] = false
        d[v] = ∞
    visited[s] = true
    d[s] = 0
    Q = empty queue
    enqueue(Q, s)

    while Q is not empty:
        u = dequeue(Q)
        for each v in N^+(u):
            if not visited[v]:
                visited[v] = true
                d[v] = d[u] + 1
                enqueue(Q, v)
```

这里**在入队时标记 `visited`**，保证每个顶点最多入队一次。为避免混淆，下文的 `visited[v]=true` 表示“$v$ 已被发现并入队”；“已处理”专指出队并检查过其出边。一个顶点可能已经 `visited`，但仍在队列中等待处理。

#### 不变量

在每次 `dequeue` 之前，队列 $Q$ 满足：

1. $Q$ 中的顶点按 $d$ 值非递减排列；
2. 对每个 $v\in Q$，$d[v]=\delta(s,v)$；
3. 所有距离小于队首 $d$ 值的顶点都已处理；所有距离等于队首 $d$ 值的顶点要么已处理，要么在 $Q$ 中。

#### 初始状态

初始时 $Q=\langle s\rangle$，$d[s]=0=\delta(s,s)$，其余顶点未发现。不变量成立。

#### 归纳步骤

设当前出队 $u$，且 $d[u]=\delta(s,u)=k$。由不变量，$u$ 是当前队列中距离最小的顶点，所有距离小于 $k$ 的顶点都已处理；所有距离为 $k$ 的顶点要么已处理，要么在队列中。

考察 $u$ 的每个尚未发现的出邻居 $v$（即 `visited[v]=false`）。因为 $(u,v)\in E$，

$$
\delta(s,v)\le \delta(s,u)+1=k+1.
$$

下面证明 $\delta(s,v)=k+1$。假设 $\delta(s,v)\le k$。取一条从 $s$ 到 $v$ 的最短路径，设 $w$ 是 $v$ 在该路径上的前驱，则

$$
\delta(s,w)=\delta(s,v)-1\le k-1.
$$

由不变量，$w$ 在更早的轮次已经被处理，因此 $w$ 被出队时检查过边 $(w,v)$，$v$ 早就应该被发现并标记为 `visited`。这与“$v$ 尚未被发现”矛盾。所以

$$
\delta(s,v)=k+1=d[u]+1.
$$

算法设置 $d[v]=d[u]+1$，因此 $d[v]$ 就是真实最短距离。

**队列顺序：** 新入队的 $v$ 距离为 $k+1$。当前队列中已有顶点的距离都不小于 $k$（因为 $u$ 是队首且距离为 $k$），并且不可能有距离大于 $k+1$ 的顶点：这样的顶点只能由距离大于 $k$ 的顶点入队，而那些顶点还没有被出队处理。因此新顶点放在队尾后，队列仍按距离非递减排列。不变量保持。

#### 完备性

对任意从 $s$ 可达的顶点 $v$，对 $\delta(s,v)$ 归纳证明它会被访问：

- $\delta(s,v)=0$ 时 $v=s$，初始入队；
- 设 $\delta(s,v)=k+1$。在最短路径上取前驱 $u$，则 $\delta(s,u)=k$。由归纳假设 $u$ 被处理并出队；出队时检查边 $(u,v)$，若 $v$ 尚未被发现则将其入队。因此 $v$ 最终会被访问。

#### 终止与复杂度

每次出队一个顶点，且每个顶点最多入队一次；每条从已访问顶点出发的边最多被检查一次。因此队列版 BFS 在 $O(n+m)$ Work 内终止，Span 也是 $O(n+m)$（顺序算法没有并行性）。若图不连通，只访问 $s$ 所在的可达部分。

> [!note] 为什么 FIFO 足够
> 因为所有边的权都是 $1$，新发现顶点的距离总是当前距离 $+1$，不会小于队列中已有顶点的距离。FIFO 队列因此天然保持“距离非递减”，不需要一般优先队列。若边带权，就必须改用优先队列（Dijkstra/PFS）。
>
> 另外，必须在**入队时**标记 `visited`，或在入队前同时检查“未访问且不在队列中”；若只在出队时标记，同一顶点可能被多次入队，虽然第一次出队的距离仍然正确，但 Work 会退化，且需要额外处理重复项。
