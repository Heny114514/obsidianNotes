# 独立 Wiki 开发清单

目标是在新仓库部署 GitHub Pages 前端，直接读取公开仓库 Heny114514/obsidianNotes。笔记更新不触发前端重新部署。无需在客户端存放密钥。

## 数据契约 v1

入口为 [version.json](https://raw.githubusercontent.com/Heny114514/obsidianNotes/refs/heads/wiki-index/version.json)。versions/0.json 至 versions/9.json 与此文件相同，前端用 UTC 分钟数对 10 取余来选择路径，降低 Raw 缓存延迟。只从浮动分支读取这些版本文件，其余请求使用固定提交。

```ts
const base = 'https://raw.githubusercontent.com/Heny114514/obsidianNotes'
const response = await fetch(base + '/refs/heads/wiki-index/version.json', {cache: 'no-store'})
if (!response.ok) throw Error(String(response.status))
const {schema, indexSha, sourceSha} = await response.json()
if (schema !== 1 || ![indexSha, sourceSha].every(x => typeof x === 'string' && /^[0-9a-f]{40}$/.test(x))) throw Error('Unknown manifest')
const treeURL = base + '/' + indexSha + '/tree.json'
const contentURL = (path: string) => base + '/' + sourceSha + '/' + path.split('/').map(encodeURIComponent).join('/')
```

| 文件 | 结构与使用方式 |
| --- | --- |
| version.json | schema 为数字 1。sourceSha 是笔记快照，indexSha 是索引快照。以 indexSha 判断更新。revision 从 1 开始逐次递增，updatedAt 为 UTC 发布时间，noteCount 为笔记数量 |
| recent.json | 按最后一次修改时间倒序的前 50 篇已收录笔记，每项含 path、updatedAt（UTC）。构建需要完整 main 历史 |
| tree.json | 数组，每项含 path、sha（Git blob SHA）、type（note 或 asset）。笔记另含 title、aliases、tags。用完整 path 作主键 |
| search.json | 数组，每项含 path、title、aliases、tags、text。text 为去除 YAML、常见注释并压缩空白的 Markdown。供客户端建立中文全文检索，非序列化搜索引擎数据 |
| backlinks.json | 对象，键为笔记 path，值为引用它的笔记路径数组 |
| graph.json | nodes 为笔记路径数组，edges 为 {source, target} 数组。仅收录可解析的笔记链接，去重且不含自环 |

后四个文件都从 indexSha 下读取。Markdown 和附件只从 sourceSha 下读取，不能用 blob SHA 代替提交号。只允许访问 tree 中的路径，保留大小写和原始 Unicode。发布前端时无需复制笔记。

## 新仓库实施顺序

### P0 可阅读、可更新

- [ ] 新建独立 React + Vite + TypeScript 工程。设置 Pages 的仓库子路径和 Hash 路由，支持中文、空格、井号及深链接刷新。配置新仓库自己的 Pages 部署工作流。
- [ ] 首屏请求版本和目录，按路径生成树，按需获取正文。目录展示文件名或 title，同名笔记显示父目录。
- [ ] 支持 Markdown、YAML、双链、别名、标题锚点、图片尺寸、PDF、Callout、数学公式、代码和 Mermaid。禁用不可信脚本，清洗 HTML 和 URL，Mermaid 使用严格模式。
- [ ] 链接先匹配相对路径及仓库路径，再查唯一文件名或别名。遇到歧义给出候选项。无法访问的课件、附件显示提示。索引器仅近似解析常见双链和 Markdown 链接，复杂嵌套、代码示例等可能误判。
- [ ] 前台每 60 秒检查 version.json，切回标签页时补查，后台暂停。应用层缓存以路径和 blob SHA 为键。版本变化先下载新目录和当前页面所需数据，成功后切换。目录及附件也要更新，保持滚动位置和展开状态。当前笔记删除时提供返回目录入口。
- [ ] 网络失败继续展示旧快照，退避重试，提供手动刷新与版本状态。Actions 排队、构建和 Raw 缓存都会影响延迟，轮询不保证秒级同步。

### P1 搜索与关联阅读

- [ ] 按需加载 search.json，用 Web Worker 建立中文分词索引，按 indexSha 缓存至 IndexedDB。标题及别名加权，测试中文子串、英文术语和数学符号。
- [ ] 文章底部展示反链，图谱页懒加载 graph.json，支持点击节点跳转。版本变更时使旧派生缓存失效。
- [ ] 支持移动端目录、深浅色、长公式横向滚动及大图预览。

### 验收

- [ ] 通过 GitHub Pages 打开一篇含公式和图片的中文笔记，刷新后仍停留原页。
- [ ] 保持标签页打开，依次测试正文修改、图片替换、新建、重命名和删除。核对目录、搜索、反链、图谱及滚动位置，确认前端没有重新部署。
- [ ] 模拟网络中断、索引 404、旧版本缓存和重复文件名，确保不会混读不同快照。

## 笔记仓库维护

main 每次 push 或手动运行 Publish Wiki index 时扫描当前 main。五份数据不变则不推送。否则先提交数据再生成版本文件，最后一次推送至 wiki-index。该分支由工作流独占，勿手动编辑。需要允许内置 GITHUB_TOKEN 写入该分支。

新增顶层学科或附件格式时调整 build.rb 的 ROOTS 和扩展名。跳过隐藏路径、课件、论文、node_modules、AGENTS.md、README.md，以及 YAML 中 publish 为 false 或 draft 为 true 的笔记。附件独立纳入，过滤笔记不会自动过滤同目录附件。排除索引不改变公开仓库及历史记录的可见性。前端渲染原文时也要处理注释。

本地在干净的仓库根目录执行 `ruby .github/wiki/build.rb "$(mktemp -d)"` 可试构建。仅在 CI 或隔离测试仓库运行 publish.sh，它会向 origin 推送。
