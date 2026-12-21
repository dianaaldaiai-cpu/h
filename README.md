# LiquidBars

Liquid Glass bottom bar for **Instagram** and **YouTube** on jailbroken iOS 14 - 18.
Glass renderer taken from [dylv/liquidass](https://github.com/winaviation-tweaks/liquidass)
(CC BY-NC 4.0, non-commercial). See `NOTICE.md`.

## Get the .deb (GitHub Actions)

1. Create a GitHub repo and push this folder to it.
2. Open the **Actions** tab, the `build` workflow runs on every push
   (or press **Run workflow**).
3. Download the `.deb` from the run's **Artifacts**, or from **Releases -> Latest build**.

| file | for |
|---|---|
| `iphoneos-arm64` | rootless (Dopamine, palera1n rootless) |
| `iphoneos-arm` | rootful |
| `iphoneos-arm64e` | roothide |

Local build: `make package FINALPACKAGE=1` (needs Theos + iOS 16.5 SDK).

## Important

- The package **bundles the backboardd part of liquidass** (it draws the refraction).
  It `Conflicts` with the original `dylv.liquidass`, so remove that one first.
  You then lose the SpringBoard glass (dock, folders...), this package is only for the apps.
- Respring (or relaunch the apps) after installing.
- Turn it off per-host with the original prefs key `TabBar.Enabled` = false in
  `dylv.liquidassprefs`, or `Global.Enabled` = false.
- Debug: set `Debug.Logging.Enabled` = true in `dylv.liquidassprefs`, then look for
  `[LiquidBars] bar found` in the log. It prints which view it picked as the bar.

## How it works

Instagram and YouTube don't use `UITabBar`, so liquidass' own tab bar hook never touches them.
`Hooks/AppBars.x` finds the bar (Instagram: `IGTabBar` / `IGTabBarButton`; YouTube: the lowest
parent that holds two or more `YTPivotBarItemView`), hides the stock background, and inserts
the same vibrance + `LGLiveBackdropView` ("TabBar" preset) stack the original uses, plus a
capsule behind the selected tab.
