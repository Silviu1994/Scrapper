# Scrap Town surface materials

Both PNGs were generated with the built-in ImageGen tool. Godot imports them locally with mipmaps. The game uses no image generation service at runtime.

[wear.png](wear.png) supplies the wear mask for painted surfaces and breakup for the dust particles. [quarry.png](quarry.png) supplies color and small-scale variation for soil, rock, dirt, concrete and asphalt.

- [Paint](paint.gdshader) uses a satin finish for enamel, brushed highlights for steel and separate responses for glass and rubber. [Geo](../../scripts/systems/geometry.gd) selects these finishes and caches rounded meshes for close-up details. Keep ordinary box geometry for repeated parts that use static batching.
- [Dirt](dirt.gdshader) is the plot's ground, drawn in world coordinates so no seam or tile shows. It and the desert share the parked crawler's position for contact shading. The ground collider belongs to the desert.
- [Driveway](driveway.gdshader) is pale concrete; its joints and cracks are geometry.
- [Sky](dust_sky.gdshader) provides the daylight gradient, clouds and reflections. [My Plot](../../scenes/plot.tscn) supplies the sun, fill light and haze.

## Static geometry

`Geo.batch_static(parent)` combines compatible boxes and cylinders directly under the same parent. The paint shader reads each instance's RGB tint and uses the fourth channel to select enamel, steel, rubber or glass. Instances share unit meshes. Tiny fittings stay separate from larger panels so they can be hidden at distance. Keep independently animated parts under their own pivots. Give a mesh a name before batching if a script needs direct access to it later.

## Generation prompts

### wear.png

> Game material texture map, square, fully tileable on both axes with seamless edges, flat orthographic scan straight on, fills 100 percent of the frame. Grayscale seamless grunge mask texture, medium-grey painted industrial steel after decades in a dry quarry. It is a tightly cropped 1 meter by 1 meter piece of uninterrupted featureless flat sheet metal with no borders, just surface wear. Mid grey even base value around 60%, subtle clouded variations in the paint, irregular clusters of dark chipped paint with pinhole pitting and tiny ragged flecks, fine thin scratch marks of different lengths and directions, subtle vertical grime trails, abraded lighter silver flecks. Rich microdetail at fine and medium scale, worn but not destroyed. Pure monochrome. No panel edges, no joints, no bolts, no holes, no symbols, no distinct silhouette, nothing else. Diffuse neutral lighting, no cast shadows, no highlights, no directional lighting or vignetting, matching brightness and value across entire field. No borders, text, watermarks or UI.

### quarry.png

> Game material texture map, square, fully tileable on both axes with seamless edges, flat orthographic scan straight on, fills 100 percent of the frame. A photorealistic seamless PBR albedo texture of dry compacted desert quarry floor, warm muted dusty tan ochre soil and occasional reddish earth. A 3 by 3 meter area. Flat sand baked by heat, fine gritty dust interspersed with many tiny patches of pea gravel and small scattered angular stones in assorted sizes, some very subtle hairline cracks, irregular distribution with ample quiet dusty areas and windswept streaks. No large rocks, no plants, no tracks, no landmarks, no footprints. Earthy and desaturated. Diffuse neutral lighting, no cast shadows, no highlights, no directional lighting or vignetting, matching brightness and value across entire field. No borders, text, watermarks or UI.
