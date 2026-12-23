"""KLayout views of actual routed metal. Color is keyed to the routing layer."""
import klayout.lay as lay
v=lay.LayoutView()
v.load_layout("physical/telemetry.gds",0)
v.max_hier()
v.set_config("background-color","#071421")
v.set_config("grid-visible","false")
v.set_config("text-visible","false")
v.set_config("show-cell-boxes","false")
v.zoom_fit()
palette={11:0x173547,13:0x23577c,15:0x38b1ac,17:0x408dec,19:0xf5c358,
         21:0xdb715d,23:0xb996ff,25:0x99ee84,27:0xe96394,29:0xf9f6df}
it=v.begin_layers()
while not it.at_end():
    z=it.current()
    layer=z.source_layer
    z.visible=(layer in palette)
    if z.visible:
        z.fill_color=palette[layer]
        z.frame_color=palette[layer]
        z.dither_pattern=0
        z.width=0
    it.next()
v.save_image("physical/layout.png",1800,1800)
