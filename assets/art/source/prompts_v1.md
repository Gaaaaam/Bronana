# Bronana 首版图像生成记录

生成方式：内置 ImageGen，透明背景资产使用 RGBA 输出。

## bronana_bunch_v1.png

A single playable bunch of ten bright yellow cartoon bananas attached around a central green stem, slightly top-down three-quarter view, thick dark warm-brown outline, clean flat colors with subtle soft shading, compact readable silhouette, transparent background, no face, no limbs, no weapons, no text.

## monkey_chaser_v1.png

A small mischievous brown monkey enemy, slightly top-down three-quarter view, crouched forward as if chasing a banana bunch, curled tail, oversized ears, thick dark outline, warm chestnut fur and cream face, transparent background, playful not frightening.

## gorilla_elite_v1.png

A broad-shouldered charcoal-gray gorilla enemy, slightly top-down three-quarter view, heavy arms and low stance, slow dangerous elite silhouette, thick dark outline, cream face and coral wrist wrap, transparent background, playful not horror.

## banana_peel_trap_v1.png

A single open banana peel lying flat in a clear three-lobed star-like shape, slightly top-down view, unmistakable slippery trap, vivid lemon yellow, warm golden shading, thick dark outline, transparent background.

## banana_poison_bait_v1.png

A single detached yellow banana with green stem and a restrained turquoise poison aura, no face or limbs, compact readable silhouette, thick dark outline, transparent background.

## orchard_arena_concept_v1.png

A wide top-down tropical banana orchard arena, warm sandy soil, open playable center, banana plants and simple stones and wooden barriers around the edge, bright hand-painted cartoon style, no characters, no UI, no text.

## monkey_chaser_views_v2.png

由内置 ImageGen 根据项目原画 `assets/art/enemies/monkey_chaser_v1.png` 生成。三向原画保存在同目录，正面、侧面和背面已分别切成等大透明 PNG，存入 `assets/art/enemies/`。生成提示词如下。

Create a beautiful production-ready three-view character texture sheet for the original Bronana jungle game, using the supplied monkey as the identity reference. Wide landscape sheet with EXACTLY THREE separated full-body cutout illustrations of THE SAME charming nimble young capuchin, all equally sized, all four limbs anatomically articulated in a grounded quadrupedal stalking stride, identical 3/4 overhead camera elevation and scale. Left cell: front facing down toward the viewer, one forepaw planted ahead. Center cell: full right-facing side profile, leading hand forward, springy haunches and beautiful curled tail. Right cell: back facing away upscreen, face completely hidden, both ears visible, hind feet planted. Evenly spaced three equal columns with generous transparent gutters and margins, no overlap or cropping. Art direction: hand-inked premium 2D adventure game character, subtly varied rich espresso contour, broad gorgeous designed shapes of chestnut and cinnamon fur, warm honey reflected light, cream muzzle, coral ear interiors, expressive charcoal brows, clever amber eyes, winsome asymmetric grin, swept forelock, oversized rounded ears, one simple golden wrist cuff. Give this little banana thief personality, agile animal anatomy and appealing weight through the planted hands. Artisanal animation key art, clean sculptural cel shading in 3 values, clear focal face and energetic asymmetrical silhouettes legible at 64px. Crisp confident contours throughout all three equally polished views. No lettering, labels, frames, environment, shadows on ground, glows, clothes, props or banana. True transparent background.

## 普通追逐猴 v2 动作图集

内置 ImageGen 分别以已采纳的正面、右侧面和背面贴图为参考。三组提示均要求保持 v2 的栗棕毛色、卷尾、大耳和单侧金腕环，每个方向绘制透明九宫格。第一排依次为交替前掌的三个步态，第二排为撑掌转身、收臂蓄势、伸手抓取，第三排为坐下吃香蕉、前掌打滑、腹部着地。运行时图集统一每帧 256 × 256 像素，左侧通过右侧镜像播放。
