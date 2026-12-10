# Change Logs

## v0.0.6

 - add style presets ( `mod.styles` ): default, thin ( 細環 ), dense ( 緊密 ), inward ( 大的在內 ), mono ( 單色 )
 - sync `pkg.version` in the module with `package.json`


## v0.0.5

 - specify the `@makechart/base` version in `extend` ( `^0.2.2` ), instead of always loading the latest base ( main )


## v0.0.4

 - add `tabinfo`: descriptions ( en / zh-TW ) of the config sections, shown on the section tabs in the makechart style panel ( needs @plotdb/chart >= 3.17.0 )


## v0.0.3

 - add `desc` ( en / zh-TW ) to the config items, shown under the label in the makechart style panel


## v0.0.2

 - extend the lite base ( `@makechart/base` `lite/index.html`, no d3 ): needs `@makechart/base` >= 0.2.0
   and `@plotdb/chart` >= 3.7.0. scales / shapes / transitions use `chart.utils`, and transitions run on
   `chart.anim`, so animation can be recorded frame by frame ( `anim.manual` / `step` )
 - fix bug: after a data update, labels were placed by DOM order and could mismatch their arcs
 - fix bug: removed items left zero-sized paths behind ( their removal was cancelled by the next transition )
 - add test cases ( `test/index.ls`, run with `npm test` via `@makechart/viewer` )


## v0.0.1

init release
