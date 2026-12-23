# SPGreatRiver — 大河地块叠加贴花（首个美术原型）

用途：放在大河（机制上是 Coast/Ocean 水面）的 Feature 上，作为**纯视觉叠加层**。
水面本体仍由游戏现有地形/水体渲染提供，因此与相邻陆地、海岸、普通水面的过渡交给
原版水体 shader 处理；本贴花只在格子中心叠加一层半透明的流纹/波光，并在六边形边缘
淡出到全透明，避免相邻格之间出现硬接缝。

注意：大河格本身是**整格水面**，格内没有陆地；两岸由相邻的普通陆地格提供。
如果要做成“同一格内两岸陆地 + 中间河道”的视觉，需要另做不透明的地貌/河岸模型方案，
当前这个贴花不是那种结构。

## 文件

| 文件 | 说明 |
|---|---|
| `SPGreatRiver.blend` | 源文件（Blender 5.3，点顶六边形，6 个三角形，UV 已展开） |
| `SPGreatRiver.fbx` | 导出中间文件（NB2 输入，Y-up） |
| `SPGreatRiver.gr2` | 游戏模型；`BuildingShader`，材质 `MaterialGreatRiver` |
| `SPGreatRiver.fxsxml` | 模型描述；引用 `SPGreatRiver.gr2` 与两张贴图 |
| `SPGreatRiver_DIFF.png` | 源贴图（1024×1024 RGBA） |
| `SPGreatRiver_DIFF.dds` | 游戏贴图（DXT5/BC3，含完整 mip，1024×1024） |
| `blacksref_sref.dds` | 无反射 SREF（原版 212 字节黑贴图，直接从原版资产复制） |
| `SPGreatRiver_preview.png` | 六边形地图模拟预览：中间一排大河格为水面，上下相邻格为陆地（两岸由相邻的普通陆地格提供；**非实机截图**） |
| `SPGreatRiver_preview_sp64.png` | sp64 自建渲染器离线原型：8 个格心主河道（默认宽 36，约 56% 格宽）+ 沿六边形边走的细支流（经收窄连接段在顶点汇入）+ 右侧河口平滑放宽；使用原版河流 WaterShader；背景纯色是陆地占位，六边形格线由预览脚本叠加 |

## 几何与 UV

- 朝向：pointy-top 六边形（顶点在上下，平边在左右），与 Civ5 六邻接方向一致。
- 尺寸（游戏世界单位，模型节点局部坐标）：**对边宽 64**，顶点高 73.9008，位于 XY 平面，
  原点在格中心，**高度 Z = +0.5**（贴地/贴水面偏移，避免 z-fighting；以原版 Atoll 的偏移量为参考）。
- 顶点 7 个（六边形 + 中心点）+ 6 个三角面；法线朝上（GR2 中为 +Y）。
- UV 线性平面映射：`u = (x + 32) / 64`，`v = (y + 36.9504) / 73.9008`。
  贴图内的六边形蒙版按同一坐标生成，边缘 alpha 淡出。

## 材质

- Shader：`BuildingShader`；材质名 `MaterialGreatRiver`；
  Diffuse = `SPGreatRiver_DIFF.dds`，SREF = `blacksref_sref.dds`。
- 贴图 alpha 参与透明叠加（alpha 均值约 0.136，最高约 0.55）。参考 Tomatekh's
  Ocean Currents & Trenches 的 Trench 贴花也是 `BuildingShader` + 带 alpha 的 DDS。
- **待实机验证**：如果游戏里该材质显示为不透明六边形面片，需要借用原版/参考模组里
  已配置好 alpha 混合 render state 的贴花材质实例（见 `E:\CIV5MOD\21_art_tools\scripts\gr2_improvement_build.py`
  里“贴花材质借壳”的说明），再重新导出 GR2。

## 建议的 ArtDefine（尚未写入 DB）

```sql
INSERT INTO ArtDefine_LandmarkTypes(Type, LandmarkType, FriendlyName)
VALUES ('ART_DEF_FEATURE_SP_GREAT_RIVER', 'Resource', 'SP_GREAT_RIVER');

INSERT INTO ArtDefine_Landmarks
  (Era, State, Scale, ImprovementType, LayoutHandler, ResourceType, Model, TerrainContour)
VALUES ('Any', 'Any', 1.0, 'ART_DEF_IMPROVEMENT_NONE', 'SNAPSHOT',
        'ART_DEF_FEATURE_SP_GREAT_RIVER', 'SPGreatRiver.fxsxml', 0);
```

Feature 的 `ArtDefineTag` 指向 `ART_DEF_FEATURE_SP_GREAT_RIVER`。`LayoutHandler` 用
`SNAPSHOT`（单模型贴花不需要 RANDOM 的多变体）。

## 比例与后续

- 64 世界单位/格的假定来自现有 SP 模型（`PolyWaterCity` 0.25 缩放后约 56×48，
  `North American Encampment` 约 63×63）；若进游戏发现覆盖不全/过大，改
  `ArtDefine_Landmarks.Scale` 即可（或在 NB2 重新 `--scale-mesh`）。
- 当前只是**无方向流纹叠加**；每格使用同一张图，靠边缘淡出保证无缝。若之后需要
  “河心线”严格沿河流走向连续，可在此基础上再做方向变体（直 3 / 弯 6 / 端 6），
  生成逻辑按连接掩码选 Feature 变体，不用 Lua（只用引擎/地图脚本放置）。
- 贴图颜色参考原版 `river_diffuse.dds`（蓝）与 `river_diffuse_new.dds`（深青绿），
  叠加到原版水体 shader 之上后整体色调还需实机校准。

## sp64 河道原型

- 原型工具：`MPDLL/sp64/render/tools/greatrivershot`（`render/build.py --target greatrivershot` 构建）。
- 做法：从 8 个相邻格心（点顶六边形，64 世界单位格宽）走 Catmull-Rom 生成中心线，再展开成
  一条连续三角带（宽 36 世界单位，可用 `--ribbon-width` 调整），用原版河流 WaterShader pass 4 绘制；拐弯完全由几何生成，
  不需要每格的方向变体。
- `SPGreatRiver_preview_sp64.png` 是 960×600 离线结果，目标背景清成陆地色，只画河道，
  六边形格线由 `greatrivershot/grid_preview.py` 叠加（仅预览标注）；
  本轮把支流改成沿六边形边走、在六边形顶点处经收窄连接段汇入；河口放宽改用 smoothstep；
  细支流尚未替换成真正的原版边河网格，岸线/水体的地形混合也要等 server 集成。
  真正接入 server 渲染时需要把底层地形当陆地画，再叠加这条水带，并补河岸材质。

## 重建命令（参考）

```powershell
# PNG -> DDS
python E:\CIV5MOD\21_art_tools\scripts\dds_encode.py SPGreatRiver_DIFF.png SPGreatRiver_DIFF.dds
# FBX -> GR2（原始 FBX 坐标乘了 100，所以再缩 0.01）
E:\CIV5MOD\00_tools\10_run\NB2CLI\NexusBuddy2.exe --fbx-model SPGreatRiver.fbx raw.gr2 BuildingShader MaterialGreatRiver --tex SPGreatRiver_DIFF.dds blacksref_sref.dds
E:\CIV5MOD\00_tools\10_run\NB2CLI\NexusBuddy2.exe --gsd E:\CIV5MOD\20_vanilla_assets\gsd\featuremodels_stringdatabase.gsd --scale-mesh raw.gr2 SPGreatRiver.gr2 all 0.01
```

`Super Power ...civ5proj` 已登记 `SPGreatRiver.fxsxml`、`SPGreatRiver.gr2`、
`SPGreatRiver_DIFF.dds`、`blacksref_sref.dds` 及文件夹。
