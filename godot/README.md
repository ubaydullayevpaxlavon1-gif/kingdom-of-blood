# Kingdom of Blood — Godot 4.7 (Souls edition)

Open this folder in Godot 4.7 (Import → select `project.godot`), wait for the asset import to finish, then press **F5**.

## Boshqaruv / Controls

| Tugma | Harakat |
|---|---|
| WASD | Yurish / move |
| LMB yoki J | Hujum (3 zarbali kombo) / attack combo |
| Shift + LMB yoki L | Og‘ir zarba (ko‘proq zarar, stamina ko‘p ketadi) / heavy attack |
| RMB yoki K (bosib turish) | Qalqon bilan himoya / block |
| RMB (o‘z vaqtida bir marta bosish) | **Parry** — dushman gandiraklaydi, keyin LMB = **Riposte** |
| Space | Yumalab qochish (zarba o‘tmaydi) / dodge roll |
| Space → LMB | Yumalashdan keyin darhol hujum: **sakrab sanchish** / dodge attack |
| C yoki U | **Qurol san'ati** (Fury 50%) / weapon art |
| F yoki g‘ildirakcha (MMB) | Nishonga qulflanish / lock-on |
| Q | Estus kolbasi (davolanish) / estus flask |
| Sichqoncha / mouse | Qurol kursor tomonga qaraydi / aim with the mouse |
| I | Inventar / inventory |
| M | Katta xarita, metkalar / world map, markers |
| N, +, - | Minimap zoom |
| 1–6 | Qurolni tez almashtirish / quick weapon swap |
| E | Gaplashish, eshik, **gulxan yoqish / dam olish** / interact, kindle, rest |
| Tab / M | Dunyo xaritasi / world map |
| Esc | Pauza / pause |

## Jang tizimi / Combat

- **Fury (to‘q sariq chiziq):** urganda, parry va mukammal qochishda to‘ladi. Yarmi to‘lsa **C** bilan qurol san'ati:
  qilich — *Whirlwind* (aylanma zarba), katta qilich — *Earthsplitter* (sakrab yerga urish, to‘lqin), bolta — *Rending Fury* (3 zarba + qon ketish),
  nayza — *Piercing Lunge* (oldinga otilib teshib o‘tish), xanjar — *Shadowstep* (dushman orqasiga o‘tib halokatli zarba), kamon — *Arrow Storm* (7 o‘q).
- **Mukammal qochish:** zarba tegishidan sal oldin yumalasangiz vaqt sekinlashadi, stamina qaytadi va dushman ochilib qoladi (riposte).
- **Orqadan zarba:** sizni sezmagan dushmanga orqadan — *Sneak Attack* (x3), jangdagi dushmanga orqadan — *Backstab*.
- **Zarbalar zanjiri:** ketma-ket urishlar soni ko‘rsatiladi, har biri zararni +2% oshiradi (maks +30%); zarba yesangiz zanjir uziladi.
- **Dushmanlar aqlliroq:** bir vaqtda ko‘pi bilan ikkitasi hujum qiladi, qolganlari aylanib kutadi; bo‘rilar va tez dushmanlar sakrab hujum qilib orqaga qochadi;
  sehrgarlar masofa saqlab sehrli o‘q otadi; ritsarlar qalqon bilan oldindan kelgan yengil zarbalarni to‘sadi; kuchli dushmanlar ikki zarbali kombo qiladi.
  Har bir hujumdan oldin yerda **qizil belgi** qayerga tushishini ko‘rsatadi.
- **Bosslar:** uzoqdan yugurib hujum qiladi, ba'zilari sehrli o‘qlar yelpig‘ichini otadi, g‘azablanganda yordamchi o‘liklarni chaqiradi.

## Dark Souls tizimlari / Souls systems (new)

- **Gulxanlar (Bonfires):** har bir qishloq maydonida va har bir boss uyasi oldida. E bilan yoqing. Dam olganda jon va Estus to‘ladi, o‘yin saqlanadi, lekin **barcha o‘ldirilgan dushmanlar qayta tiriladi**. Gulxan menyusida: **Level Up** (Vigor / Endurance / Strength) va **Travel** (yoqilgan gulxanlar orasida sayohat).
- **Souls (jonlar):** dushmanlar va tangalar soul beradi. Daraja faqat gulxanda soul evaziga sotib olinadi.
- **YOU DIED:** o‘lganda barcha soullar o‘lgan joyda **qon dog‘i** bo‘lib qoladi. Unga yetib borsangiz qaytarib olasiz. Yana o‘lsangiz, eski dog‘ butunlay yo‘qoladi.
- **Estus kolbasi:** 3 ta kolba bilan boshlaysiz. Gulxanda to‘ladi. Har bir boss va uylardagi *Estus Shard*lar kolbalar sonini oshiradi.
- **Parry va Riposte:** dushman urayotgan paytda RMBni bir marta bosing. Dushman tilla halqa ichida gandiraklaydi, shunda LMB bilan halokatli zarba bering.
- **Bosslar:** jangga kirganingizda arena **tuman devori** bilan yopiladi. Bosslarning muvozanati (poise) bor: ketma-ket og‘ir zarbalar uni **STAGGERED** holatiga tushiradi, bu riposte uchun imkoniyat.
- **Qurollar:** Longsword, Greatsword (sekin, kuchli), Bearded Axe, Pike (uzun), Rondel Dagger (tez, riposte x1.5), Hunting Bow (o‘q otadi, kuchli zarba – teshib o‘tadi). Sandiqlardan topiladi yoki savdogardan soul evaziga olinadi.
- **Savdogar:** qishloqlarda chodirli rasta. Faqat kunduzi ishlaydi, kechasi yopiq.
- **Xazina sandiqlari:** har mintaqada 3 tadan, birinchisi tepalik ustida yashiringan.
- **Tun:** qorong‘ida yovvoyi joylarda arvohlar va ghoul'lar ov qiladi, tong otganda yo‘qoladi.
- **Lock-on:** F tugmasi bilan dushmanga qulflanasiz, Kael doim unga qarab turadi va kamera ikkalangizni ko‘rsatadi.
- **Yangi ovozlar:** po‘lat jarangi, parry, riposte, gulxan, soul, YOU DIED, boss musiqasi (`assets/audio/sfx`, `assets/audio/music/boss.ogg`). Tovushlarni qayta yaratish: `python3 tools/sfx_gen.py godot/assets/audio`.

## Content

All twelve biomes of Valdoria on a 320×180 tile world, a village and bonfire in each biome, five boss lairs (Butcher, Mire Witch, Hollow King, Ashen King, Regent Aldric) each with a bonfire on the approach, quest chain, day/night, per-biome weather and fog, world map, save/load, voiced barks and narration.

## Tests

`godot --path . res://main.tscn -- --test=souls` runs an automated check of every Souls system (bonfire, level up, travel, lock-on, parry/riposte, boss fog, death and bloodstain) and prints PASS/FAIL.
