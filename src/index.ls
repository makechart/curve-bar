module.exports =
  pkg:
    name: 'curve-bar', version: '0.0.6'
    # lite: 不帶 d3 的 base. 補間改用 chart.anim, 可以逐格錄影 ( 見 @plotdb/chart utils/anim )
    extend: {name: "@makechart/base", version: "^0.2.2", path: "lite/index.html"}
    dependencies: []

  init: ({root, context, pubsub}) ->
    pubsub.fire \init, mod: mod {context}

mod = ({context}) ->
  {chart} = context
  {scale: Scale, shape, anim: {join}} = chart.utils
  svgns = "http://www.w3.org/2000/svg"
  sample: ->
    raw: [1 to 5].map (val) ~> {val: (10 * Math.random!).toFixed(1), name: "N#{val}"}
    binding:
      name: {key: \name}
      value: {key: \val}
  # 樣式預設集: 網站先把設定重設成預設值, 再深度合併 config. 所以只寫跟預設不同的部分
  styles:
    * id: \default, name: {en: "Default", "zh-TW": "預設"}, config: {}
    # 細環, 環與環之間留比較大的空隙
    * id: \thin, name: {en: "Thin rings", "zh-TW": "細環"}
      config: curve: {padding: 0.45, hole: 0.4}
    # 粗環緊靠, 中間的洞小
    * id: \dense, name: {en: "Dense", "zh-TW": "緊密"}
      config: curve: {padding: 0.03, hole: 0.2}
    # 最大的在最內圈
    * id: \inward, name: {en: "Largest inside", "zh-TW": "大的在內"}
      config: sort: \asc
    # 同一色系由深到淺 ( 最淺的也要看得出來 )
    * id: \mono, name: {en: "Monochrome", "zh-TW": "單色"}
      config:
        palette: {colors: <[#08306b #0b4a8f #1763ad #2b7bc4 #4592d0 #62a8dc #84bde6 #a6d0ee]>}
  config: chart.utils.config.from({
    preset: \default
    legend: \legend
  }) <<<
    sort: type: \choice, values: <[asc desc none]>, default: \desc, desc: {en: "order of the rings: desc puts the largest value on the outside, asc puts it on the inside, none keeps the data order", "zh-TW": "圓環的排列順序：desc 最大值在最外圈，asc 最大值在最內圈，none 照資料原本的順序"}
    curve:
      padding: type: \number, default: 0.1, min: 0, max: 1, step: 0.01, desc: {en: "space between the rings, as a fraction of each ring's slot ( 0 to 1 )", "zh-TW": "圓環之間的間距，以每圈所佔寬度的比例表示 ( 0 到 1 )"}
      hole: type: \number, default: 0.5, min: 0, max: 1, step: 0.01, desc: {en: "size of the empty center, as a fraction of the radius ( 0 to 1 )", "zh-TW": "中間留空的大小，以半徑的比例表示 ( 0 到 1 )"}
  # 段落 ( tab ) 的說明, key 是段落的路徑. preset 的段落由 chart.utils.config.tabinfo 掛上來, 共用的 common 與各處的 font 段落由核心補
  tabinfo: chart.utils.config.tabinfo({legend: \legend}) <<<
    curve: desc: {en: "spacing between the rings and the size of the empty center", "zh-TW": "圓環之間的間距與中間留空的大小"}
  dimension:
    value: {type: \R, name: "value"}
    name: {type: \N, name: "name"}
  init: ->
    @gview = @layout.get-group \view
    @g = @gview.appendChild document.createElementNS(svgns, \g)
    @tint = tint = new chart.utils.tint!
    @parsed = []

    @arc = shape.arc!
      .innerRadius 0
      .outerRadius 100
      .startAngle 0
      .endAngle(Math.PI / 2)

    @legend = new chart.utils.legend do
      root: @root
      name: 'legend'
      shape: (d) -> @setAttribute \fill, tint.get d.text
      layout: @layout
    @legend.on \select, ~> @parse!; @bind!; @resize!; @render!

  parse: ->
    @tint.reset!
    @parsed = @data.map (d,i) ~>
      ret = {_i: i} <<< d
      if !(n = @parsed.filter(-> it._i == i).0) => return ret
      ret <<< n{cur, old}
      return ret

    # 同 d3.extent: 略過 null / NaN
    vs = @parsed.map(-> it.value).filter -> it? and it >= it
    @extent =
      v: if vs.length => [Math.min.apply(Math, vs), Math.max.apply(Math, vs)] else [undefined, undefined]
    @legend.data @parsed.map -> {key: it.name, text: it.name}

  resize: ->
    @root.querySelector('.pdl-layout').classList.toggle \legend-bottom, (@cfg.legend.position == \bottom)
    @legend.config({} <<< @cfg.legend)
    @legend.update!
    @layout.update false
    @parsed.sort (a,b) ~>
      if @cfg.sort == \asc => b.value - a.value
      else if @cfg.sort == \desc => a.value - b.value
      else a._idx - b._idx
    box = @layout.get-box \view
    @layout.get-node \view .style.width = "#{box.height}px"
    @layout.update false
    box = @layout.get-box \view
    [w,h] = [box.width, box.height]
    size = Math.min(w,h)
    @scale =
      v: Scale.linear!domain [0, @extent.v.1] .range [0, Math.PI * 3 / 2]
      r: Scale.band!
        .domain (@parsed.filter(->!it._removing).map (d,i) -> i)
        .range [@cfg.curve.hole * size/2, size/2]
  render: ->
    {scale} = @
    bw = @scale.r.bandwidth!
    @arc.cornerRadius bw/2
    if @cfg? and @cfg.palette => @tint.set(@cfg.palette.colors.map -> it.value or it)
    @legend.render!
    _parsed = @parsed.filter ~> @legend.is-selected it.name
    _parsed.map (d,i) ~>
      d.old = d.cur or {a: 0, ri: scale.r(i) + bw/2, ro: scale.r(i) + bw/2}
      d.cur =
        a: scale.v(d.value)
        ri: scale.r(i) + bw/2 - bw/2 * (1 - @cfg.curve.padding)
        ro: scale.r(i) + bw/2 + bw/2 * (1 - @cfg.curve.padding)

    interpolate-arc = (a1, a2, i) ~> (t) ~>
      @arc
        .startAngle 0
        .endAngle (a2.a - a1.a) * t + a1.a
        .innerRadius (a2.ri - a1.ri) * t + a1.ri
        .outerRadius (a2.ro - a1.ro) * t + a1.ro
      @arc!

    box = @layout.get-box \view
    @g.setAttribute \transform, "translate(#{box.width / 2},#{box.height / 2})"
    tween = (n, attrs, opt = {}) ~> @anim.tween n, attrs, {duration: 350} <<< opt
    key = (d) -> d._idx

    pj = join root: @g, tag: \path, cls: \data, data: _parsed, key: key
    # 移除的先縮回 0 再拿掉 ( d3 版的移除會被接著的補間取消, 縮成 0 的 path 一直留著 )
    pj.exit.map (n, i) ~>
      d = n.__data__
      d._removing = true
      d.old <<< d.cur{a,ri,ro}
      d.cur <<<
        a: scale.v(0)
        ri: scale.r(i) + bw/2 - bw/2 * (1 - @cfg.curve.padding)
        ro: scale.r(i) + bw/2 - bw/2 * (1 - @cfg.curve.padding)
      tween n, {d: interpolate-arc(d.old, d.cur, i)}, {remove: true}
    pj.nodes.map (n, i) ~>
      d = n.__data__
      tween n, do
        d: interpolate-arc d.old, d.cur, i
        fill: @tint.get d.name or d._idx

    # 移除後又加回來的 path 會排到最後; 把標籤移到它們後面, 維持標籤疊在 path 上
    Array.from(@g.querySelectorAll ":scope > text.label").map ~> @g.appendChild it
    lj = join root: @g, tag: \text, cls: \label, data: _parsed, key: key
    lj.exit.map (n) ~>
      @anim.interrupt n
      n.remove!
    lj.enter.map (n, i) ->
      d = n.__data__
      n.setAttribute \opacity, 0
      n.setAttribute \y, -scale.r(_parsed.indexOf d)
      n.setAttribute \dy, -bw * 1/4
    lj.nodes.map (n, i) ->
      d = n.__data__
      n.setAttribute \dominant-baseline, \center
      n.setAttribute \text-anchor, \end
      n.setAttribute \x, \-.5em
      n.textContent = d.name
      tween n, {opacity: 1, y: -scale.r(i), dy: -bw * 1/4}
