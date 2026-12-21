# Credits and license

LiquidBars is a derivative work of **Liquid (Gl)ass** ("liquidass") by **dylv**
(https://github.com/winaviation-tweaks/liquidass), licensed under
**CC BY-NC 4.0** (https://creativecommons.org/licenses/by-nc/4.0/).
That license applies to this whole project: **non-commercial use only**, with
attribution.

## What comes from liquidass (unchanged)

- `Shared/` - the Liquid Glass renderer (LGLiveBackdropView, glass host presets,
  preference support). The "TabBar" preset is used as is, so the pill looks like
  the original tweak's tab bar.
- `LiquidAssBackboardd/` - the backboardd component that registers the custom
  `dylv.liquidglass.*` Core Animation filters (the refraction shader).
- `LICENSE` - the original license text.
- The vibrance view in `Hooks/AppBars.x` is adapted from `Hooks/TabBar.x`.

## What is new here

- `Hooks/AppBars.x` - finds the Instagram (`IGTabBar`) and YouTube
  (`YTPivotBarItemView`) bottom bars, removes their stock background and puts
  the glass pill behind the buttons.
- `Makefile`, `control`, `LiquidBars.plist`, `.github/workflows/build.yml`.

Changes were made to the original; this is not endorsed by its author.
