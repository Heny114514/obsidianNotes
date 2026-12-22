# frozen_string_literal: true
require 'json'
require 'yaml'
require 'date'
require 'time'
require 'pathname'
require 'open3'
require 'fileutils'
require 'uri'

ROOTS = %w[BFT拜占庭共识 Clippings Cpp SnapDo-ios.md Taskshot-ios 信息论 大学物理
           并行数据结构与算法 微积分 操作系统原理 数学家教 数据库系统 概率论与数理统计
           离散数学 计算机系统基础 计算机通信与网络 逻辑与计算机系统设计 高中内容].freeze

def metadata(text, path)
  header = text.match(/\A---[ \t]*\n(.*?)^---[ \t]*(?:\n|\z)/m)
  return [{}, text] unless header
  data = YAML.safe_load(header[1], permitted_classes: [Date, Time])
  [data.is_a?(Hash) ? data : {}, header.post_match]
rescue Psych::Exception => e
  abort "Invalid YAML in #{path} (#{e.class})"
end

def resolve(source, raw, lookup, paths)
  key = URI::DEFAULT_PARSER.unescape(raw.split('#', 2).first.to_s.strip).unicode_normalize
  return if key.empty? || key.match?(/\A\w+:/)
  [File.join(File.dirname(source), key), key.sub(%r{\A/}, '')].each do |candidate|
    clean = Pathname(candidate).cleanpath.to_s
    [clean, clean + '.md'].each { |p| return paths[p] if paths.key?(p) }
  end
  matches = lookup[key.downcase].uniq
  matches.first if matches.size == 1
end

output = ARGV.fetch(0)
FileUtils.mkdir_p(output)
entries, search, bodies = [], [], {}
listing, status = Open3.capture2('git', 'ls-tree', '-rz', 'HEAD')
abort 'Cannot read tracked files' unless status.success?
listing.split("\0").each do |line|
  info, path = line.split("\t", 2)
  mode, _, sha = info.split
  parts = path.split('/')
  next unless mode.start_with?('100') && ROOTS.include?(parts.first)
  next if parts.any? { |s| s.start_with?('.') || %w[课件 论文 node_modules].include?(s) }
  next if %w[AGENTS.md README.md].include?(parts.last)
  next unless path.match?(/\.(md|png|jpe?g|gif|webp|svg|pdf|avif|mp3|mp4)\z/i)
  entry = {path: path, sha: sha, type: 'asset'}
  if File.extname(path).downcase == '.md'
    text = File.read(path, encoding: 'UTF-8').sub(/\A\uFEFF/, '').gsub("\r\n", "\n")
    meta, body = metadata(text, path)
    next if meta['publish'] == false || meta['draft'] == true
    body = body.gsub(/%%.*?%%/m, '').gsub(/<!--.*?-->/m, '')
    title = meta['title'].to_s.strip
    title = File.basename(path, '.*') if title.empty?
    aliases = Array(meta['aliases'] || meta['alias']).map(&:to_s)
    tags = Array(meta['tags']).flat_map { |t| t.to_s.split(/[,\s]+/) }
    entry.merge!(type: 'note', title: title, aliases: aliases, tags: tags)
    bodies[path] = body
    search << {path: path, title: title, aliases: aliases, tags: tags, text: body.gsub(/\s+/, ' ').strip}
  end
  entries << entry
end
abort 'Empty note index' if bodies.empty?
paths = bodies.keys.to_h { |p| [p.unicode_normalize, p] }
lookup = Hash.new { |h,k| h[k] = [] }
entries.select { |e| e[:type] == 'note' }.each do |e|
  p = e[:path]
  ([File.basename(p), File.basename(p, '.*')] + e[:aliases]).each do |key|
    lookup[key.unicode_normalize.downcase] << p
  end
end
backlinks = bodies.keys.to_h { |p| [p, []] }
edges = []
bodies.each do |source, body|
  prose = body.gsub(/^`{3,}.*?^`{3,}[^\n]*/m, '').gsub(/`[^`\n]*`/, '')
  links = prose.scan(/\[\[([^\]\n|]+)(?:\|[^\]\n]*)?\]\]/).flatten
  links.concat(prose.scan(/\]\(<?([^)>\n]+)>?\)/).flatten)
  links.map { |l| resolve(source, l, lookup, paths) }.compact.uniq.each do |target|
    next if target == source
    backlinks[target] << source
    edges << {source: source, target: target}
  end
end
# Only publish dates for paths that survived the same filters as tree.json.
recent = bodies.keys.map do |path|
  stamp, status = Open3.capture2('git', '--literal-pathspecs', 'log', '-1', '--format=%ct', 'HEAD', '--', path)
  abort "Cannot read history for #{path}" unless status.success?
  {path: path, updatedAt: Time.at(Integer(stamp)).utc.iso8601}
end
recent.sort_by! { |item| [item[:updatedAt], item[:path]] }
recent = recent.reverse.take(50)

{'recent' => recent, 'tree' => entries, 'search' => search, 'backlinks' => backlinks,
 'graph' => {nodes: bodies.keys, edges: edges}}.each do |name, data|
  File.write(File.join(output, name + '.json'), JSON.generate(data) + "\n")
end
puts "#{bodies.size} notes, #{entries.size - bodies.size} assets, #{edges.size} links"
