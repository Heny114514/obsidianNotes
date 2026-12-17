---
title: 并行数据结构与算法 - Lecture 8 Graphs and Graph Search
source: "[[课件/7 - Graphs and Graph Search.pdf]]"
tags:
  - 并行计算
  - 算法
  - 数据结构
  - 图
  - 图搜索
---

# Graphs and Graph Search

> [!info] 课件来源
> 本笔记根据 [[课件/7 - Graphs and Graph Search.pdf]]（共 115 页）整理，按课件的四部分展开：图的表示、图搜索、广度优先搜索、深度优先搜索。标为“补充”的内容是为理解而展开的说明，课件没有逐页给出。

约定：$n=\lvert V\rvert$，$m=\lvert E\rvert$，$\lg$ 表示以 $2$ 为底的对数。有向图中 $N_G^+(v)$ 是 $v$ 的出邻点集，$N_G^-(v)$ 是入邻点集；无向图中两者相同，统称 $N_G(v)$。对顶点集合 $U$，记 $N_G^+(U)=\bigcup_{v\in U}N_G^+(v)$。

## 1 图与关系

课件：[[课件/7 - Graphs and Graph Search.pdf#page=3|p3–9]]

### 1.1 图作为关系的抽象

图（graph，也称网络 network）是计算机科学中最重要的抽象之一，用来表示事物之间的关系，从数学对象、人物、事件到分子都可以建模。

- **社交网络**：谁最受欢迎？最大的“团”（clique）是什么？我是否认识某个认识 X 的人？网络的“直径”是多少？
- **交通网络**：从纽约到洛杉矶的最短路线是什么？能否避开收费公路或州道？考虑拥堵时，从波士顿到亚特兰大的预计行驶时间是多少？
- **流网络**：是否可能每天向巴黎输送 100 万立方米天然气？从阿塞拜疆到意大利的最大输气量是多少？
- **其他例子**：课程先修关系图（有向无环图）、网页链接图、蛋白质相互作用图、神经网络、语义网络。

这些问题分别对应可达性、最短路、连通性、最大流、拓扑排序等图算法。

### 1.2 记号与基本操作

图记为 $G=(V,E)$。有向图的边是有序对 $(u,v)$，无向图的边是无序对 $\{u,v\}$。

- $N_G^+(v)=\{u:(v,u)\in E\}$ 是 $v$ 的出邻点；$N_G^-(v)=\{u:(u,v)\in E\}$ 是入邻点。
- 有向图中顶点 $v$ 的出度 $d_G^+(v)=\lvert N_G^+(v)\rvert$。
- 无向图中一条边 $\{u,v\}$ 同时出现在 $u$ 和 $v$ 的邻接表中。

对图 $G=(V,E)$，常见操作包括：

- 对所有顶点 $v\in V$ 映射一个函数；
- 对所有边 $(u,v)\in E$ 映射一个函数；
- 对某个顶点 $v$ 的入邻点或出邻点映射一个函数；
- 求顶点 $v$ 的度；
- 判断边 $(u,v)$ 是否属于 $E$；
- 插入或删除一个**孤立顶点**；
- 插入或删除一条边。

课件假设只删除孤立顶点。若顶点关联了边，必须先删除这些边，再删除顶点。

图的**密度（density）**是顶点数与边数的关系。稀疏图（$m\ll n^2$）与稠密图（$m=\Theta(n^2)$）适合不同的表示；同一操作在不同表示下的成本可能相差很大。

### 1.3 表示方法总览

课件重点介绍三种适合并行算法的表示：

1. **边集（edge sets）**：$G=(V\ \mathrm{set},(V\times V)\ \mathrm{set})$；
2. **邻接表（adjacency tables）**：$G=(V\times(V\ \mathrm{set}))\ \mathrm{table}$；
3. **邻接序列（adjacency sequences）**：$G=(\mathrm{int}\ \mathrm{seq})\ \mathrm{seq}$，适用于顶点可枚举的图。

此外还有邻接链表（adjacency list）、邻接矩阵（adjacency matrix）、邻接数组（adjacency array）和边列表（edge list）。下面按“操作—成本”逐类比较。

## 2 图的表示

### 2.1 边集 Edge Sets

课件：[[课件/7 - Graphs and Graph Search.pdf#page=10|p10–13]]

最简单的表示直接沿用图的定义：

$$
G=(V\ \mathrm{set},\ (V\times V)\ \mathrm{set}).
$$

$V\ \mathrm{set}$ 是顶点集，$(V\times V)\ \mathrm{set}$ 是有向边集。顶点取自某个全集（例如整数或字符串），边集是 $V\times V$ 的子集。例如

$$
\{(\text{Alice},\text{Bob}),(\text{Alice},\text{Arthur}),(\text{Bob},\text{Alice}),(\text{Bob},\text{Arthur}),(\text{Arthur},\text{Josefa}),(\text{Arthur},\text{Bob}),(\text{Arthur},\text{Alice}),(\text{Josefa},\text{Arthur})\}.
$$

集合可以用链表、数组、树或哈希表实现。课件假设用**平衡树**实现集合，因此集合操作的成本是对数级的。边集表示的成本规格如下（$n=\lvert V\rvert$，$m=\lvert E\rvert$）：

| 操作 | Work | Span |
| --- | --- | --- |
| 对所有顶点 $v\in V$ 映射函数 | $\Theta(n)$ | $\Theta(\lg n)$ |
| 对所有边 $(u,v)\in E$ 映射函数 | $\Theta(m)$ | $\Theta(\lg n)$ |
| 对某顶点 $v$ 的邻居映射函数 | $\Theta(m)$ | $\Theta(\lg n)$ |
| 求某顶点 $v$ 的度 | $\Theta(m)$ | $\Theta(\lg n)$ |
| 判断边 $(u,v)\in E$ | $\Theta(\lg n)$ | $\Theta(\lg n)$ |
| 插入或删除顶点 | $\Theta(\lg n)$ | $\Theta(\lg n)$ |
| 插入或删除边 | $\Theta(\lg n)$ | $\Theta(\lg n)$ |

要点：

- **邻居与度很贵**：边集只保存“边”这一层，要找 $v$ 的邻居或度，必须扫描全部 $m$ 条边，用谓词筛出与 $v$ 关联的边，所以 Work 为 $\Theta(m)$。
- **边查询便宜**：在平衡树中查找一条边只需 $\Theta(\lg m)$，课件写成 $\Theta(\lg n)$。
- **插入/删除顶点**：只在顶点孤立时才能 $\Theta(\lg n)$ 完成；否则要先删除所有关联边。
- **$\lg m$ 与 $\lg n$**：对简单图，$m\le n(n-1)/2=O(n^2)$，所以 $\lg m=O(\lg n)$；若无孤立顶点，$n\le 2m$，所以 $\lg n=O(\lg m)$，两者同阶（课后习题 1）。

边集表示的邻居操作是 $\Theta(m)$，对稀疏图也不够快，因此需要按顶点组织邻接关系。

### 2.2 邻接表 Adjacency Tables

课件：[[课件/7 - Graphs and Graph Search.pdf#page=14|p14–16]]

**邻接表（adjacency table）**把每个顶点映射到它的出邻点集合：

$$
G=(V\times(V\ \mathrm{set}))\ \mathrm{table}.
$$

表项是（键，值）对：键是顶点标签，值是集合（所有出邻点标签）或表（邻点标签到边值的映射）。课件假设表和集合都用平衡树实现。

| 操作 | Work | Span |
| --- | --- | --- |
| 对所有顶点 $v\in V$ 映射函数 | $\Theta(n)$ | $\Theta(\lg n)$ |
| 对所有边 $(u,v)\in E$ 映射函数 | $\Theta(m)$ | $\Theta(\lg n)$ |
| 对某顶点 $v$ 的邻居映射函数 | $\Theta(\lg n+d_G(v))$ | $\Theta(\lg n)$ |
| 求某顶点 $v$ 的度 | $\Theta(\lg n)$ | $\Theta(\lg n)$ |
| 判断边 $(u,v)\in E$ | $\Theta(\lg n)$ | $\Theta(\lg n)$ |
| 插入或删除顶点 | $\Theta(\lg n)$ | $\Theta(\lg n)$ |
| 插入或删除边 | $\Theta(\lg n)$ | $\Theta(\lg n)$ |

要点：

- 先在表中用 $\Theta(\lg n)$ 找到顶点 $v$ 对应的邻点集合，再在集合上映射函数；集合大小为 $d_G(v)$，所以总 Work 为 $\Theta(\lg n+d_G(v))$。
- 一旦把邻点集合取出来，就可以对邻点并行应用常数 Work 的函数，Work 为 $O(d_G(v))$，Span 为 $O(\lg d_G(v))$。
- 求度只需取集合大小；判断边只需在 $v$ 的邻点集合中查找，$\Theta(\lg n)$。
- 插入/删除边是 $\Theta(\lg n)$；插入/删除孤立顶点也是 $\Theta(\lg n)$。
- 与边集相比，邻居操作从 $\Theta(m)$ 降到 $\Theta(\lg n+d_G(v))$，代价是每个顶点要维护一个集合。
- 课件把“对所有边映射”写成 $\Theta(m)$：遍历所有顶点的邻接集合共有 $n+m$ 项；在无孤立顶点时 $n=O(m)$，所以与 $\Theta(m)$ 同阶。

### 2.3 邻接序列 Adjacency Sequences

课件：[[课件/7 - Graphs and Graph Search.pdf#page=17|p17–22]]

对**可枚举图（enumerable graph）**，顶点编号为 $V=\{0,1,\ldots,n-1\}$。因为序列就是定义域为 $\{0,\ldots,n-1\}$ 的表，可以用序列同时表示“表”和“集合”：

$$
G=(\mathrm{int}\ \mathrm{seq})\ \mathrm{seq}.
$$

外层序列长度为 $n$，第 $i$ 个内层序列是顶点 $i$ 的出邻点序列，长度为 $d_G(i)$。访问第 $i$ 个顶点只需 $\Theta(1)$ Work，这是相对邻接表的最大优势。

课件假设用**持久化数组序列**实现，成本规格如下：

| 操作 | Work | Span |
| --- | --- | --- |
| 对所有顶点 $v\in V$ 映射函数 | $\Theta(n)$ | $\Theta(1)$ |
| 对所有边 $(u,v)\in E$ 映射函数 | $\Theta(n+m)$ | $\Theta(1)$ |
| 对某顶点 $v$ 的邻居映射函数 | $\Theta(d_G(v))$ | $\Theta(1)$ |
| 求某顶点 $v$ 的度 | $\Theta(1)$ | $\Theta(1)$ |
| 判断边 $(u,v)\in E$ | $\Theta(d_G(u))$ | $\Theta(\lg d_G(u))$ |
| 插入或删除顶点 | $\Theta(n)$ | $\Theta(1)$ |
| 插入或删除边 | $\Theta(n)$ | $\Theta(1)$ |

要点：

- $G[v]$ 是 $v$ 的出邻点序列，随机访问 $\Theta(1)$；对邻居映射函数 $\Theta(d_G(v))$ Work、$\Theta(1)$ Span。
- 判断边 $(u,v)$ 要在 $G[u]$ 中扫描/并行查找，Work 为 $\Theta(d_G(u))$，Span 为 $\Theta(\lg d_G(u))$。
- 持久化实现下，插入/删除一条边要复制某个内层序列，最坏长度 $n$，所以 Work 为 $\Theta(n)$、Span 为 $\Theta(1)$。若用单线程序列（stseq），更新可降到 $\Theta(1)$。
- 插入/删除顶点要复制外层序列，Work 为 $\Theta(n)$、Span 为 $\Theta(1)$。
- 内存为 $\Theta(n+m)$，比邻接矩阵的 $\Theta(n^2)$ 更适合稀疏图；课件问“大图怎么办”，答案就是用邻接序列而不是矩阵。

**邻接链表（adjacency list）**是邻接序列的一个特例：内层序列用链表实现。经典实现用一个长度为 $n$ 的数组 $A$，$A[i]$ 指向顶点 $i$ 的出邻点链表；无向图的每条边会同时出现在两个端点的链表中。它是传统的顺序算法表示，但遍历一个顶点的邻接链表所需 Span 与它的度成正比，几乎不暴露并行性。

**混合表示**：可以让外层是表、内层是序列，或外层是序列、内层是集合，但不能让内外层同时都是序列。内层用序列的好处是给一个顶点的出边定义了顺序，某些算法需要这个顺序。

### 2.4 邻接矩阵 Adjacency Matrices

课件：[[课件/7 - Graphs and Graph Search.pdf#page=23|p23–25]]

假设顶点编号为 $0,1,\ldots,n-1$（或 $1,\ldots,n$）。邻接矩阵是一个 $n\times n$ 的布尔矩阵，位置 $(i,j)$ 为 $1$ 当且仅当 $(i,j)\in E$，否则为 $0$。无向图的矩阵是对称的，对角线为 $0$。

矩阵可以表示为“布尔序列的序列”：

$$
G=(\mathrm{bool}\ \mathrm{seq})\ \mathrm{seq}.
$$

外层序列和每个内层序列长度都为 $n$。成本规格如下（数组序列模型）：

| 操作 | Work | Span |
| --- | --- | --- |
| 对所有顶点 $v\in V$ 映射函数 | $\Theta(n)$ | $\Theta(1)$ |
| 对所有边 $(u,v)\in E$ 映射函数 | $\Theta(n^2)$ | $\Theta(1)$ |
| 对某顶点 $v$ 的邻居映射函数 | $\Theta(n)$ | $\Theta(1)$ |
| 求某顶点 $v$ 的度 | $\Theta(n)$ | $\Theta(\lg n)$ |
| 判断边 $(u,v)\in E$ | $\Theta(1)$ | $\Theta(1)$ |
| 插入或删除顶点 | $\Theta(n^2)$ | $\Theta(1)$ |
| 插入或删除边 | $\Theta(n)$ | $\Theta(1)$ |

要点：

- 判断边是否存在只需一次随机访问，$\Theta(1)$。
- 找邻居或度要扫描一整行，$\Theta(n)$；度是对一行求和，Span 为 $\Theta(\lg n)$。
- 插入/删除顶点要重建 $n$ 行，$\Theta(n^2)$；插入/删除边要复制一行，$\Theta(n)$。
- 邻接矩阵适合稠密图；稀疏图会浪费 $\Theta(n^2)$ 内存，且“对所有边映射”要扫描整个矩阵，$\Theta(n^2)$。

### 2.5 其他表示与带权图

课件：[[课件/7 - Graphs and Graph Search.pdf#page=26|p26–28]]

- **邻接数组（adjacency array）**：用一个偏移数组记录每个顶点的邻居在扁平邻居数组中的起始位置，所有邻居连续存放。例如顶点 $0,1,2,3$ 的邻居分别为 $\langle2,3\rangle,\langle3\rangle,\langle0,3\rangle,\langle0,1,2\rangle$ 时，偏移数组为 $\langle0,2,3,5,8\rangle$，扁平邻居数组为 $\langle2,3,3,0,3,0,1,2\rangle$。邻居访问是 $\Theta(1)$ 定位加 $\Theta(d)$ 遍历，内存 $\Theta(n+m)$。
- **边列表（edge list）**：直接存边的序列，例如 $\langle(0,2),(0,3),(1,3),(2,0),(2,3),(3,0),(3,1),(3,2)\rangle$。实现简单，但找邻居要扫描全部边，$\Theta(m)$。

**带权图/边标记图（weighted / edge-labeled graph）**是三元组

$$
G=(E,V,w),\qquad w:E\to L,
$$

（课件按 $(E,V,w)$ 的顺序写。）其中 $w$ 把每条边映射到标签（权值），$L$ 是标签集合。三种并行友好的表示都可以扩展为存“边值”：

- **边表（edge table）**：$W=\{(0,2)\mapsto0.7,\ (0,3)\mapsto-1.5,\ (2,3)\mapsto-2.0,\ (3,1)\mapsto3.0\}$；
- **邻接表（adjacency table）**：每个顶点映射到“邻点 $\mapsto$ 权值”的表；
- **邻接序列（adjacency sequence）**：
$$
G=\langle\langle(2,0.7),(3,-1.5)\rangle,\ \langle\,\rangle,\ \langle(3,-2.0)\rangle,\ \langle(1,3.0)\rangle\rangle.
$$

矩阵表示也可以存权值（不存在的边存 $\infty$），但课件重点放在前三种表示上。带权图的最短路问题不再是 BFS：非负权可以用 Dijkstra，含负权则需要 Bellman–Ford 等算法；本讲只讨论无权 BFS。

## 3 图搜索

课件：[[课件/7 - Graphs and Graph Search.pdf#page=30|p30–36]]

### 3.1 源、已访问集合与前沿

**源（source）**是搜索的起点，可以是一个顶点 $s$，也可以是一个顶点集合。图搜索从源出发，迭代地访问已访问顶点的未访问邻居。

**已访问顶点（visited vertices）**是已经访问过的顶点，记作集合 $X$。搜索要避免重复访问。

对图 $G=(V,E)$ 和已访问集合 $X\subset V$，**前沿（frontier）**是 $X$ 的未访问出邻点：

$$
F=N_G^+(X)\setminus X.
$$

$F$ 中的每个顶点称为**已发现（discovered）**顶点。搜索过程中，顶点被分成三部分：

1. 已访问 $X$；
2. 前沿 $F$（已发现但未访问）；
3. 其余未发现顶点。

图搜索的本质就是不断“访问前沿中的一些顶点”，直到前沿为空。网页浏览可以类比：从当前页面出发，沿着链接发现新页面。

### 3.2 通用图搜索

**算法（Graph Search, Single Source）**（课件第 32 页）：

$$
\begin{aligned}
&\mathit{graphSearch}(G,s)= \\
&\quad \mathbf{let}\\
&\qquad \mathit{explore}\ X\ F = \\
&\qquad\quad \mathbf{if}\ (\lvert F\rvert=0)\ \mathbf{then}\ X\\
&\qquad\quad \mathbf{else}\\
&\qquad\qquad \mathbf{let}\\
&\qquad\qquad\quad \mathbf{choose}\ U\subseteq F\ \text{such that}\ \lvert U\rvert\ge 1\\
&\qquad\qquad\quad \mathit{visit}\ U\\
&\qquad\qquad\quad X=X\cup U\\
&\qquad\qquad\quad F=N_G^+(X)\setminus X\\
&\qquad\qquad \mathbf{in}\ \mathit{explore}\ X\ F\ \mathbf{end}\\
&\quad \mathbf{in}\ \mathit{explore}\ \{\}\ \{s\}\ \mathbf{end}
\end{aligned}
$$

流程：

1. 初始时 $X=\{\}$，$F=\{s\}$；
2. 若前沿为空，返回已访问集合 $X$；
3. 否则从前沿中选一个非空子集 $U$，访问 $U$；
4. 把 $U$ 并入 $X$，重新计算前沿 $F=N_G^+(X)\setminus X$；
5. 递归继续，直到前沿为空。

算法没有规定 $U$ 怎么选，因此它是“通用”的：不同的选择策略产生不同的图搜索算法。

### 3.3 通用性：BFS、DFS 与 PFS

- 选 $U=F$（每轮访问整个前沿）得到**广度优先搜索（BFS）**。
- 选 $U$ 为“最近加入前沿的单个顶点”得到**深度优先搜索（DFS）**。
- 按某种优先级选 $U$ 中优先级最高的顶点（或所有最高优先级顶点）得到**优先搜索（priority-first search, PFS）**。

**PFS** 给前沿中每个顶点赋一个优先级；当一个顶点的入邻点被访问时，它的优先级可以改变。每轮可以选择：

- 优先级最高的一个顶点；
- 所有优先级最高的顶点；
- 接近最高优先级的一组顶点，例如前 $k$ 个。

Dijkstra 算法、A* 等都可以看作 PFS 的特例（补充）。

### 3.4 可达性与图搜索树

**定义（可达）**：若图 $G$（有向或无向）中存在从 $u$ 到 $v$ 的路径，则称 $v$ 从 $u$ 可达。

**问题（图可达性问题）**：给定 $G=(V,E)$ 和 $v\in V$，返回所有从 $v$ 可达的顶点 $U\subseteq V$。

**定理（图搜索解决可达性）**：$\mathit{graphSearch}(G,s)$ 恰好返回 $G$ 中从 $s$ 可达的顶点集合，并且无论每轮如何选择 $U$，都在至多 $\lvert V\rvert$ 轮内完成。

证明（补充）：记 $X_i$ 为第 $i$ 轮开始时的已访问集合。

- **可靠性**：初始 $s$ 可达；若 $X$ 中顶点都可达，则 $N_G^+(X)$ 中的顶点也都可达；因此访问的顶点都可从 $s$ 到达。
- **完备性**：设 $v$ 从 $s$ 可达，$d=\delta_G(s,v)$ 是最短距离。对 $d$ 归纳证明 $v$ 会在第 $d+1$ 轮或更早被访问。$d=0$ 时 $s\in X_1$。若 $d>0$，最短路径上 $v$ 的前驱 $u$ 满足 $\delta_G(s,u)=d-1$，由归纳假设 $u\in X_d$；于是 $v\in N_G^+(X_d)$。若 $v\notin X_d$，则 $v\in F_d$，下一轮被访问；若已访问则更早完成。
- **终止**：若前沿为空而仍有可达顶点未访问，取从 $s$ 到该顶点的最短路径上第一个未访问顶点，它的前驱已访问，因此它应在前沿中，矛盾。所以前沿为空时 $X$ 恰好是可达集。
- **轮数**：最短路径是简单路径，边数至多 $\lvert V\rvert-1$，所以至多 $\lvert V\rvert$ 轮。

**定义（图搜索树）**：图 $G=(V,E)$ 的一次图搜索执行对应一棵有根树，顶点集为已访问顶点 $X\subseteq V$，边集 $E'\subseteq E$，满足：

- 源 $s$ 是根，没有父顶点；
- 每个 $v\in X\setminus\{s\}$ 有一个父顶点 $u$，$u$ 在 $v$ 被访问时已经在 $X$ 中，且 $(u,v)\in E$。

$u$ 称为 $v$ 的“责任顶点（blame vertex）”。同一张图、同一源，不同的 $U$ 选择会产生不同的搜索树。

## 4 广度优先搜索

课件：[[课件/7 - Graphs and Graph Search.pdf#page=38|p38–75]]

### 4.1 距离与 BFS 的定义

对源 $s$，顶点 $v$ 的**距离（distance）**是从 $s$ 到 $v$ 的最短路径上的边数，记作 $\delta_G(s,v)$。BFS 的第 $i$ **层（level）**由所有距离为 $i$ 的顶点组成。

**定义（广度优先搜索）**：BFS 按距离递增的顺序“向外”探索图。更精确地说，对所有距离 $i<j$，距离为 $i$ 的顶点都在距离为 $j$ 的顶点之前被访问。

BFS 可用于：

- 连通性（connectedness）；
- 可达性（reachability）；
- 无权最短路（shortest path）；
- 直径（diameter）；
- 二分性（bipartiteness）。

对有向图只考虑出边；对无向图两条方向都考虑。

### 4.2 顺序 BFS

**算法（Sequential BFS: Reachability）**（课件第 41 页）：

$$
\begin{aligned}
&\mathit{BFSReach}(G=(V,E),s)= \\
&\quad \mathbf{let}\ \mathit{explore}\ X\ F\ i = \\
&\qquad \mathbf{if}\ (\lvert F\rvert=0)\ \mathbf{then}\ (X,i)\\
&\qquad \mathbf{else}\ \mathbf{let}\\
&\qquad\quad (u,j)=\arg\min_{(v,k)\in F} k\\
&\qquad\quad X=X\cup\{u\}\\
&\qquad\quad F=F\setminus\{(u,j)\}\\
&\qquad\quad F=F\cup\{(v,j+1):v\in N_G^+(u)\mid v\notin X\land (v,\_)\notin F\}\\
&\qquad \mathbf{in}\ \mathit{explore}\ X\ F\ j\ \mathbf{end}\\
&\quad \mathbf{in}\ \mathit{explore}\ \{\}\ \{(s,0)\}\ 0\ \mathbf{end}
\end{aligned}
$$

要点：

- 前沿中的每个元素是“顶点—距离”对 $(v,k)$；为了保证按距离顺序访问，每轮取距离最小的元素 $(u,j)$。
- 访问 $u$ 后把它从 $F$ 删除，并把 $u$ 的未访问、且不在前沿中的出邻点以距离 $j+1$ 加入 $F$。
- 条件 $(v,\_)\notin F$ 表示 $v$ 不能已经在前沿中；否则会产生重复。
- `argmin` 可用优先队列实现：插入和删除最小元都是 $O(\lg n)$ Work/Span。

**前沿的更好实现**：由于 BFS 只按距离递增访问，插入前沿的顶点距离不会小于前沿中已有的距离，优先级是单调递增的。因此不需要一般优先队列，用一个简单的**先进先出队列（FIFO queue）**即可：

- 队尾入队、队头出队都是 $O(1)$ Work/Span；
- 每轮弹出队头 $u$ 并标记访问，然后检查 $u$ 的所有出邻点；未访问的加入队尾；
- 不变量：距离较小的顶点离队头更近。

**顺序 BFS 的成本**：

- 已访问集合用长度为 $n$ 的布尔数组表示，初始化为 false，访问时置 true。因为只线性使用，可以用**易失数组（ephemeral array）**，查找和更新都是 $O(1)$。
- 初始化 $\Theta(n)$。
- 每个可达顶点最多入队一次、出队一次，总 $O(n)$。
- 每条从可达顶点出发的边恰好被检查一次，总 $O(m)$。
- 因此总 Work 为

$$
W_{\mathrm{BFS}}(n,m)=O(n+m).
$$

顺序算法没有并行性，Span 也是 $O(n+m)$（补充）。

### 4.3 并行 BFS

**算法（Parallel BFS: Reachability）**（课件第 49 页）：

$$
\begin{aligned}
&\mathit{BFSReach}(G=(V,E),s)= \\
&\quad \mathbf{let}\ \mathit{explore}\ X\ F\ i = \\
&\qquad \mathbf{if}\ (\lvert F\rvert=0)\ \mathbf{then}\ (X,i-1)\\
&\qquad \mathbf{else}\ \mathbf{let}\\
&\qquad\quad X=X\cup F\\
&\qquad\quad F=N_G^+(F)\setminus X\\
&\qquad \mathbf{in}\ \mathit{explore}\ X\ F\ (i+1)\ \mathbf{end}\\
&\quad \mathbf{in}\ \mathit{explore}\ \{\}\ \{s\}\ 0\ \mathbf{end}
\end{aligned}
$$

这是通用图搜索中“每轮访问整个前沿”的实例：

- 第 $i$ 轮的前沿 $F_i$ 恰好是距离为 $i$ 的顶点；
- 访问整个前沿后，$X$ 变成距离 $<i+1$ 的顶点；
- 新前沿 $F_{i+1}=N_G^+(F_i)\setminus X$ 是距离为 $i+1$ 的顶点。

返回的 $i-1$ 是最后一个非空前沿的距离，即最大距离。

**引理（Parallel BFS and Distances）**：在 $\mathit{BFSReach}(G,s)$ 中，每次调用 $\mathit{explore}$（第 3 行）开始时，若当前轮次为 $i$，则

$$
X=X_i=\{v\in V:\delta_G(s,v)<i\},\qquad
F=F_i=\{v\in V:\delta_G(s,v)=i\}.
$$

证明（对层数 $i$ 归纳）：

- **基础 $i=0$**：$X_0=\{\}$，$F_0=\{s\}$。只有 $s$ 到自己的距离为 $0$，没有顶点距离小于 $0$。
- **归纳步**：假设 $X_i,F_i$ 正确。访问前沿后 $X_{i+1}=X_i\cup F_i$，即所有距离 $<i+1$ 的顶点。新前沿为 $F_{i+1}=N_G^+(F_i)\setminus X_{i+1}$：
  - $F_i$ 中顶点距离恰为 $i$，它们的出邻点距离至多 $i+1$；
  - 从 $N_G^+(F_i)$ 中删去 $X_{i+1}$ 后，剩下的正是未访问的、距离恰为 $i+1$ 的顶点；
  - 距离为 $i+1$ 的顶点必有最短路前驱在 $F_i$ 中，所以不会被漏掉。

**终止性**：对任意 $v$，$\delta_G(s,v)<\lvert V\rvert$（最短路是简单路径），所以算法至多 $\lvert V\rvert$ 轮后前沿为空（课件第 55 页）。

### 4.4 并行 BFS 的成本

课件用**基于树的集合与表**表示主要数据结构，并假设顶点可比较（全序）。以下把 $N_G(F)$ 理解为出邻点的并，即 $N_G^+(F)$。关键操作是：

$$
X'=X\cup F,\qquad N=N_G(F),\qquad F'=N\setminus X'.
$$

它们的成本取决于前沿大小 $\lvert F\rvert$ 和前沿的出边数。定义

$$
\lVert F\rVert=\sum_{v\in F}\bigl(1+d_G^+(v)\bigr),
$$

即前沿的顶点数加上前沿的出边数。

**基于树的集合操作成本**（课件第 59 页）：对大小分别为 $n_s,m_s$ 的集合 $A_1,A_2$，交集、差集、并集的成本为

$$
W=O\Bigl(m_s\lg\Bigl(1+\frac{n_s}{m_s}\Bigr)\Bigr),\qquad
S=O(\lg(n_s+m_s)),
$$

其中 $n_s=\max(\lvert A_1\rvert,\lvert A_2\rvert)$，$m_s=\min(\lvert A_1\rvert,\lvert A_2\rvert)$（假设集合非空；空集的情形成本为 $0$）。

逐轮成本：

| 操作 | Work | Span |
| --- | --- | --- |
| $X\cup F$ | $O(\lvert F\rvert\lg n)$ | $O(\lg n)$ |
| $N\setminus X'$ | $O(\lVert F\rVert\lg n)$ | $O(\lg n)$ |
| $N_G(F)$ | $O(\lVert F\rVert\lg n)$ | $O(\lg^2 n)$ |

解释：

- $X\cup F$：把 $\lvert F\rvert$ 个元素插入大小为 $n$ 的树，Work $O(\lvert F\rvert\lg n)$，Span $O(\lg n)$。
- $N\setminus X'$：$N$ 的大小至多 $\lVert F\rVert$，$X'$ 的大小至多 $n$，差集 Work $O(\lVert F\rVert\lg n)$，Span $O(\lg n)$。
- $N_G(F)$：先做 $\operatorname{Table.restrict}\ G\ F$，Work $O(\lvert F\rvert\lg n)$；再对得到的“邻点集合的集合”做 $\operatorname{Table.reduce}\ \operatorname{Set.Union}\ \{\}$。每个并集的 Span 为 $O(\lg n)$，归约树深度为 $O(\lg n)$，所以总 Span 为 $O(\lg^2 n)$。

**Reduce 引理**（课件第 61–63 页）：设 $R(\operatorname{reduce}\ f\ \mathit{id}\ S)$ 是归约树中所有函数应用 $f(a,b)$ 的集合。则

$$
\begin{aligned}
W(\operatorname{reduce}\ f\ \mathit{id}\ S)&=O\Bigl(\lvert S\rvert+\sum_{f(a,b)\in R(\operatorname{reduce}\ f\ \mathit{id}\ S)}W(f(a,b))\Bigr),\\
S(\operatorname{reduce}\ f\ \mathit{id}\ S)&=O\Bigl(\lg\lvert S\rvert\cdot\max_{f(a,b)\in R(\operatorname{reduce}\ f\ \mathit{id}\ S)}S(f(a,b))\Bigr).
\end{aligned}
$$

若 $f:\alpha\times\alpha\to\alpha$ 满足：存在单调的规模度量 $s:\alpha\to\mathbb R_+$，使得对任意 $x,y$

$$
s(f(x,y))\le s(x)+s(y),\qquad
W(f(x,y))\le c_f\bigl(s(x)+s(y)\bigr),
$$

则

$$
W(\operatorname{reduce}\ f\ \mathit{id}\ S)=O\Bigl(\lg\lvert S\rvert\sum_{x\in S}(1+s(x))\Bigr).
$$

在 BFS 中，$\alpha$ 是集合类型，$f=\operatorname{Set.Union}$，$s$ 是集合大小。并集的大小不超过两个集合大小之和，并集的 Work 与集合大小成正比，所以引理适用：

$$
W\bigl(\operatorname{Table.reduce}\ \operatorname{Set.Union}\ \{\}\ G_F\bigr)
=O\Bigl(\lg n\cdot\sum_{v\mapsto N(v)\in G_F}(1+\lvert N(v)\rvert)\Bigr)
=O(\lg n\cdot\lVert F\rVert).
$$

**总成本**（课件第 64–65 页）：

- 每个可达顶点恰好出现在某一轮的前沿中一次；
- 每条从可达顶点出发的边恰好被处理一次；
- 每访问一个顶点或一条边，成本为 $O(\lg n)$；课件记 $W_v=W_e=O(\lg n)$，并把总成本写成

$$
W_{\mathrm{BFS}}(n,m)=W_v n+W_e m.
$$

代入后得到

$$
W_{\mathrm{BFS}}(n,m)=O(n\lg n+m\lg n)=O(m\lg n).
$$

这里 $n\lg n=O(m\lg n)$ 是因为对可达的连通部分有 $m\ge n-1$，即 $n=O(m)$；若图不连通，把 $n$ 换成可达顶点数即可。

- Span 为

$$
S_{\mathrm{BFS}}(n,m,d)=O(d\lg^2 n),
$$

其中 $d$ 是层数（最大距离）。最坏情况下 $d\in O(n)$，例如一条长链，此时 BFS 的 Span 是 $O(n\lg^2 n)$，并不比顺序算法好多少——课件的说法是“BFS is sequential”。

### 4.5 无权最短路与 BFS 树

**算法（Unweighted Shortest Paths）**（课件第 66 页）：

$$
\begin{aligned}
&\mathit{BFSDistance}(G=(V,E),s)= \\
&\quad \mathbf{let}\ \mathit{explore}\ X\ F\ i = \\
&\qquad \mathbf{if}\ (\lvert F\rvert=0)\ \mathbf{then}\ (X,i-1)\\
&\qquad \mathbf{else}\ \mathbf{let}\\
&\qquad\quad X=X\cup\{v\mapsto i:v\in F\}\\
&\qquad\quad F=N_G^+(F)\setminus\operatorname{domain}(X)\\
&\qquad \mathbf{in}\ \mathit{explore}\ X\ F\ (i+1)\ \mathbf{end}\\
&\quad \mathbf{in}\ \mathit{explore}\ \{\}\ \{s\}\ 0\ \mathbf{end}
\end{aligned}
$$

这里 $X$ 不再只是“已访问集合”，而是一个表，把每个已访问顶点映射到它的距离。返回的 $X$ 就是距离表：$X[v]=\delta_G(s,v)$。

**定理（BFS Tree Gives Shortest Paths）**：给定 BFS 的图搜索树，树中从任意顶点 $v$ 到源 $s$ 的路径反向，就是 $G$ 中从 $s$ 到 $v$ 的最短路径。

证明（补充）：BFS 树中 $v$ 的父顶点在距离上一层；沿树向上走到 $s$ 的边数等于 $v$ 的 BFS 距离。若存在更短路径，BFS 会在更小层发现 $v$，矛盾。

BFS 树可能不唯一：每个顶点可以选择任意一个距离比它小 $1$ 的入邻点作为父顶点。在无权图中，BFS 树就是**最短路树（shortest-path tree）**，它包含从源到每个可达顶点的一条最短路。

**记录父顶点**（课件第 68–69 页）：

- **后处理**：先算出距离表，再对每个 $v$ 在 $N^-(v)$ 中找一个距离为 $\delta(v)-1$ 的顶点作为父顶点。
- **边表合并**：对每个前沿顶点 $v\in F$，生成表 $\{u\mapsto v:u\in N(v)\}$，表示“邻点 $u$ 的候选父顶点是 $v$”。把这些表合并到 $X$；若 $u$ 有多个候选父顶点，任选一个。

**算法（BFS Tree with Sequences）**（课件第 70 页）：

$$
\begin{aligned}
&\mathit{BFSTree}(G,s)= \\
&\quad \mathbf{let}\\
&\qquad \mathit{explore}(X,F)= \\
&\qquad\quad \mathbf{if}\ (\lvert F\rvert=0)\ \mathbf{then}\ X\\
&\qquad\quad \mathbf{else}\ \mathbf{let}\\
&\qquad\qquad (*\ \text{Visit }F\ *)\\
&\qquad\qquad f(v)=\langle (u,\mathrm{Some}\ v):u\in G[v]\mid X[u]=\mathrm{None}\rangle\\
&\qquad\qquad N=\operatorname{Seq.flatten}\langle f(v):v\in F\rangle\\
&\qquad\qquad X=\operatorname{Seq.inject}\ X\ N\\
&\qquad\qquad F=\langle u:(u,v)\in N\mid X[u]=v\rangle\\
&\qquad\quad \mathbf{in}\ \mathit{explore}(X,F)\ \mathbf{end}\\
&\qquad X=\langle \mathrm{None}:v\in\langle0,\ldots,\lvert G\rvert-1\rangle\rangle\\
&\qquad X=\operatorname{Seq.update}\ X\ (s,\mathrm{Some}\ s)\\
&\quad \mathbf{in}\ \mathit{explore}(X,\{s\})\ \mathbf{end}
\end{aligned}
$$

解释：

- $X$ 是长为 $n$ 的序列，$X[v]=\mathrm{None}$ 表示未访问，$X[v]=\mathrm{Some}\ u$ 表示 $v$ 的父顶点是 $u$；源指向自己，$X[s]=\mathrm{Some}\ s$。
- 对每个前沿顶点 $v$，看它的出邻点 $u$：若 $u$ 未访问，生成候选对 $(u,\mathrm{Some}\ v)$，表示“$u$ 可以由 $v$ 发现”。
- 把所有 $f(v)$ 展平成 $N$，再用 $\operatorname{Seq.inject}$ 把 $N$ 中的“父顶点”信息写入 $X$。冲突时（同一个 $u$ 被多个 $v$ 发现），inject 只保留一个。
- 新前沿 $F$ 取 $N$ 中满足 $X[u]=v$ 的 $u$，即刚刚被发现的顶点。这里 $X[u]$ 实际存的是 $\mathrm{Some}\ v$，伪代码简写为 $v$。由于 inject 只保留一个父顶点，这一步也顺便保证每个新顶点只进入下一前沿一次。
- 源初始化为 $\mathrm{Some}\ s$，避免它被再次发现。

**成本**（课件第 75 页）：每轮中，第 8、9、10 行分别对应 flatten、inject 和新前沿构造，成本如下：

| 行 | Work | Span |
| --- | --- | --- |
| 8（$f(v)$ 与 flatten） | $O(\lVert F_i\rVert)$ | $O(\lg n)$ |
| 9（inject） | $O(\lVert F_i\rVert)$ | $O(1)$ |
| 10（新前沿 $F$） | $O(\lVert F_i\rVert)$ | $O(\lg n)$ |
| $d$ 轮合计 | $O(n+m)$ | $O(d\lg n)$ |

课件表中第 8、9 行简写为 $O(\lvert F_i\rvert)$；按实际处理的“前沿顶点及其出边”计，应为 $O(\lVert F_i\rVert)$，各轮求和后得到 $O(n+m)$。

> [!note] inject 与序列实现
> 课件第 75 页把第 9 行 inject 的 Work 记为 $O(\lvert F_i\rvert)$，总 Work 汇总为 $O(n+m)$。若严格按持久化数组序列的 inject 成本（需要复制长度为 $n$ 的 $X$），每轮还要加 $O(n)$，总 Work 会变成 $O(nd+m)$。课件的 $O(n+m)$ 对应“只更新 $N$ 中位置”的单线程序列（stseq）实现；4.6 节正是用 stseq 达到这个界。

### 4.6 用单线程序列实现 BFS

课件：[[课件/7 - Graphs and Graph Search.pdf#page=71|p71–75]]

对于可枚举图 $G=(V,E)$，$V=\{0,\ldots,n-1\}$，邻接序列 $G=(\mathrm{int}\ \mathrm{seq})\ \mathrm{seq}$ 在 BFS 期间不变，因此用普通的数组序列即可支持 $\Theta(1)$ 的邻居查找。例如课件第 72 页的图表示为

$$
G=\langle\langle1,2\rangle,\langle2,3,4\rangle,\langle4\rangle,\langle5,6\rangle,\langle3,6\rangle,\langle\,\rangle,\langle\,\rangle\rangle.
$$

- 已访问集合用长度为 $n$ 的**单线程序列（stseq）**标记；每次用 inject/update 标记访问，$O(1)$ Work。
- 每个顶点可以存一个布尔标记，也可以直接存父顶点标签；后者同时给出 BFS 树。
- BFS 只使用最新版本的已访问序列，所以 stseq 的“只对最新版本保证常数成本”正合适。

成本从基于树的集合版本

$$
W_{\mathrm{BFS}}=O(m\lg n),\qquad S_{\mathrm{BFS}}=O(d\lg^2 n)
$$

降为

$$
W_{\mathrm{BFS}}=O(n+m),\qquad S_{\mathrm{BFS}}=O(d\lg n).
$$

这是本讲最重要的工程结论之一：**表示的选择直接决定了并行 BFS 的成本**。

## 5 深度优先搜索

课件：[[课件/7 - Graphs and Graph Search.pdf#page=77|p77–114]]

### 5.1 动机：偏序、拓扑排序与 DAG

考虑“每学期只能选一门课”的课程安排：课程之间有先修关系，例如 A 必须在 B 之前修。可能的选课顺序就是图的**拓扑排序**。攀岩者的装备穿戴也有类似的先后顺序：一次只能做一件事，动作天然有序。

**有向无环图（directed acyclic graph, DAG）**是没有有向环的有向图。

**拓扑排序（topological sort）**：把 DAG 的顶点排成一个线性顺序 $v_1<v_2<\cdots<v_n$，使得对每条边 $(v_i,v_j)\in E$，都有 $i<j$。也就是说，排序尊重图中的先后关系。等价地，若 $u$ 从 $v$ 可达，则 $v$ 必须排在 $u$ 之前。

课件建议在拓扑排序时加入一个“开始”顶点 $s$，让它指向所有其他顶点。加入 $s$ 不改变拓扑排序的集合：$s$ 必须排在最前面，且它不对其他顶点施加额外约束。

**BFS 与 DFS 的对比**（课件第 82 页）：

| | BFS | DFS |
| --- | --- | --- |
| 探索方式 | 一层一层 | 一个顶点一个顶点，尽量深入 |
| 特点 | 增加宽度，不回溯 | 增加深度，走不通时回溯 |
| 可解决 | 可达性、连通性、生成树 | 可达性、连通性、生成树、拓扑排序 |
| 不适合 | 拓扑排序 | 无权最短路 |

课件第 83–84 页用同一张图演示两者的探索顺序：BFS 一圈一圈地扩展，DFS 则沿一条路径一直深入，走不通再回溯。

一个调度是否可行，取决于图中是否有环：有环就没有合法的先后顺序。BFS 不适合实现拓扑排序，DFS 才是自然的选择。

### 5.2 DFS 的基本算法

**算法（Depth-First Search）**（课件第 85 页）：

$$
\begin{aligned}
&\mathit{reachability}(G,s)= \\
&\quad \mathbf{let}\ \mathit{DFS}(X,v)= \\
&\qquad \mathbf{if}\ v\in X\ \mathbf{then}\ X\\
&\qquad \mathbf{else}\ \operatorname{iterate}\ \mathit{DFS}\ (X\cup\{v\})\ (N_G(v))\\
&\quad \mathbf{in}\ \mathit{DFS}(\{\},s)\ \mathbf{end}
\end{aligned}
$$

有向图把 $N_G(v)$ 换成 $N_G^+(v)$。

流程：

1. 若 $v$ 已访问，直接返回 $X$；
2. 否则把 $v$ 加入 $X$（发现并访问 $v$）；
3. 对 $v$ 的每个邻居，按某种顺序依次递归调用 $\mathit{DFS}$；
4. 所有邻居都处理完后，$v$ 的搜索结束（finish），返回到上一层。

**观察**（课件第 86 页）：

- `iterate` 是顺序的；集合是无序的，所以具体先访问哪个邻居取决于集合的实现。
- 进入顶点 $v$ 后，选择“第一条”边 $(v,w_1)$，递归调用 $\mathit{DFS}(X\cup\{v\},w_1)$。
- 当这次递归返回时，从 $w_1$ 可达的所有顶点都已被探索；返回的顶点集为
$$
X_1=X\cup\{v\}\cup\{\text{vertices reachable from }w_1\}.
$$
- 然后 `iterate` 选择下一条边 $(v,w_2)$ 继续。
- 当 `iterate` 结束时，
$$
X''=X\cup\{v\}\cup\{\text{vertices reachable from }v\}.
$$

**两色石子模型**（课件第 87 页）：把 DFS 想象成在森林中探路。

- **白石子**表示“已发现（discovered）”；
- **红石子**表示“已完成（finished）”，即该顶点没有未访问的邻居了。

为什么需要两种颜色？因为只用一个“已访问”标记无法区分“当前递归栈上的祖先”和“已经完成的顶点”。前者意味着**回边（back edge）**和环，后者不构成环。DFS 的时间戳正是这两种状态的精确化。

### 5.3 DFS 编号、DFS 树与边的分类

**DFS 编号（DFS numbers）**（课件第 88 页）：

- $t_1(v)$：顶点 $v$ 第一次被访问（拿到白石子）的时间，称为**发现时间**；
- $t_2(v)$：顶点 $v$ 完成（拿到红石子）的时间，称为**完成时间**。

课件示例：

| 顶点 | $t_1$ | $t_2$ |
| --- | --- | --- |
| s | 0 | 13 |
| a | 1 | 12 |
| b | 8 | 11 |
| c | 2 | 7 |
| d | 9 | 10 |
| e | 3 | 4 |
| f | 5 | 6 |

时间区间 $[t_1(v),t_2(v)]$ 满足“嵌套或不相交”：两个顶点的 DFS 区间不会部分重叠（补充，这是 DFS 的基本性质）。

**DFS 树**：DFS 过程中，若通过边 $(u,v)$ 第一次发现 $v$，则 $(u,v)$ 是**树边（tree edge）**。其余边是**非树边（non-tree edge）**，分为三类：

- **回边（back edge）**：$(u,v)$ 中 $v$ 是 $u$ 的祖先；
- **前向边（forward edge）**：$(u,v)$ 中 $v$ 是 $u$ 的后代（但不是树边）；
- **交叉边（cross edge）**：$v$ 既不是 $u$ 的祖先也不是后代。

**用 DFS 编号判断边型**（补充，回答课件第 91 页的问题）：对边 $(u,v)$，

- 若 $t_1(v)<t_1(u)<t_2(u)<t_2(v)$，即 $v$ 的区间包含 $u$ 的区间，则 $v$ 是 $u$ 的祖先，$(u,v)$ 是**回边**；
- 若 $t_1(u)<t_1(v)<t_2(v)<t_2(u)$，即 $u$ 的区间包含 $v$ 的区间，则 $v$ 是 $u$ 的后代，$(u,v)$ 是**前向边**（若是直接父子则为树边）；
- 若两个区间不相交（$t_2(v)<t_1(u)$ 或 $t_2(u)<t_1(v)$），则 $(u,v)$ 是**交叉边**。

无向图的 DFS 中没有交叉边：每条非树边都连向祖先，都是回边（补充）。

课件第 90 页的示例图用实线表示树边，用虚线标出回边、前向边和交叉边；第 91 页要求只用边两个端点的 DFS 编号来判断边型，上面的区间包含关系就是答案。

### 5.4 显式区分 discover、finish 与 revisit 的 DFS

**算法（DFS with discover, finish and revisit）**（课件第 92 页）：

$$
\begin{aligned}
&\mathit{reachability}(G,s)= \\
&\quad \mathbf{let}\ \mathit{DFS}(X,v)= \\
&\qquad \mathbf{if}\ v\in X\ \mathbf{then}\ X \quad(\text{revisit }v)\\
&\qquad \mathbf{else}\ \mathbf{let}\\
&\qquad\quad X'=X\cup\{v\} \quad(\text{discover and visit }v)\\
&\qquad\quad X''=\operatorname{iterate}\ \mathit{DFS}\ X'\ (N_G(v))\\
&\qquad \mathbf{in}\ X''\ \mathbf{end} \quad(\text{finish }v)\\
&\quad \mathbf{in}\ \mathit{DFS}(\{\},s)\ \mathbf{end}
\end{aligned}
$$

这个版本把一次调用分成三个事件：

- **revisit**：$v$ 已在 $X$ 中，直接返回；
- **discover/visit**：把 $v$ 加入 $X$；
- **finish**：递归处理完所有邻居后返回。

课件问“为什么不在 finish 时做 $\setminus X$？”——因为 DFS 需要保留已访问集合来避免重复访问；finish 只是逻辑上的“完成”，并不把顶点从 $X$ 删除。若要记录时间戳，则在 finish 时写入完成时间。

**算法（Time-Stamping DFS）**（课件第 93 页）：

$$
\begin{aligned}
&\mathbf{function}\ \mathit{TimeStampingDFS}(G,s)= \\
&\quad \mathbf{let}\\
&\qquad \mathbf{function}\ \mathit{DFS}((X,t),v)= \\
&\qquad\quad \mathbf{if}\ v\in X\ \mathbf{then}\ X \quad(*\ \text{Revisit }v\ *)\\
&\qquad\quad \mathbf{else}\ \mathbf{let}\\
&\qquad\qquad (*\ \text{Visit }v\ *)\\
&\qquad\qquad \mathit{td}_v=t+1\\
&\qquad\qquad X'=X\cup\{(v,\mathit{td}_v,\bot)\}\\
&\qquad\qquad (X'',t')=\operatorname{iterate}\ \mathit{DFS}\ (X',\mathit{td}_v)\ (N_G^+(v))\\
&\qquad\qquad (*\ \text{Finish }v\ *)\\
&\qquad\qquad \mathit{tf}_v=t'+1\\
&\qquad\qquad X'''=X''\setminus\{(v,\mathit{td}_v,\bot)\}\cup\{(v,\mathit{td}_v,\mathit{tf}_v)\}\\
&\qquad\quad \mathbf{in}\ (X''',\mathit{tf}_v)\\
&\quad \mathbf{in}\ \mathit{DFS}((\emptyset,-1),s)\\
&\mathbf{end}
\end{aligned}
$$

要点：

- 状态是 $(X,t)$：$X$ 存每个顶点的 $(\mathit{td},\mathit{tf})$，$t$ 是当前时间计数器。
- 发现 $v$ 时 $\mathit{td}_v=t+1$，把 $(v,\mathit{td}_v,\bot)$ 写入 $X$。
- 递归处理邻居，返回新的时间 $t'$。
- 完成 $v$ 时 $\mathit{tf}_v=t'+1$，把占位记录替换为 $(v,\mathit{td}_v,\mathit{tf}_v)$。
- 最后返回新的时间，供父调用使用。

> [!warning] 课件第 93 页的笔误
> 课件写的是 $\mathit{tf}_v=\mathit{td}_v+1$，但按 DFS 时间戳的语义应为 $\mathit{tf}_v=t'+1$。若用 $\mathit{td}_v+1$，顶点 $a$ 的完成时间会变成 $2$，与课件图中 $a=1/12$ 矛盾。上面的伪代码已改为 $t'+1$。

### 5.5 拓扑排序

**引理**（课件第 95 页）：在 DAG 上运行 DFS，若顶点 $u$ 从 $v$ 可达，则 $u$ 在 $v$ 之前完成，即 $\mathit{tf}(u)<\mathit{tf}(v)$。

证明（补充，按 DFS 三色状态）：

- 当 $v$ 被发现的时刻，考虑 $u$ 的状态：
  - $u$ 是白色（未发现）：因为 $u$ 从 $v$ 可达，$u$ 会在 $v$ 的子树中被发现，所以 $u$ 先完成；
  - $u$ 是灰色（在当前递归栈上）：$u$ 是 $v$ 的祖先，于是 $v$ 从 $u$ 可达；又 $u$ 从 $v$ 可达，形成环，与 DAG 矛盾；
  - $u$ 是黑色（已完成）：$u$ 在 $v$ 被发现之前就完成了，当然也先于 $v$ 完成。
- 因此 $\mathit{tf}(u)<\mathit{tf}(v)$。

**拓扑排序的做法**：按完成时间从晚到早排序。若存在边 $(v,u)$，则 $u$ 从 $v$ 可达，$u$ 先完成，所以在“完成时间递减”的顺序中 $v$ 排在 $u$ 前面，正好满足拓扑序要求。

**算法（Topological Sort with DFS）**（课件第 97 页）：

$$
\begin{aligned}
&\mathit{topSort}(G=(V,E))= \\
&\quad \mathbf{let}\ \mathit{DFS}((X,S),v)= \\
&\qquad \mathbf{if}\ v\in X\ \mathbf{then}\ (X,S) \quad(\text{Revisit }v)\\
&\qquad \mathbf{else}\ \mathbf{let}\\
&\qquad\quad X'=X\cup\{v\} \quad(\text{Discover }v)\\
&\qquad\quad (X'',S')=\operatorname{iterate}\ \mathit{DFS}\ (X',S)\ (N_G^+(v))\\
&\qquad \mathbf{in}\ (X'',\operatorname{cons}(v,S'))\ \mathbf{end} \quad(\text{Finish }v)\\
&\quad \mathbf{in}\ \operatorname{second}(\operatorname{iterate}\ \mathit{DFS}\ (\{\},\langle\,\rangle)\ V)\ \mathbf{end}
\end{aligned}
$$

解释：

- 状态中的 $S$ 是一个顶点序列，初始为空。
- 顶点 $v$ 完成时，用 $\operatorname{cons}(v,S')$ 把 $v$ 加到序列前端。因此最后 $S$ 中顶点的顺序是**完成时间的逆序**（最晚完成的在最前）。
- 外层对整个 $V$ 做 `iterate`，从每个顶点启动一次 DFS，保证非连通图的所有分量都被覆盖。
- `second` 取出状态中的序列 $S$。

课件示例的完成时间：s=13, a=12, b=11, d=10, c=7, f=6, e=4。按完成时间递减得到

$$
s,\ a,\ b,\ d,\ c,\ f,\ e.
$$

检查边：s→a,b；a→c,b；b→d；d→c,f；c→e,f。每条边都从左指向右，确实是拓扑序。

**加入超级源**（课件第 98 页）：令

$$
G'=(V\cup\{s\},E\cup\{(s,v):v\in V\}).
$$

从 $s$ 做一次 DFS 就能覆盖所有顶点，得到一棵 DFS 树。加入 $s$ 不改变拓扑排序的集合，因为 $s$ 没有任何入边，不会引入环；它只是把“从每个顶点分别启动 DFS”统一成“从 $s$ 启动一次”。

> [!warning] 有环时拓扑排序会出错
> 若图中有环，DFS 的完成时间不再满足拓扑序要求，拓扑排序会返回“垃圾”。因此拓扑排序前应先做**有向环检测**（见 5.6 节）。

### 5.6 环检测

**环检测问题（cycle detection problem）**：给定图 $G=(V,E)$，判断图中是否存在环。有向图和无向图的判定方法不同。

#### 无向图

课件：[[课件/7 - Graphs and Graph Search.pdf#page=99|p99–102]]

在无向图中，DFS 到达一个顶点 $v$ 的第二次访问如果来自另一个顶点 $u$（边 $(u,v)$），说明了什么？

- 若只看到“第二次访问”，可能会以为有两条 $u$ 到 $v$ 的路径；但树边本来就会被两个方向各走一次，所以**必须排除父顶点**。
- 若第二次访问确实不是来自父顶点，则 $u$ 到 $v$ 存在两条不同的路径，它们合起来构成一个环。
- 无向图的环长度至少为 $3$；回到父顶点不构成环。

**算法（Undirected Cycle Detection）**（课件第 101–102 页）：

$$
\begin{aligned}
&\mathit{undirectedCycle}(G=(V,E))= \\
&\quad \mathbf{let}\\
&\qquad s=\text{a new vertex} \quad(\text{used as top level parent})\\
&\qquad \mathit{DFS}\ p\ ((X,C),v)= \\
&\qquad\quad \mathbf{if}\ (v\in X)\ \mathbf{then}\ (X,\mathrm{true}) \quad(\text{revisit }v)\\
&\qquad\quad \mathbf{else}\ \mathbf{let}\\
&\qquad\qquad X'=X\cup\{v\} \quad(\text{discover }v)\\
&\qquad\qquad (X'',C')=\operatorname{iterate}\ (\mathit{DFS}\ v)\ (X',C)\ (N_G(v)\setminus\{p\})\\
&\qquad\quad \mathbf{in}\ (X'',C')\ \mathbf{end} \quad(\text{finish }v)\\
&\quad \mathbf{in}\ \operatorname{second}(\operatorname{iterate}\ (\mathit{DFS}\ s)\ (\{\},\mathrm{false})\ V)\ \mathbf{end}
\end{aligned}
$$

要点：

- $p$ 是当前顶点在 DFS 树中的父顶点；搜索邻居时用 $N_G(v)\setminus\{p\}$ 把父顶点去掉。
- `DFS p` 是柯里化（curried）的：先固定父顶点 $p$，再把 $\mathit{DFS}$ 作为函数传给 `iterate`。这就是课件说的“p is the parent — removed from neighbors and curried”。
- $C$ 是“是否发现环”的布尔标志，初始为 false；任何一次 revisit 都把它置为 true。
- 顶层用一个新顶点 $s$ 作为所有连通分量的父顶点；`second` 取出 $C$。

#### 有向图

课件：[[课件/7 - Graphs and Graph Search.pdf#page=103|p103–105]]

**定理**：有向图 $G=(V,E)$ 有环，当且仅当对

$$
G'=(V\cup\{s\},E\cup\{(s,v):v\in V\})
$$

从 $s$ 做 DFS 时存在**回边**（back edge，指向当前递归栈上的祖先）。

**算法（Directed Cycle Detection）**（课件第 105 页）：

$$
\begin{aligned}
&\mathit{directedCycle}(G=(V,E))= \\
&\quad \mathbf{let}\ \mathit{DFS}\ Y\ ((X,C),v)= \\
&\qquad \mathbf{if}\ (v\in X)\ \mathbf{then}\ (X,C\lor Y[v]) \quad(\text{revisit }v)\\
&\qquad \mathbf{else}\ \mathbf{let}\\
&\qquad\quad X'=X\cup\{v\} \quad(\text{discover }v)\\
&\qquad\quad Y'=Y\cup\{v\}\\
&\qquad\quad (X'',C'')=\operatorname{iterate}\ (\mathit{DFS}\ Y')\ (X',C)\ (N_G^+(v))\\
&\qquad \mathbf{in}\ (X'',C'')\ \mathbf{end} \quad(\text{finish }v)\\
&\quad \mathbf{in}\ \operatorname{second}(\operatorname{iterate}\ (\mathit{DFS}\ \{\})\ (\{\},\mathrm{false})\ V)\ \mathbf{end}
\end{aligned}
$$

要点：

- $Y$ 是当前递归栈上的顶点集合（“灰色”顶点）。
- 若 revisit 的顶点 $v$ 满足 $Y[v]=\mathrm{true}$，说明 $(u,v)$ 指向祖先，是回边，$C$ 变为 true。
- $Y'$ 只传给子调用，不作为返回值的一部分。由于集合是持久化的，子调用返回后父调用仍然使用自己的 $Y$（不包含 $v$），所以**不需要在 finish 时显式删除 $v$**；$Y$ 自然就是递归栈。
- 若 $v$ 已访问但不在 $Y$ 中（已完成，黑色），则 $Y[v]=\mathrm{false}$，不构成环。
- 顶层对每个顶点启动 DFS；也可以先加超级源 $s$，从 $s$ 做一次 DFS。

**为什么加 $s$ 不会引入环**：$s$ 没有入边，任何环都不可能经过 $s$（要回到 $s$ 必须有一条进入 $s$ 的边）。$s$ 只是让所有顶点都从同一个根可达，便于一次 DFS 覆盖全图。

**与拓扑排序的关系**：有向环检测是拓扑排序的预处理。若存在环，拓扑排序没有意义；先检测，若 $C=\mathrm{false}$ 再做拓扑排序。

### 5.7 泛化 DFS

课件：[[课件/7 - Graphs and Graph Search.pdf#page=106|p106–110]]

所有 DFS 代码都很相似，都在三个事件上做文章：**发现（discover）**、**完成（finish）**、**重访（revisit）**。可以把它抽象成一个带状态 $\Sigma$ 的通用模板：

**算法（Generalized Directed DFS）**（课件第 107 页）：

$$
\begin{aligned}
&\mathit{directedDFS}(\mathit{revisit},\mathit{discover},\mathit{finish})(G,\Sigma_0,s)= \\
&\quad \mathbf{let}\\
&\qquad \mathit{DFS}\ p\ ((X,\Sigma),v)= \\
&\qquad\quad \mathbf{if}\ (v\in X)\ \mathbf{then}\ (X,\mathit{revisit}(\Sigma,v,p))\\
&\qquad\quad \mathbf{else}\ \mathbf{let}\\
&\qquad\qquad \Sigma'=\mathit{discover}(\Sigma,v,p)\\
&\qquad\qquad X'=X\cup\{v\}\\
&\qquad\qquad (X'',\Sigma'')=\operatorname{iterate}\ (\mathit{DFS}\ v)\ (X',\Sigma')\ (N_G^+(v))\\
&\qquad\qquad \Sigma'''=\mathit{finish}(\Sigma',\Sigma'',v,p)\\
&\qquad\quad \mathbf{in}\ (X'',\Sigma''')\ \mathbf{end}\\
&\quad \mathbf{in}\ \mathit{DFS}\ s\ ((\emptyset,\Sigma_0),s)\ \mathbf{end}
\end{aligned}
$$

参数：

- `revisit`、`discover`、`finish` 是三个回调函数，分别处理重访、发现、完成事件；
- $\Sigma_0$ 是初始状态；
- $p$ 是父顶点；
- 返回 $(X,\Sigma)$。

**实例 1：无向图环检测**（课件第 108 页）：

$$
\begin{aligned}
&\Sigma_0=\mathrm{false}:\mathrm{bool}\\
&\mathit{revisit}(\_,\_,\_)=\mathrm{true}\\
&\mathit{discover}(\mathit{fl},\_,\_)=\mathit{fl}\\
&\mathit{finish}(\_,\mathit{fl},\_,\_)=\mathit{fl}
\end{aligned}
$$

> [!warning] 父顶点必须排除
> 这个实例若直接照搬模板，`revisit` 对所有已访问顶点都返回 true，而模板传的是 $N_G^+(v)$，没有去掉父顶点，那么每条树边都会被误判为环。正确做法是像 5.6 节的无向图算法那样，在邻居中删去父顶点 $p$，或者让 `revisit` 在 $v=p$ 时返回原状态。

**实例 2：拓扑排序**（课件第 109 页）：

$$
\begin{aligned}
&\Sigma_0=[\,]:\text{vertex list}\\
&\mathit{revisit}(L,\_,\_)=L\\
&\mathit{discover}(L,\_,\_)=L\\
&\mathit{finish}(\_,L,v,\_)=v::L
\end{aligned}
$$

`finish` 把 $v$ 加到列表前端；最终列表是完成时间的逆序，正是拓扑序。

**实例 3：有向图环检测**（课件第 110 页）：

$$
\begin{aligned}
&\Sigma_0=(\{\},\mathrm{false}):\mathrm{Set}\times\mathrm{bool}\\
&\mathit{revisit}((S,\mathit{fl}),v,\_)=(S,\ \mathit{fl}\lor(v\in S))\\
&\mathit{discover}((S,\mathit{fl}),v,\_)=(S\cup\{v\},\ \mathit{fl})\\
&\mathit{finish}((S,\_),(\_,\mathit{fl}),v,\_)=(S\setminus\{v\},\ \mathit{fl})
\end{aligned}
$$

> [!warning] 课件第 110 页的 finish
> 课件把 `finish` 写成 $(S,\mathit{fl})$，即完成后仍把 $v$ 留在 $S$ 中。这样后续访问一个已完成的顶点时会误判为回边。正确写法应从 $S$ 中删除 $v$：$(S\setminus\{v\},\mathit{fl})$。这里的 $S$ 是“当前递归栈”，完成时必须弹出。

### 5.8 DFS 的并行性与成本

**能否并行处理所有出边？**（课件第 111 页）

- **可以**：如果并行的搜索永远不会相遇，那么图实际上是一棵树，各子树互不干扰。
- **不可以**：一般情况下并行搜索会在已访问集合、回边判断、前沿合并处相遇，破坏 DFS 的语义。

**P-完全性**：DFS 是 P-complete 问题；这类问题可以在多项式 Work 内完成，但一般认为不存在多对数 Span 的并行算法。因此 DFS 不太可能被高度并行化（课件引用 Remark 15.34）。

**调用次数**（课件第 112 页）：对 $m$ 条出边、$n$ 个顶点的图：

- 每条出边恰好被遍历一次，每次遍历调用一次 $\mathit{DFS}$；
- 拓扑排序还会对每个顶点做一次初始调用，共 $n$ 次；
- 因此 $\mathit{DFS}$ 至多被调用 $n+m$ 次；
- 每个顶点至多被发现（并完成）一次，共 $n$ 次。

**用单线程序列实现 DFS**（课件第 114 页）：

$$
\begin{aligned}
&\mathit{directedDFS}(G:(\mathrm{int}\ \mathrm{seq})\ \mathrm{seq},\ \Sigma_0:\alpha,\ s:\mathrm{int})= \\
&\quad \mathbf{let}\\
&\qquad \mathit{DFS}\ p\ ((X:\mathrm{bool}\ \mathrm{stseq},\ \Sigma:\alpha),\ v:\mathrm{int})= \\
&\qquad\quad \mathbf{if}\ (X[v])\ \mathbf{then}\ (X,\mathit{revisit}(\Sigma,v,p))\\
&\qquad\quad \mathbf{else}\ \mathbf{let}\\
&\qquad\qquad X'=\operatorname{STSeq.update}\ X\ (v,\mathrm{true})\\
&\qquad\qquad \Sigma'=\mathit{discover}(\Sigma,v,p)\\
&\qquad\qquad (X'',\Sigma'')=\operatorname{iterate}\ (\mathit{DFS}\ v)\ (X',\Sigma')\ (G[v])\\
&\qquad\qquad \Sigma'''=\mathit{finish}(\Sigma',\Sigma'',v,p)\\
&\qquad\quad \mathbf{in}\ (X'',\Sigma''')\ \mathbf{end}\\
&\qquad X_{\mathrm{init}}=\operatorname{STSeq.fromSeq}\langle\mathrm{false}:v\in\langle0,\ldots,\lvert G\rvert-1\rangle\rangle\\
&\quad \mathbf{in}\ \mathit{DFS}\ s\ ((X_{\mathrm{init}},\Sigma_0),s)\ \mathbf{end}
\end{aligned}
$$

这里：

- $X$ 是布尔 stseq，$X[v]$ 以 $O(1)$ 判断 $v$ 是否已访问；$\operatorname{STSeq.update}\ X\ (v,\mathrm{true})$ 以 $O(1)$ 标记访问。
- $G[v]$ 是邻接序列的第 $v$ 个内层序列，取 $v$ 的出邻点只需 $O(1)$。
- 其余结构与 5.7 节的泛化模板相同，只是把普通集合换成了 stseq；`revisit`、`discover`、`finish` 仍然由具体算法提供。
- 由于 DFS 始终只使用最新版本的已访问序列，stseq 的常数更新成本成立。

**成本**（课件第 113–114 页）：

| 实现 | Work | Span |
| --- | --- | --- |
| 基于树的集合 | $O((n+m)\lg n)$ | $O((n+m)\lg n)$ |
| 单线程序列 stseq | $O(n+m)$ | $O(n+m)$ |
| 普通持久化数组序列 | $O(n^2)$ | $O(m)$ |

解释：

- 基于树的集合：每次插入/查找/删除是 $O(\lg n)$，共有 $O(n+m)$ 次操作，所以 Work 和 Span 都是 $O((n+m)\lg n)$。
- 单线程序列：已访问标记的 update 是 $O(1)$，邻接序列的查找也是 $O(1)$，所以 Work 和 Span 都是 $O(n+m)$。
- 普通持久化数组序列：每次 `update` 要复制长度为 $n$ 的已访问数组，Work $O(n)$；DFS 至多发现 $n$ 个顶点，所以 Work $O(n^2)$。每次 update 的 Span 是 $O(1)$，边的遍历是 $O(m)$，所以总 Span 是 $O(m)$。

## 6 小结

- 图的表示决定了后续算法的成本：边集适合边查询，邻接表适合按顶点访问邻居，邻接序列在可枚举图上把随机访问降到 $\Theta(1)$，邻接矩阵适合稠密图和 $\Theta(1)$ 边查询。
- 通用图搜索只规定“每轮访问前沿的一个非空子集”；选择整个前沿得到 BFS，选择最近发现的单个顶点得到 DFS，按优先级选择得到 PFS。
- BFS 按距离分层，顺序实现 $O(n+m)$；并行实现用树结构时 Work $O(m\lg n)$、Span $O(d\lg^2 n)$，用单线程序列可降到 Work $O(n+m)$、Span $O(d\lg n)$。
- 无权图中 BFS 树是最短路树；记录父顶点可以在 BFS 过程中完成，也可以后处理距离表。
- DFS 适合拓扑排序和环检测，但本质上是顺序的；$O((n+m)\lg n)$ 的树结构实现可以降到 $O(n+m)$（stseq），但 Span 仍然是 $O(n+m)$。
- DFS 的三种事件（discover、finish、revisit）可以抽象成带状态 $\Sigma$ 的通用模板；无向环检测、拓扑排序、有向环检测都是它的实例。
- 有向图环检测是拓扑排序的前置步骤；DFS 的回边与环一一对应。

## 7 课后习题

课件：[[课件/7 - Graphs and Graph Search.pdf#page=115|p115]]

课件第 115 页列出了以下习题。下表给出题意与提示。

| 题号 | 题目 | 提示 |
| --- | --- | --- |
| 1 | 证明对 $n$ 个顶点、$m$ 条边的图，$O(\lg m)=O(\lg n)$ | 简单图 $m\le n(n-1)/2=O(n^2)$，所以 $\lg m=O(\lg n)$；若无孤立顶点，$n\le2m$，所以 $\lg n=O(\lg m)$。$m=0$ 时单独处理。 |
| 2 | 删除一个出度为 $d$ 的顶点，成本是多少？ | 边集：删除 $d$ 条出边 $O(d\lg m)$，删顶点 $O(\lg n)$，但入边需要扫描全图；邻接表：删出边 $O(d\lg n)$；邻接序列：复制外层 $O(n)$，内层 $O(d)$；矩阵：$O(n^2)$。若顶点非孤立，还要先删除所有关联边。 |
| 3 | 求一个顶点的出邻点，成本是多少？ | 边集 $\Theta(m)$；邻接表 $\Theta(\lg n+d)$ Work、$\Theta(\lg n)$ Span；邻接序列 $\Theta(d)$ Work、$\Theta(1)$ Span；矩阵 $\Theta(n)$ Work、$\Theta(1)$ Span。 |
| 4 | 为什么对所有边映射至少需要 $\Omega(n)$ Work？ | 即使图没有边，也要检查 $n$ 个顶点的邻接表/矩阵行；外层结构有 $n$ 个表项。邻接序列/表需要遍历外层 $n$ 个顶点。 |
| 5 | 给出删除一条边的常数 Span 算法 | 邻接矩阵把两个对称位置置 $0$，$O(1)$ Span；或 stseq 上做一次 update，$O(1)$ Work/Span。持久化数组序列的 update 是 $O(n)$ Work、$O(1)$ Span，也满足“常数 Span”。 |
| 6 | 给出计算图补图的常数 Span 算法 | 邻接矩阵对每一行做布尔取反，并保持对角线为 $0$：$\operatorname{tabulate}(\lambda i.\operatorname{tabulate}(\lambda j.\ (i\ne j)\land\neg M[i][j])\ n)\ n$，$O(n^2)$ Work、$O(1)$ Span。邻接序列做补图更复杂，矩阵最简单。 |
| 7 | 算法会访问图中的所有顶点吗？ | 从 $s$ 出发的 BFS/DFS 只访问从 $s$ 可达的顶点；非连通图不会访问全部。拓扑排序对 $V$ 中每个顶点启动 DFS（或加超级源），会访问全部顶点。 |
| 8 | 给出单源图搜索的多源版本 | 把初始前沿设为所有源点组成的集合 $S$，$X=\{\}$；或加一个超级源 $s$，令 $s$ 指向所有源点。BFS 中把全部源点以距离 $0$ 入队。 |
| 9 | 并行 BFS 的新前沿 $F=N_G^+(F_i)\setminus X$ 与通用算法的定义是否一致？证明之 | 通用算法为 $N_G^+(X_i)\setminus X_i$。由于 $F_i=N_G^+(X_i)\setminus X_i$，有 $N_G^+(X_i)\setminus(X_i\cup F_i)=F_i\setminus F_i=\varnothing$，所以 $N_G^+(X_i\cup F_i)\setminus(X_i\cup F_i)=N_G^+(F_i)\setminus(X_i\cup F_i)$。 |
| 10 | 证明 BFS 算法正确：按距离顺序访问从源可达的所有顶点 | 用 4.3 节的不变量 $X_i=\{v:\delta(s,v)<i\}$、$F_i=\{v:\delta(s,v)=i\}$ 对层数归纳；终止时前沿为空，若仍有可达顶点未访问，取最短路径上第一个未访问顶点导出矛盾。 |
| 11 | 证明基于队列的顺序 BFS 正确 | 队列按距离非递减排列；每次弹出队头 $u$ 时，$u$ 的距离已经是最小未处理距离。未访问邻居的距离为 $\delta(u)+1$，入队后仍保持非递减；由归纳法，每个顶点第一次出队时的距离就是 $\delta(s,v)$。 |

---

> [!note] 复习建议
> 本讲的公式较多，建议按“表示—搜索—BFS 成本—DFS 事件”四条线复习：先能默写四种表示的成本表，再能写出通用图搜索和并行 BFS 的伪代码，最后把 DFS 的 discover/finish/revisit 与拓扑排序、环检测对应起来。成本分析的关键是分清 $\lvert F\rvert$、$\lVert F\rVert$、$d$（层数）和 $n,m$ 四个量。
