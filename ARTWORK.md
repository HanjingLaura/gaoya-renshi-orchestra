# 高雅人士乐团美术素材

大厅、曲目封面、剧场、定制图标、台座、背饰、奖章与全部 16 位整绘「高雅人士企鹅」乐手、6 套整绘指挥家造型均由内置图像生成工具按参考形象统一绘制，并经自动化纯白背景泛洪抠图 + 封闭镂空去白处理（`int32` 亮度计算 + 连通域筛选，保护墨镜高光与象牙白礼帽/袖口）及尺寸校准。

## v2.0 形象统一与零穿帮重构

- **参考形象对齐**：统一光滑 3D 搪胶梨形身材、哑光黑礼帽、方框厚墨镜配明亮白色反光、自信橙色扁喙、光洁纯白肚皮配单条极简黑领带（取消多余衬衣领口与绒毛纹理）。
- **6 套整绘指挥家造型**（[网页版](web/assets/skins) / [Godot 版](godot/assets/skins)，透明立绘高 `566px`）：`skin_classic`（经典黑领带）、`skin_maestro_cape`（星空指挥披风）、`skin_vienna_tux`（维也纳燕尾服）、`skin_guofeng`（青瓷鎏金长衫）、`skin_royal_gold`（皇家鎏金礼装）、`skin_midnight_jazz`（午夜星爵西装）。
- **16 位整绘「高雅人士企鹅」乐手立绘**（[网页版](web/assets/penguins3d) / [Godot 版](godot/assets/penguins)，高 `566px`，严格保持乐器支架与叉腰三角镂空透明）：
  - 原有 10 位重绘：`flute`、`clarinet`、`trombone`、`french_horn` / `french-horn`、`drum_kit` / `drum-kit`、`oboe`、`violin`、`cello`、`piano`、`snare_drum` / `snare-drum`。
  - 新增 6 位：`guzheng`（古筝）、`erhu`（二胡）、`pipa`（琵琶）、`saxophone`（萨克斯）、`trumpet`（小号）、`marimba`（马林巴）。
- **4 款严格后置荣耀背饰**（[网页版](web/assets/back) / [Godot 版](godot/assets/back)，`640×512` 透明 PNG，渲染层级严格位于角色身后 `z < body`）：`back_crest`（金桂乐章纹章）、`back_wings`（星辉交响羽翼）、`back_ink_fan`（水墨丹青扇轮）、`back_astrolabe`（巴洛克星盘）。
- **4 款专属舞台台座**（`600×200` 透明 WebP，仅对边缘连通背景泛洪去底，保留深色台面不透明，渲染层级严格位于脚底之下 `z < feet`）：`podium.webp`（星空鎏金台）、`podium_vienna.webp`（维也纳大理石台）、`podium_celadon.webp`（青瓷莲纹玉台）、`podium_prism.webp`（星轨棱镜台）。
- **新增 9 张曲目封面与视觉刷新**：
  - `track-12.webp` ~ `track-16.webp`（`512×512` WebP）：依次对应《彩云追月》《蓝色多瑙河》《卡门序曲》《十面埋伏》《野蜂飞舞》。
  - `track-17.webp` ~ `track-20.webp`（`512×512` WebP，v3.0 新增）：依次对应《命运交响曲》（暴雨维也纳大厅、金色闪电、大提琴与圆号）、《康康舞曲》（巴黎美好时代剧场、水晶吊灯、小号与小提琴）、《梁祝》（月夜江南荷塘、双玉蝴蝶、古筝与二胡）、《匈牙利舞曲第五号》（烛光布达佩斯沙龙、火焰小提琴与三角钢琴）。四张均无文字无边框，统一交响音乐厅手绘质感。
  - `lobby.webp`（`1600×900` WebP）：按参考形象重新绘制指挥家与 7 位乐手群像，右侧保留干净深蓝星空菜单区。
  - `godot/assets/ui/app_icon.png`（`256×256` RGBA PNG）：同步更新为参考形象高雅企鹅指挥图标。
- **舞台定制零穿帮素材**：
  - `costumes.webp`（`512×512` 透明 WebP）：金白指挥棒斜穿蓝宝石与香槟金切面星芒菱镜，匹配大厅底部其余 3D 图标的暖金左上 / 冰蓝右上打光。
  - 4 套程序化打击特效（`fx_prism` 星辉棱镜、`fx_gold_notes` 金色乐章、`fx_petal` 绯红花雨、`fx_celestial` 银河星爆）与 4 款舞台光环（含 `aura_baroque` 殿堂金芒，网页版含 `web/assets/art/aura-baroque.svg`）。
- 旧版纸娃娃换装资源 `paperdoll/` 与早期废弃目录均已彻底移除。
- 画面以 1280 × 720 为基准，剧场采用同一消失点和地平线。月光天鹅、绯红歌剧和青瓷茉莉以 `concert.webp` 为参考图。
- 按钮文字、分数、评级和音轨由程序绘制，保留动态内容。

## 历史基础提示词存档（v1.0）

## lobby.webp

> 注：本轮已重新生成大厅主视觉，将三位乐手统一替换为经典「高雅人士企鹅」（哑光黑礼帽、黑墨镜、白领黑领带、冷幽默自信神态），保留左侧指挥/演奏构图与右侧深蓝星空留白。

```text
Ultra wide horizontal 16:9, 1920x1080 full bleed key illustration for an original premium orchestral rhythm game. NO letters, NO UI, NO text. Cinematic stylized 3D animated feature quality, sharp and graphic, dramatic wide-angle low camera in a surreal starry concert theatre. On LEFT half absolutely huge charming and very cool young round plump emperor penguin maestro in a tailored midnight blue tailcoat with small elaborate embroidered gold epaulettes, flamboyant scarlet bowtie, black swept feather tuft, orange beak open smiling, glossy black sunglasses reflecting bright stars. Dynamic powerful pose leaping mid-conduct with a single straight thin glowing golden conductor's baton up diagonally to top right, other flipper out, orange feet kicked to us. He is the star. His entire face centered at x=30% y=36%, head very big and readable. His two small tuxedo penguin friends on far left and behind at x=50%, one plays violin, one plays golden French horn. Swirling silky ribbons of glowing golden music staves, a few beautiful floating embossed 3D gold eighth notes in the foreground and loose white score sheets curve from lower left AROUND the star penguin. Behind, a monumental golden astronomical dial, royal theatre balconies, an airy sea of dramatic blue clouds in a cobalt night sky with cyan nebulae. Deep blue violet and radiant sapphire, rich cyan rim light on feathers from behind and strong warm honey gold key, accents of coral. Spectacular, high contrast, sophisticated, tactile, jubilant. CRITICAL composition: keep the rightmost 43% mostly quiet rich deep midnight navy starry sky, subtle depth and very faint clouds, empty for later game title and menu. All characters must stay on the left. No human, no text, no watermarks, no black bars, no borders.
```

## title.webp

```text
A professional original typographic game title logo isolated on a fully transparent background. Huge legible exact Simplified Chinese text "高雅人士乐团" in ONE horizontal line, exactly these SIX glyphs, well kerned, heroic bold stylized lively sweeping calligraphic Ming serif display characters, subtle dynamic rising baseline, rich beveled 3D gleaming warm ivory to champagne GOLD gradient faces, gold extruded polished trim with very dark midnight sapphire shadow and a few sparkling star glints. Integrated elegant curving musical staff underline with a gold treble clef and two tiny music notes and a small playful red bow tie, restraint, premium orchestral fantasy game. The Chinese text must absolutely dominate. Wide horizontal aspect ratio 3:1. Just the single line of six Chinese characters, absolutely NO other text or letters or English or banner or backing badge, no scenery, no character, no frame, no vignette. Clean alpha cutout, entire logo visible for compositing over dark blue art, 4% breathing room.
```

## play.webp

```text
Create a single pro game UI asset, a spectacular very wide horizontal EMPTY blank button for orchestral fantasy adventure. Aspect ratio 4.5:1 wide panoramic isolated on TRANSPARENT BACKGROUND. Perfectly symmetrical front view. Fine polished beveled gold rim with tilted cut corners frames a broad, smooth, luminous rich honey golden yellow enamel button face with subtle diagonal highlights, ivory gold at top fading to amber-orange at bottom. A subtle inset gold line around the edge. Dynamic stylized small golden feathered wings pointing upward and outwards at the extreme left and right ends, backed by small folded crimson red silk ribbon tails at bottom corners and one small faceted sapphire blue gemstone embedded in the base of each wing. The button surface is wide and empty; absolutely no text, no numbers, no play symbol, no icons or marks in the middle. Minimum 70% width of canvas is blank golden button face. AAA rhythm game, cartoon stylization, exquisite tactile 3D, confident wide silhouette, very readable and clean, warm metallic glints on gold edges. Crisp alpha cutout, tightly framed but fully visible, no scenery, no haze, no drop shadow, no border.
```

## levels.webp / costumes.webp / tasks.webp / friends.webp

> 注：本轮已单独重绘 `friends.webp`（并做纯白背景泛洪抠图），将双企鹅图标替换为并肩站立的经典「高雅人士企鹅」，保留金暖左上/冰蓝右上打光。

```text
Square transparent PNG game UI sprite sheet in a strict 2 by 2 grid of FOUR separate beautiful colorful deluxe 3D icons on fully transparent background. Equal visual weights and sizes. Each icon is centered EXACTLY in its own quadrant with transparent margins and wide gaps for cutting. Premium collectible orchestra game artwork with polished beveled gold edges, glossy colorful enamel, warm gold softbox from top left, cool bright blue rim lighting from right, sharp contours, readable at tiny sizes. TOP LEFT: open ivory sheet music songbook with big sculpted golden eighth note hovering, rich blue hard cover. TOP RIGHT: jaunty dark purple top hat with a magenta satin band, a little bright cyan feather and gold treble clef. BOTTOM LEFT: rich scarlet red gift box with oversized gold ribbon bow, little gold star charm. BOTTOM RIGHT: two charming chubby black and white baby penguins with orange beaks wearing tiny blue and red bowties smiling shoulder to shoulder. Absolutely no UI frames, no background plates, no words, no letters, no numbers, no squares, no border or divider lines, no floor or contact shadows. 1536x1536 square canvas.
```

## track-1.webp … track-11.webp

```text
A single exact rectangular sprite sheet of TWELVE different SQUARE music album covers arranged in exact grid of FOUR columns by THREE rows, all equal square size, no gaps or borders, edge to edge touching, aspect ratio of entire image is 4:3 landscape. No lettering at all. All panels are striking premium stylized 3D hand-painted fairytale orchestral rhythm game cover art, one BOLD LARGE centered iconic object per cover, intense atmospheric gradient skies and painterly backgrounds, bright vivid contrasting colors, glints and stardust, warm golden hour key light with blue rim, lovely rich nuanced light and texture. No words, absolutely no text. Ordered LEFT TO RIGHT:
ROW ONE (4 squares): [1. Big golden five-pointed star against sapphire galaxy floating over blue clouds with a silvery crescent moon] [2. White dove spreading wings against spectacular radiant amber sunburst sky] [3. Two golden Christmas bells with red satin ribbon and holly, mint green snow] [4. Military marching drum in scarlet and gold, two drumsticks and red flags, deep crimson]
ROW TWO (4 squares): [5. Bright pink flowering blossom tree by stream in green spring meadows] [6. White sails of historic sailing ship on aqua blue Atlantic ocean at orange sunset] [7. Beautiful ornate golden violin and ivory roses against purple curtains] [8. Red rose on piano keys in dusky pink candlelight]
ROW THREE (4 squares): [9. Sunlit Ottoman mosque domes in silhouette against deep orange and dark sapphire sunset with crescent] [10. Majestic white swan on midnight blue moonlit lake] [11. Closeup white jasmine blossoms in China garden with jade green leaves and misty green mountains] [12. Luminous gold treble clef against royal navy starry sky].
Maintain grid exactly 4 across and 3 rows, no lines between squares, no numbers, no labels, no typography.
```

## concert.webp

```text
Create a landscape 16:9 game background, 1920 x 1080 full bleed, no UI no words. Symmetrical centered perspective toward a celestial classical concert amphitheatre in the clouds at night, front view from a low camera. A vast, almost black royal indigo open night sky with breathtaking cobalt and violet nebulae, tiny stars. A luminous slender brass astronomical clock ring rising like a halo at the distant horizon centered on the vanishing point x=50% y=33%, with one bright four-point star at its hub, a subtle gold astrolabe and constellations. Wondrous baroque golden theatre balconies with tiny warm amber lamps sweep back into the distance on the far left and right flanks only. Long angular slanted glints and beautiful beams of light over the balconies in icy turquoise on the left, fuchsia and rose on the right. Delicate flowing golden staves of light cut like shooting stars along the very edges of frame towards the horizon. Soft rolling luminous blue fantasy clouds beneath the balconies. Bottom third near-black dark blue polished stage floor with a little reflected light on outer edges. Central 50% space is mostly empty deep dark blue, for later game play. No runway, no road, no people, no characters, no instruments, no words, no bars, no musical notes, no buttons, no stairs. High-end cinematic 3D fantasy rhythm game environment art, polished exquisite details, confident large shapes, elegant cinematic chiaroscuro, dramatic perspective depth, volumetric light, incredible saturated blues. Keep it dark, quiet and readable in the center.
```

## swan.webp

```text
Repaint this original premium rhythm game background in the theme of Swan Lake. Preserve the exact 16:9 camera perspective and layout: unchanged thin astronomical clock ring centered at X=50%, Y=30%, vanishing point and stage floor line exactly as original. Replace the golden arches at left and right with a silvery, crystalline, magical fairy-tale lakeside palace, arches at the very sides lit by hundreds of softly glowing icy pearl lanterns. Huge luminous white swans in profile with wings half spread gracefully float at the very edges of the lake in the middle distance left and right. Wispy low mist, silver sparkles. A full delicate pale moon at the hub of the silver clock, deep indigo sky with brilliant ice blue aurora ribbons and stars. Make it feel like an elegant winter ballet. The lower third is an empty near-black glossy blue lake stage. Centre and background stay dark to place music notes over later. NO interface, people, signage or text.
```

## crimson.webp

```text
Repaint this original premium rhythm game background in the theme of a red velvet grand opera house with a starry open roof. Exact 16:9 camera perspective. Keep the same centred thin brass astronomical ring and star at x50%,y30% and vanishing point as in the reference. The sides have rich burgundy heavy opera curtains and gold tassels framing distant baroque gold royal balconies, glittering golden crystal chandeliers, a few rose petals, warm magenta and amber light beams. Spectacular theatrical atmosphere, luminous scarlet and deep vermilion, black cherry, radiant golden rim light. Keep the upper middle negative space like a dark wine-violet star field, and lower 35% empty dark near-black polished stage floor with reflected light only around the edges, as in the reference. NO interface, signs, people, characters or lettering.
```

## jade.webp

```text
Reimagine this original premium orchestral rhythm game background in a beautiful classical Southern Chinese garden on a misty starry night. Preserve exact 16:9 camera perspective and layout. Keep the same thin delicate bronze celestial ring and star centered at x50% y30%, vanishing point and empty glossy floor. Change both flanking balconies to ornate Jiangnan Chinese garden pavilions in cool jade green and teal with glowing warm golden hanging lanterns, arch footbridges over water, distant layered ink mountains. A few large white jasmine blossoms and leaves on branches frame upper left and right corners. A subtle milky way and golden fireflies over luminous turquoise aurora sky. Magical tranquil and refined. Deep midnight green, celadon, cyan, warm gold. Lower third is an empty dark near black glassy jade lake stage. Center calm and deep dark teal. NO people, characters, text, UI, roads or railings in the center.
```

## medal.webp

```text
One high-end orchestral rhythm game results rank medal FRAME, polished deluxe CGI fantasy game icon. Wide landscape aspect 3:2. Symmetric front view. Round midnight blue glossy enamel medallion with a very large blank dark navy center, ringed by narrow beveled polished gold clockwork rings and one brilliant tiny star on the top. Sculpted gold laurel branches and stylized elegant swept golden wings flare wide horizontally from left and right edges. Short crimson red silk ribbon tails fold behind both wings. A small sapphire gem in a gold ornament at bottom. The entire center circle inside the gold ring is EMPTY dark indigo, smooth, for trifold rank letters to be overlaid later. Absolutely no letters, words, numbers, center symbols or engraving in middle. Clean silhouette, no sparkly particles. Bright warm golden rim, crisp readable premium music game asset. Alpha cutout FULLY TRANSPARENT background, no floor, no external glow, no cropping.
```

## podium.webp

```text
Single very low, wide round orchestral soloist podium, elevated circular disk platform, seen almost straight on from slightly above, top appears like a very wide shallow ellipse. Aspect ratio 4:1, isolated on completely transparent background. Premium 3D stylized fantasy rhythm game prop. Empty deep sapphire-blue velvet platform top, thin inlaid gold concentric lines and subtle star chart engraving pattern on top. Wide lustrous polished metallic gold rim, dark navy enamel sides with an Art Deco motif of fine gold vertical accents like piano keys, center small gold four-pointed star gem at front, tiny warm amber highlights. Rich blue side light and gold from above. Simple confident silhouette. This is the base alone for a collectible figure to stand on, NO object or character on it. Keep it thin, width at least 4x height. Absolutely no text, no number, no backing, no border, no environment, no external shadow, no spill, no floor. Entire podium visible, horizontal and level, occupies full image width.
```

## tour.webp / studio.webp

内置 imagegen 生成透明双图标，左右拆分为 256 × 256 的巡演与琴房图标，网页与 Godot 共用。

```text
One game sprite sheet, 2:1 landscape, exactly TWO separate equal-size isolated 3D game menu objects on true transparent alpha. Two equal invisible square cells, icon centers at 25% and 75%, both occupy 85% of own square cell, leave perimeter transparent. LEFT icon: miniature opera stage, ruby red velvet parted theater curtains, golden swag and trim, rich purple inner backdrop and a single oversized gold five point star in middle, short rounded gold stage. RIGHT icon: polished black sapphire grand piano with raised triangular lid and big visible white and black keys facing viewer, golden rim and gold legs. Charming premium mobile orchestral game item icons for use at 68px, very strong distinct chunky silhouettes, saturated, warm glossy gold highlights from upper left, cool rim light, slight top-down front three quarter view. No glow outside objects, no ground plane, no text or shadows on background. No icon frames or tiles, no extra objects, no letters, no grid.
```
