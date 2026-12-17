# Exercise — Sequences

> 参考课件：[[并行数据结构与算法/课件/4 - Sequences.pdf#page=103|4 - Sequences，p103]]
>
> 成本约定：除特别说明外，均采用**数组序列（array sequence）**成本规格：
>
> - `tabulate`、`map`：$W=\Theta(n)$，$S=\Theta(1)$（假设函数体为常数成本）；
> - `filter`：$W=\Theta(n)$，$S=O(\lg n)$；
> - `flatten`：$W=\Theta(k+N)$，$S=O(\lg(k+1))$，其中 $k$ 是内层序列个数、$N$ 是元素总数；
> - `subseq`：$W=S=\Theta(1)$，因为它共享底层数组，不复制切片中的元素；
> - `scan`：$W=\Theta(n)$，$S=O(\lg n)$（$f$ 为常数成本）。

## 1. Rightmost positive number to the left

> **Problem.** Design an algorithm that, for each element in a sequence of integers, finds the rightmost positive number to its left. If there is no positive element to the left of an element, the algorithm returns $-\infty$ for that element. For example, given the sequence $\langle 1, 0, -1, 2, 3, 0, -5, 7 \rangle$, the algorithm would return $\langle -\infty, 1, 1, 1, 2, 3, 3, 3 \rangle$.

### Solution

用扩展整数类型 `extInt` 表示“普通整数或 $-\infty$”：

$$
\mathbf{type}\ \mathit{extInt}
=\mathsf{NegInf}\mid\mathsf{Finite}\ \mathbf{of}\ \mathbb Z.
$$

其中 `NegInf` 对应 $-\infty$，`Finite(x)` 对应普通整数 $x$。

算法如下：

$$
\begin{aligned}
&\mathit{rightmostPositive}(a)=\\
&\quad\mathbf{let}\\
&\qquad \mathit{encode}(x)=
\mathbf{if}\ x>0\ \mathbf{then}\ \mathsf{Finite}(x)
\ \mathbf{else}\ \mathsf{NegInf}\\
&\qquad \mathit{copy}(u,v)=\mathbf{case}\ v\ \mathbf{of}\\
&\qquad\qquad \mathsf{Finite}(\_)\Rightarrow v\\
&\qquad\qquad \mid\ \mathsf{NegInf}\Rightarrow u\\
&\qquad b=\operatorname{map}\ \mathit{encode}\ a\\
&\qquad (\mathit{prefixes},\mathit{total})
=\operatorname{scan}\ \mathit{copy}\ \mathsf{NegInf}\ b\\
&\quad\mathbf{in}\\
&\qquad \mathit{prefixes}\\
&\quad\mathbf{end}
\end{aligned}
$$

#### 为什么 `copy` 可以用于 `scan`

`scan` 要求二元函数满足结合律，且第二参数位置的初始值是左单位元。

**结合律：** 对 $\mathit{copy}(\mathit{copy}(x,y),z)$ 与 $\mathit{copy}(x,\mathit{copy}(y,z))$ 按 $z$ 分情况：

- 若 $z=\mathsf{Finite}(\_)$，两边都返回 $z$；
- 若 $z=\mathsf{NegInf}$，左边为 $\mathit{copy}(x,y)$，右边
  $$
  \mathit{copy}(x,\mathit{copy}(y,\mathsf{NegInf}))
  =\mathit{copy}(x,y),
  $$
  也相等。

**左单位元：** 对任意 $v$，

$$
\mathit{copy}(\mathsf{NegInf},v)=v,
$$

所以 `NegInf` 是左单位元。

#### 正确性

`copy(u,v)` 在两个参数中返回“最靠右的有限值”：若 $v$ 是 `Finite`，返回 $v$；否则返回 $u$。因此对任意序列，`copy` 的归约结果就是序列中最靠右的 `Finite` 值。

`scan` 是**排他式**前缀扫描，所以 $\mathit{prefixes}[i]$ 只归约 $b[0],\ldots,b[i-1]$，不包含 $b[i]$。于是：

- 若 $a[i]$ 左边存在正数，$\mathit{prefixes}[i]$ 就是其中最靠右的那个正数；
- 若不存在，所有前缀项都是 `NegInf`，即 $-\infty$。

对输入

$$
a=\langle1,0,-1,2,3,0,-5,7\rangle,
$$

映射后

$$
b=\langle\mathsf{Finite}(1),\mathsf{NegInf},\mathsf{NegInf},
\mathsf{Finite}(2),\mathsf{Finite}(3),\mathsf{NegInf},
\mathsf{NegInf},\mathsf{Finite}(7)\rangle.
$$

排他扫描返回

$$
\begin{aligned}
\mathit{prefixes}
={}&\langle\mathsf{NegInf},
\mathsf{Finite}(1),\mathsf{Finite}(1),\mathsf{Finite}(1),
\mathsf{Finite}(2),\mathsf{Finite}(3),\mathsf{Finite}(3),
\mathsf{Finite}(3)\rangle,
\end{aligned}
$$

即

$$
\langle-\infty,1,1,1,2,3,3,3\rangle.
$$

#### 成本

| 步骤 | $W(n)$ | $S(n)$ |
| --- | --- | --- |
| `map encode` | $\Theta(n)$ | $\Theta(1)$ |
| `scan copy` | $\Theta(n)$ | $O(\lg n)$ |
| 合计 | $\Theta(n)$ | $O(\lg n)$ |

其中 `copy` 是常数成本函数，数组序列的 `scan` 用收缩实现可达到 $W=\Theta(n)$、$S=O(\lg n)$。

> [!note]
> 若改用 `iteratePrefixes`，算法仍然正确，但 `iterate` 的每一步依赖上一步的结果，成本为 $W=S=\Theta(n)$，没有并行加速。`scan` 利用 `copy` 的结合律把依赖链缩短到对数深度。

## 2. Iterate versus reduce for a non-associative function

> **Problem.** Give an example function $f$, a left identity $x$, and an input sequence $a$ such that $\operatorname{iterate}(f,x,a)$ and $\operatorname{reduce}(f,x,a)$ return different results.

### Solution

令

$$
f(u,v)=u^2+v,\qquad x=0,\qquad a=\langle1,2,3\rangle.
$$

首先验证 $x=0$ 是左单位元：

$$
f(0,v)=0^2+v=v.
$$

`iterate` 按从左到右的顺序折叠：

$$
\begin{aligned}
\operatorname{iterate}(f,0,a)
&=f(f(f(0,1),2),3)\\
&=f(f(1,2),3)\\
&=f(3,3)\\
&=3^2+3=12.
\end{aligned}
$$

`reduce` 按课件的平衡二分规格计算。对长度为 $3$ 的序列，先分成 $\langle1\rangle$ 与 $\langle2,3\rangle$：

$$
\begin{aligned}
\operatorname{reduce}(f,0,a)
&=f\bigl(\operatorname{reduce}(f,0,\langle1\rangle),
        \operatorname{reduce}(f,0,\langle2,3\rangle)\bigr)\\
&=f\bigl(1,f(2,3)\bigr)\\
&=f(1,7)\\
&=1^2+7=8.
\end{aligned}
$$

因此

$$
\boxed{\operatorname{iterate}(f,0,a)=12\ne8=\operatorname{reduce}(f,0,a)}.
$$

原因是 $f$ 不满足结合律：

$$
f(f(1,2),3)=12\ne8=f(1,f(2,3)).
$$

> [!warning]
> 这个例子只说明“$f$ 有左单位元”不足以让 `iterate` 与 `reduce` 等价；还必须要求 $f$ 结合。课件对 `reduce` 的规格只要求左单位元，所以 $0$ 是合法的初始值。

## 3. Why use reduce when iterate is equivalent for associative functions?

> **Problem.** Given that `reduce` and `iterate` are equivalent for associative functions, why would we use `reduce`?

### Solution

当 $f$ 结合且 $x$ 是左单位元时，二者返回相同结果，但计算结构完全不同：

- `iterate` 是左折叠，每一步依赖上一步的状态，形成长度为 $n$ 的串行依赖链；
- `reduce` 按平衡二叉树归约，同一层的子归约互不依赖，可以并行执行。

若每次调用 $f$ 的 Work 和 Span 都是 $\Theta(1)$，则

$$
\begin{array}{c|cc}
&W(n)&S(n)\\ \hline
\operatorname{iterate}&\Theta(n)&\Theta(n)\\
\operatorname{reduce}&\Theta(n)&\Theta(\lg n)
\end{array}
$$

在 $P$ 个处理器上，贪心调度的运行时间为

$$
T_P^{\mathrm{iterate}}=\Theta(n),
\qquad
T_P^{\mathrm{reduce}}
=O\left(\frac nP+\lg n\right).
$$

因此当 $P\ll n/\lg n$ 时，`reduce` 的加速比接近 $P$，而 `iterate` 没有加速。

除此之外，`reduce` 还有两个优点：

1. **可组合性：** 平衡归约树可以继续与其它归约组合，也便于实现 `scan`、`collect` 等聚合操作；
2. **成本可预测：** 归约树深度固定为 $\lceil\lg n\rceil$，Span 有明确的对数上界，不依赖输入元素的排列。

所以只要 $f$ 满足结合律，需要把序列聚合为单个结果时应优先使用 `reduce`；`iterate` 更适合状态类型与元素类型不同、或需要利用前缀中间状态的串行算法。

> [!note]
> 对不结合的函数，`reduce` 的二分括号结构是规格的一部分；此时不能把 `reduce` 随意替换成 `iterate`，也不能随意改变分割点。对结合函数，括号结构不影响结果，才能自由地并行重排。

## 4. Cost of generating 2D points

> **Problem.** Analyze the cost of the algorithm for generating 2D points given above.
>
> **Algorithm (2D Points).** Given $n$, generate the sequence of all points $(x,y)$ whose coordinates satisfy $0\le x<n$ and $1\le y<n$:
> $$
> \operatorname{points2D}(n)
> =\operatorname{flatten}\Bigl(
>   \operatorname{tabulate}\bigl(
>     \lambda x.\,\operatorname{tabulate}(\lambda y.\,(x,y+1),\,n-1),
>     \,n
>   \bigr)
> \Bigr).
> $$

### Solution

分三步分析。

#### 内层 `tabulate`

对固定的 $x$，内层 `tabulate` 生成 $n-1$ 个点 $(x,y+1)$，每个点的构造成本为常数。因此

$$
W_{\mathrm{inner}}(n)=1+(n-1)\Theta(1)=\Theta(n),
\qquad
S_{\mathrm{inner}}(n)=1+\Theta(1)=\Theta(1).
$$

#### 外层 `tabulate`

外层对 $x=0,\ldots,n-1$ 调用 $n$ 次内层 `tabulate`，这些调用互不依赖，可以并行：

$$
W_{\mathrm{outer}}(n)=1+\sum_{x=0}^{n-1}W_{\mathrm{inner}}(n)
=1+n\Theta(n)=\Theta(n^2),
$$

$$
S_{\mathrm{outer}}(n)=1+\max_{0\le x<n}S_{\mathrm{inner}}(n)
=\Theta(1).
$$

#### `flatten`

外层序列长度为 $n$，每个内层序列长度为 $n-1$，所以展平前共有

$$
N=n(n-1)
$$

个点。数组序列的 `flatten` 成本为

$$
W_{\mathrm{flatten}}(n)=1+|{\rm outer}|+\sum_{x}|{\rm inner}_x|
=1+n+n(n-1)=\Theta(n^2),
$$

$$
S_{\mathrm{flatten}}(n)=1+\lg n=O(\lg n).
$$

#### 总成本

外层 `tabulate` 与 `flatten` 之间存在先后依赖，因此 Work 相加、Span 相加：

$$
\boxed{W(n)=\Theta(n^2),\qquad S(n)=O(\lg n).}
$$

输出本身包含 $n(n-1)=\Theta(n^2)$ 个点，每个点都必须被写出，所以 Work 的下界是 $\Omega(n^2)$；该算法在 Work 上渐近最优。

> [!note] 边界情况
> $n=1$ 时内层 `tabulate` 的长度为 $0$，返回空序列，结果是空序列。若允许 $n=0$，应先判断并直接返回空序列，避免调用 `tabulate(..., -1)`。上述渐近分析针对 $n\ge2$。

## 5. All contiguous subsequences

> **Problem.** Present an algorithm that generates all contiguous subsequences of a given sequence.

### Solution

设输入序列为 $a=\langle a_0,\ldots,a_{n-1}\rangle$。每个**非空**连续子序列都由起点 $i$ 和长度 $\ell$ 唯一确定，其中

$$
0\le i<n,\qquad 1\le\ell\le n-i.
$$

用 `subseq(a,i,j)` 取出从下标 $i$ 开始、长度为 $j$ 的连续子序列，算法为

$$
\begin{aligned}
&\mathit{allContiguous}(a)=\\
&\quad\mathbf{let}\\
&\qquad n=|a|\\
&\qquad B=\operatorname{tabulate}\Bigl(
  \lambda i.\,\operatorname{tabulate}\bigl(
    \lambda k.\,\operatorname{subseq}(a,i,k+1),\,n-i
  \bigr),\,n
\Bigr)\\
&\quad\mathbf{in}\\
&\qquad\operatorname{flatten}(B)\\
&\quad\mathbf{end}
\end{aligned}
$$

这里只展平最外面一层：结果的每个元素仍然是一个子序列，而不是原序列中的单个元素。

例如输入 $\langle p,q,r\rangle$ 时，输出为

$$
\bigl\langle
\langle p\rangle,\langle p,q\rangle,\langle p,q,r\rangle,
\langle q\rangle,\langle q,r\rangle,
\langle r\rangle
\bigr\rangle.
$$

#### 正确性

对任意非空连续区间 $[i,j]$，令 $\ell=j-i+1$，则 $1\le\ell\le n-i$。算法在内层取 $k=\ell-1$，恰好生成

$$
\operatorname{subseq}(a,i,\ell)=a[i\cdots j].
$$

反过来，算法生成的每个 $i$ 与 $\ell$ 都满足 $0\le i<n$、$1\le\ell\le n-i$，因此对应的区间合法且完全落在 $a$ 内。不同的 $(i,\ell)$ 对应不同的区间；内容相同的不同区间仍分别保留，不会被合并。

#### 输出规模

非空连续子序列的总数为

$$
M=\sum_{i=0}^{n-1}(n-i)=\frac{n(n+1)}2=\Theta(n^2).
$$

若还要求输出空序列，可在结果中额外加入一个 $\langle\rangle$；输入为空时算法返回空序列。

## 6. Cost of all contiguous subsequences

> **Problem.** Analyze the cost of your algorithm for Exercise 5 (All contiguous subsequences).

### Solution

关键是：数组序列的 `subseq` 通过共享底层数组、记录切片边界实现，**不复制切片中的元素**，因此每次调用 `subseq` 的 Work 和 Span 都是 $\Theta(1)$。

#### 内层 `tabulate`

对固定起点 $i$，内层生成 $n-i$ 个子序列，每次 `subseq` 为常数成本，因此

$$
W_i=1+(n-i)\Theta(1)=\Theta(n-i),
\qquad
S_i=\Theta(1).
$$

#### 外层 `tabulate`

所有起点并行处理，总 Work 为

$$
W_{\mathrm{outer}}
=1+\sum_{i=0}^{n-1}W_i
=\Theta\left(\sum_{i=0}^{n-1}(n-i)\right)
=\Theta(n^2),
$$

$$
S_{\mathrm{outer}}
=1+\max_{0\le i<n}S_i
=\Theta(1).
$$

#### `flatten`

外层有 $n$ 个序列，共

$$
M=\sum_{i=0}^{n-1}(n-i)=\frac{n(n+1)}2=\Theta(n^2)
$$

个子序列描述符。`flatten` 只复制这些描述符，不复制它们指向的元素，所以

$$
W_{\mathrm{flatten}}=1+n+M=\Theta(n^2),
\qquad
S_{\mathrm{flatten}}=1+\lg n=O(\lg n).
$$

#### 总成本

$$
\boxed{W(n)=\Theta(n^2),\qquad S(n)=O(\lg n).}
$$

输出包含 $M=\Theta(n^2)$ 个子序列描述符，因此 Work 的下界是 $\Omega(n^2)$；该实现在 Work 上渐近最优。

> [!warning] 成本模型不同，结论会改变
> 若要求每个子序列都**独立复制其全部元素**，则所有输出元素的总数为
> $$
> \sum_{i=0}^{n-1}\sum_{\ell=1}^{n-i}\ell
> =\sum_{i=0}^{n-1}\frac{(n-i)(n-i+1)}2
> =\frac{n(n+1)(n+2)}6
> =\Theta(n^3).
> $$
> 这种表示需要 $\Theta(n^3)$ Work。本题使用数组序列的共享切片，不能因为“子序列总长度是三次方”就把答案判为 $\Theta(n^3)$。

## 7. Pairing even elements with vowels

> **Problem.** Given sequences $a$ of natural numbers and $b$ of letters of the alphabet, we wish to compute the sequence that pairs each even element of $a$ with all elements of $b$ that are vowels.

### Solution

先分别筛选 $a$ 中的偶数与 $b$ 中的元音，再计算这两个序列的笛卡尔积。令

$$
\begin{aligned}
\mathit{isEven}(x)&\equiv x\bmod2=0,\\
\mathit{isVowel}(c)&\equiv
c\in\{\texttt{a},\texttt{e},\texttt{i},\texttt{o},\texttt{u},
      \texttt{A},\texttt{E},\texttt{I},\texttt{O},\texttt{U}\}.
\end{aligned}
$$

算法为

$$
\begin{aligned}
&\mathit{evenVowelPairs}(a,b)=\\
&\quad\mathbf{let}\\
&\qquad E=\operatorname{filter}\ \mathit{isEven}\ a\\
&\qquad V=\operatorname{filter}\ \mathit{isVowel}\ b\\
&\quad\mathbf{in}\\
&\qquad\operatorname{flatten}\Bigl(
  \operatorname{map}\bigl(
    \lambda x.\,\operatorname{map}(\lambda c.\,(x,c))\ V
  \bigr)\ E
\Bigr)\\
&\quad\mathbf{end}
\end{aligned}
$$

等价的序列推导式为

$$
\bigl\langle(a_i,b_j):
0\le i<|a|,\ 0\le j<|b|
\mid a_i\bmod2=0\ \land\ \mathit{isVowel}(b_j)
\bigr\rangle,
$$

其中按 $i$ 优先、$j$ 次之的顺序输出。例如

$$
a=\langle1,2,4\rangle,\qquad
b=\langle\texttt{b},\texttt{a},\texttt{e}\rangle
$$

时，结果为

$$
\langle(2,\texttt{a}),(2,\texttt{e}),(4,\texttt{a}),(4,\texttt{e})\rangle.
$$

#### 正确性

- **不会多输出：** 只有经过 `isEven` 筛选的 $x$ 和经过 `isVowel` 筛选的 $c$ 才会进入嵌套 `map`，所以每个输出对 $(x,c)$ 都满足“$x$ 为偶数、$c$ 为元音”。
- **不会漏输出：** 对任意偶数 $a_i$ 和任意元音 $b_j$，它们分别出现在 $E$ 和 $V$ 中；外层 `map` 遍历到 $a_i$ 时，内层 `map` 会遍历到 $b_j$，因此 $(a_i,b_j)$ 被生成。
- **顺序与重复：** `filter` 保持原序列的相对次序，嵌套 `map` 按“先 $a$ 后 $b$”的字典序输出。输入中的重复元素按出现次数保留，因此重复的偶数或元音会产生相应重复的配对。

若 $E$ 或 $V$ 为空，结果为空的 `flatten`，即空序列。若自然数包含 $0$，它也会作为偶数参与配对。

#### 成本

设 $p=|E|$、$q=|V|$。数组序列下：

| 步骤 | Work | Span |
| --- | --- | --- |
| `filter isEven a` | $\Theta(\lvert a\rvert)$ | $O(\lg\lvert a\rvert)$ |
| `filter isVowel b` | $\Theta(\lvert b\rvert)$ | $O(\lg\lvert b\rvert)$ |
| 内层 `map`（每个偶数） | $\Theta(q+1)$ | $\Theta(1)$ |
| 外层 `map` | $\Theta(p(q+1))$ | $\Theta(1)$ |
| `flatten` | $\Theta(p(q+1))$ | $O(\lg p)$ |
| 合计 | $\Theta(\lvert a\rvert+\lvert b\rvert+pq)$ | $O(\lg(\lvert a\rvert+1)+\lg(\lvert b\rvert+1))$ |

最坏情况下 $p=\Theta(|a|)$、$q=\Theta(|b|)$，此时

$$
W=\Theta(|a||b|),\qquad
S=O(\lg(|a|+|b|+2)).
$$

输出恰好有 $pq$ 个对，因此 Work 在输出规模上是最优的；主要开销来自必须写出的笛卡尔积。

> [!note]
> 若题目只把 $\texttt{a,e,i,o,u}$ 视为元音，应去掉大写字母；若输入可能包含非字母字符，`isVowel` 自然返回 false，不影响正确性。

## 8. Generating composite numbers up to n

> **Problem.** To generate all composite numbers between $2$ and $n$, prove that it suffices to consider all $i\in\mathbb N$ such that $1\le i\le\sqrt n$ and all of $i$'s multiples up to $n/i$.

### Solution

这里把“倍数”写成 $i\cdot j$，其中 $j$ 是倍数的乘数，满足 $j\le\lfloor n/i\rfloor$，从而乘积不超过 $n$。为了只生成合数，应采用

$$
2\le i\le\lfloor\sqrt n\rfloor,
\qquad
2\le j\le\left\lfloor\frac ni\right\rfloor.
$$

题目允许考察 $i=1$，但**生成合数时必须跳过 $i=1$，也不能取 $j=1$**，否则会把质数也生成出来。

#### (1) 不会遗漏任何合数

任取 $2\le m\le n$ 内的合数。存在整数 $u,v\ge2$，使得

$$
m=uv.
$$

令

$$
i=\min(u,v),\qquad j=\max(u,v).
$$

因为 $i\le j$，有

$$
i^2\le ij=m\le n,
$$

所以

$$
2\le i\le\sqrt m\le\sqrt n.
$$

又因为 $ij=m\le n$，有

$$
2\le j\le\frac ni.
$$

$i,j$ 都是整数，因此它们满足上述取值范围，且生成的乘积 $ij$ 恰好等于 $m$。所以每个合数都会被生成。

#### (2) 不会生成质数或越界的数

反过来，对任意满足上述范围的 $i,j$，因为 $i,j\ge2$，乘积 $ij$ 必为合数；又因为 $j\le\lfloor n/i\rfloor$，有

$$
ij\le n.
$$

因此生成的每个数都是区间 $[2,n]$ 内的合数。

#### 结论

综上，合数集合恰好为

$$
\boxed{
\{m\in\mathbb N:2\le m\le n,\ m\text{ 为合数}\}
=\left\{ij:
2\le i\le\lfloor\sqrt n\rfloor,
\ 2\le j\le\left\lfloor\frac ni\right\rfloor
\right\}.
}
$$

这说明只需枚举不超过 $\sqrt n$ 的非平凡因子及相应倍数，无须将 $i$ 枚举到 $n$。实现时可先生成序列

$$
\mathit{composites}(n)=\operatorname{flatten}\left(
\left\langle
\left\langle ij:2\le j\le\left\lfloor\frac ni\right\rfloor\right\rangle
:2\le i\le\lfloor\sqrt n\rfloor
\right\rangle\right).
$$

此序列可能重复生成同一个合数，例如

$$
12=2\cdot6=3\cdot4.
$$

若要求每个合数仅出现一次，应额外去重，或像筛法一样对对应位置做标记，例如

$$
\mathit{primeSieve}(n)
=\operatorname{ninject}\ \langle\mathrm{true}:0\le i\le n\rangle\ \langle(x,\mathrm{false}):x\in\mathit{composites}(n)\rangle.
$$

当 $n<4$ 时没有合数，结果为空。若按课件中的 `primeSieve` 使用长度 $n$、下标 $0,\ldots,n-1$ 的数组，则它不会检查 $n$ 本身；要包含区间端点 $n$，应把数组长度改为 $n+1$。

> [!note] 与质数筛的联系
> 这一结论正是 `primeSieve` 只枚举 $i\le\sqrt n$ 的依据。由于合数 $m$ 的最小非平凡因子不超过 $\sqrt m\le\sqrt n$，所有合数都会在某一趟 $i$ 中被标记；而 $i>\sqrt n$ 时，若 $m=ij$ 且 $i,j\ge2$，则较小的因子已经在前面出现过，因此不必再枚举。
