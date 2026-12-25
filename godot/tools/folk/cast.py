"""THE CAST. Every people has its own cut of clothes; the colours are lists, one of each is drawn for every person."""
from rig import *
SK_F=['e0b090','d6a27c','c8926c']; SK_M=['d6a27c','c48e66','b07a52']; SK_D=['a87048','8a5636','74462c']; SK_K=['8a5636','6a4028','54321f']; SK_J=['e0b888','d4a874','c49a68']; SK_P=['c8b8ae','b8a8a0','a89a96']
H_N=['4a3222','2c1e18','7a4e2a','9a6a34','6a2e1a']; H_B=['1c1618','2a201c','14121a']; H_L=['c8a45a','a87a3a','8a4a22','6a4a2a','d8c08a']; H_O=['c8c8c0','a8a8a0','e0e0d8']; H_W=['d8d8d8','b8c0c8','8a8a92']
def P(**k): return {globals()[a] if a in globals() else a:c for a,c in k.items()}
def mk(base,**k):
    d=dict(base); p=dict(base.get('pal',{})); p.update(k.pop('pal',{})); d.update(k); d['pal']=p; return d
F={}
def people(z,pal,hair,**fig):
    for k,d in fig.items():
        q=mk({"pal":{**pal,HAIR:H_O if d.get("old") else hair}},**d); F[f'{z}_{k}']=q
M_=dict; W_=lambda **k:dict(fem=1,**k); OM=lambda **k:dict(old=1,**k); OW=lambda **k:dict(old=1,fem=1,**k); K_=lambda **k:dict(kid=1,**k); KG=lambda **k:dict(kid=1,fem=1,**k)
# ---- the Great Kingdom of Men: plain honest wool, straw and linen
people('town',{SKIN:SK_F+SK_M[:1],A:['7a5a3c','5e6a3c','7c3a2c','4c5e74','8c7a58'],B:['4a4048','4c3e30','3c4450'],C:['8c3a2c','35506c','6a7038','9a7434'],LIN:['cfc4a8'],BOOT:['3a2a1e']},H_N,
 m1=M_(skirt=.40,belt=LEA,hat='straw',tool='pitchfork',beard='stub',cuff=LIN,vest=C,hatb=C),
 m2=M_(skirt=.38,sleeve='roll',bodice=LEA,belt=LEA,buckle=GOLD,beard='full',tool='hammer',bulk=1.22,apron=1,apm=LEA),
 m3=M_(skirt=.62,belt=LEA,strap=LEA,hat='cap',tool='book',slm=B,hem=C,pal={A:['4c5e74','6a4660','3f5a4c']}),
 w1=W_(skirt=.98,hair='braids',apron=1,bodice=C,hat='kerchief',sleeve='roll',off='basket',hem=LIN),
 w2=W_(skirt=1.,hair='bun',bodice=A,lace=1,topm=LIN,sleeve='long',cuff=LIN,shawl=C,shl=3.6,tool='broom',hem=B),
 om=OM(skirt=.96,hair='ring',beard='long',tool='cane',belt=LEA,shawl=C,hem=C), ow=OW(skirt=1.,hat='wimple',hatm=C,shawl=B,tool='cane',apron=1),
 b=K_(skirt=.38,belt=LEA,hat='cap',legs='shin',vest=C), g=KG(skirt=.86,hair='braids',apron=1,sleeve='roll',hem=LIN,pal={A:['8c3a4a','4c5e74','6a7038']}))
# ---- Blackwood: hoods, hide and leaf
people('forest',{SKIN:SK_F,A:['4a5c30','5a5a34','3c5240','6a5230'],B:['4a3a28','3c3a2a'],C:['2f4a2c','3a4a24','25423a'],LEA:['6a4628'],LIN:['b8b08c'],ACC:['c07a2a','a8442a','d0b040'],WOOD:['7a5a38']},['6a3a1e','4a2e1c','8a5a2a','2c2018'],
 m1=M_(skirt=.42,cape=C,capel=15,hat='hood',legs='wrap',belt=LEA,back='quiver',beard='full',hoodhem=LEA,tool='sickle'),
 m2=M_(skirt=.36,sleeve='none',band=LEA,vest=LEA,legs='trousers',boots='tall',belt=LEA,hat='antler',hair='long',beard='fork',tool='axe',bulk=1.15),
 m3=M_(skirt=.55,hem=C,belt=LEA,hat='feather1',hatm=LEA,shawl=C,shl=5,shhem=ACC,back='wood',hair='pony',legs='wrap'),
 w1=W_(skirt=.90,hair='long',hat='leaf',bodice=LEA,lace=1,sleeve='wide',cuff=ACC,off='basket',hem=C,over=(.62,C,ACC)),
 w2=W_(skirt=.72,hair='braid',hat='hood',cape=C,capel=16,legs='wrap',belt=LEA,strap=LEA,sleeve='long',cuff=LEA,hem=ACC),
 om=OM(skirt=1.,hair='long',beard='long',tool='staff',stafft='crook',hat='leaf',cape=C,belt=LEA,sleeve='wide',hem=ACC), ow=OW(skirt=1.,hair='braids',shawl=FUR,tool='cane',beads=ACC,hem=C),
 b=K_(skirt=.4,hat='hood',belt=LEA,legs='wrap'), g=KG(skirt=.8,hair='braids',hat='flowers',belt=LEA,hem=ACC))
# ---- Sunscar: white cotton, turbans, coloured sashes
people('desert',{SKIN:SK_D+SK_M[-1:],A:['d8c8a4','c8ac7c','b4684a','4a7280','e0d8c0'],B:['e0d4b4','b89a68','8a5a40'],C:['a8402c','2c6a78','c8862a','6a3a5e'],LIN:['e6dcc2'],BOOT:['6a4428'],LEA:['7a4e2c'],ACC:['c84a2a','2a8a8a','d8a030'],GOLD:['d0a040']},H_B,
 m1=M_(skirt=.96,hat='turban',tail=1,sash=C,belt=C,beltw=1.6,beard='full',boots='sandal',hatb=C,sleeve='wide',hem=C),
 m2=M_(skirt=.0,legs='baggy',sleeve='none',vest=C,topm=SKIN,belt=ACC,beltw=1.7,sash=ACC,hat='turban',beard='mous',tool='hammer',boots='sandal',bulk=1.12,band=GOLD),
 m3=M_(skirt=1.,hat='turban',plume=1,over=(.72,C,GOLD),belt=GOLD,sleeve='wide',cuff=GOLD,beard='fork',tool='book',hem=GOLD,collar=GOLD,topm=C,slm=C,bulk=1.2,hatm=LIN),
 w1=W_(skirt=1.,hat='veil',hatm=C,facev=C,circ=GOLD,sleeve='wide',cuff=GOLD,belt=GOLD,off='jug',hem=GOLD),
 w2=W_(skirt=1.,hair='long',hat='veil',hatm=A,beads=GOLD,beads2=ACC,bodice=C,sash=ACC,sleeve='short',band=GOLD,hem=C,skpat=(1,C,3.2,0)),
 om=OM(skirt=1.,hat='turban',beard='long',tool='staff',cape=C,capel=16,hem=C), ow=OW(skirt=1.,hat='veil',hatm=B,shawl=C,tool='cane',hem=ACC),
 b=K_(skirt=.6,hat='turban',boots='bare',legs='bare',sash=C), g=KG(skirt=.9,hair='pony',hat='circlet',sash=C,hem=GOLD,sleeve='short',boots='sandal'))
# ---- Frostmourne: fur upon fur
people('snow',{SKIN:SK_F[:2]+['e8c0a4'],A:['5c6a80','7a5a48','6a4a52','4a5a5e','8a3c34'],B:['4c4238','3c3e48'],C:['7a2e2c','2e5272','a87a34'],FUR:['b8a890','8a7258','d8d0c0','6a5442'],BOOT:['4a3626'],LEA:['5e4028'],LIN:['d8d4c4'],ACC:['a83a34','3a6a94','d0a444']},H_L,
 m1=M_(skirt=.56,hem=FUR,hat='fur',hatm=C,beard='full',belt=LEA,buckle=GOLD,boots='fur',collar=FUR,glove=LEA,tool='axe',bulk=1.2),
 m2=M_(skirt=.5,cape=FUR,capec=FUR,capel=14,capepat=(8,0,0,0),hair='long',beard='fork',belt=LEA,boots='fur',legs='wrap',glove=LEA,tool='hammer',bulk=1.25,band=GOLD,sleeve='short'),
 m3=M_(skirt=.8,hem=FUR,hem2=ACC,hat='fur',hatm=C,scarf=C,back='sack',boots='fur',glove=LEA,beard='mous',cuff=FUR),
 w1=W_(skirt=1.,hem=FUR,hem2=ACC,hair='braids',hat='fur',hatm=C,shawl=C,shhem=FUR,cuff=FUR,off='basket',boots='fur'),
 w2=W_(skirt=1.,hem=ACC,hat='kerchief',hair='braid',collar=FUR,cuff=FUR,apron=1,belt=LEA,off='bucket',beads=ACC,boots='fur'),
 om=OM(skirt=1.,hem=FUR,hat='fur',beard='long',cape=C,capec=FUR,tool='staff',cuff=FUR,boots='fur'), ow=OW(skirt=1.,hem=FUR,hat='wimple',hatm=C,shawl=FUR,shpat=(8,0,0,0),tool='cane',boots='fur'),
 b=K_(skirt=.55,hem=FUR,hat='fur',hatm=C,scarf=C,scarfshort=1,boots='fur',glove=LEA), g=KG(skirt=.85,hem=FUR,hair='braids',hat='fur',hatm=C,scarf=ACC,boots='fur',glove=LEA))
# ---- Ironfang Highlands: kilt, plaid and tam
tar=(2,C,2.2,2.2)
people('high',{SKIN:SK_F,A:['7a3230','35543c','35486c','6a5a2c'],B:['4a4640','5a4a3a'],C:['263a2c','2a2436','8a7a3a','1e2c40'],LIN:['cdc6ae'],FUR:['7a5e44'],BOOT:['3a2a1e'],ACC:['c03a30','d8b850'],LEA:['5e4028']},['a84e22','7a3a1c','c07a34','4a3020'],
 m1=M_(legs='kilt',skirt=.60,skpat=tar,topm=LIN,plaid=A,belt=LEA,buckle=GOLD,hat='tam',hatm=C,beard='full',tool='staff',stafft='crook',flare=1.05),
 m2=M_(legs='kilt',skirt=.56,skpat=tar,topm=SKIN,sleeve='none',plaid=A,belt=LEA,beltw=1.4,buckle=GOLD,hair='wild',beard='long',tool='pick',bulk=1.28,band=GOLD),
 m3=M_(legs='kilt',skirt=.58,skpat=tar,topm=B,vest=LEA,belt=LEA,hat='tam',hatm=A,back='wood',beard='mous',cuff=LIN),
 w1=W_(skirt=.98,skpat=tar,topm=LIN,bodice=B,lace=1,plaid=A,hair='long',belt=LEA,off='basket'),
 w2=W_(skirt=1.,shawl=A,shpat=tar,topm=LIN,hat='kerchief',hatm=LIN,hair='bun',apron=1,tool='broom',shl=6),
 om=OM(legs='kilt',skirt=.62,skpat=tar,topm=LIN,plaid=A,hat='tam',hatm=C,beard='long',tool='staff',stafft='crook',belt=LEA), ow=OW(skirt=1.,skpat=tar,shawl=A,shpat=tar,hair='bun',tool='cane',topm=LIN),
 b=K_(legs='kilt',skirt=.6,skpat=tar,topm=LIN,hat='tam',hatm=C,hair='wild'), g=KG(skirt=.85,skpat=tar,topm=LIN,hair='braids',shawl=A,shpat=tar,shl=3.6))
# ---- the Mire: reed hats, wrappings, things on strings
people('swamp',{SKIN:['b89a78','a88a68','c0a688'],A:['4c5a3c','5a5236','3e4c40','6a5c44'],B:['3c3a2c','33392e'],C:['3a4a34','5a4a2c','2e443e'],WOOD:['9a8a56','7a7048'],LIN:['a8a284'],ACC:['7a8a3a','a86a3a','8a3a3a'],GLOW:['a8e070'],LEA:['4a3a24'],BOOT:['2e261c']},['3a3224','2a261e','5a4a30'],
 m1=M_(skirt=.62,hat='reed',shawl=C,shl=6.5,shhem=ACC,legs='wrap',boots='bare',tool='rod',back='basket',mask=0),
 m2=M_(skirt=.45,hat='hood',cape=C,capel=14,legs='wrap',belt=LEA,tool='trident',beads=LIN,sleeve='roll'),
 m3=M_(skirt=.9,hat='reed',sleeve='wide',belt=LEA,sash=ACC,back='net',boots='bare',beard='stub',off='bucket'),
 w1=W_(skirt=.9,hat='reed',hair='long',shawl=C,shl=5,shhem=ACC,apron=1,off='basket',boots='bare'),
 w2=W_(skirt=1.,hair='locks',hat='band',hatm=ACC,beads=LIN,beads2=ACC,sleeve='wide',belt=LEA,over=(.6,C,ACC),tool='lantern',boots='bare'),
 om=OM(skirt=1.,hat='reed',beard='long',tool='staff',stafft='skull',beads=LIN,shawl=C), ow=OW(skirt=1.,hair='wild',beads=LIN,beads2=ACC,tool='staff',stafft='orb',shawl=FUR,shpat=(8,0,0,0)),
 b=K_(skirt=.5,hat='reed',boots='bare',legs='bare',belt=LEA), g=KG(skirt=.8,hair='locks',beads=LIN,boots='bare',hem=ACC))
# ---- Hollowveil: a people in mourning
people('hollow',{SKIN:SK_P,A:['3e364c','33303e','4a3a48','2c3442'],B:['26222c','2a2a34'],C:['221e2a','4a2a3c','2a2440'],LIN:['9a94a0'],GOLD:['8a8a98'],ACC:['6a3a7a','8a2a3a','7a7ab0'],LEA:['2e2628'],GLOW:['b08aff'],BOOT:['1c181e'],WOOD:['5a4e50']},['1c1820','4a4652','8a8690'],
 m1=M_(skirt=1.,hat='plague',cape=C,sleeve='wide',belt=LEA,tool='lantern',strap=LEA),
 m2=M_(skirt=.9,hat='tall',shawl=C,shl=5.5,belt=GOLD,tool='book',beard='mous',hair='long',cuff=LIN),
 m3=M_(skirt=.7,hat='hood',cape=C,belt=LEA,tool='hoe',hem=C,legs='wrap'),
 w1=W_(skirt=1.,hat='veil',hatm=C,facev=C,circ=GOLD,sleeve='wide',cuff=ACC,belt=GOLD,tool='flowers',hem=C),
 w2=W_(skirt=1.,hair='veryl',hat='circlet',bodice=C,lace=1,collar=LIN,cuff=LIN,tool='lantern',hem=ACC),
 om=OM(skirt=1.,hat='hood',beard='long',tool='staff',stafft='skull',cape=C,sleeve='wide'), ow=OW(skirt=1.,hat='wimple',hatm=C,shawl=C,tool='cane'),
 b=K_(skirt=.7,hat='hood',belt=LEA), g=KG(skirt=.95,hair='long',hat='band',hatm=ACC,collar=LIN,hem=C))
# ---- Sakuragawa: kimono, obi, kasa
people('japan',{SKIN:SK_J,A:['3e5074','7a3444','4c6244','664064','3a3a4c','94704c'],B:['3c3c4a','4a3c34','2c3440'],C:['c0a058','8a2c34','d0c4a4','2c4060'],LIN:['e0d8c4'],WOOD:['b0945a'],ACC:['d86a84','c83a34','e0b050'],BOOT:['8a6a44'],LEA:['6a4a30']},H_B,
 m1=M_(skirt=.40,hat='kasa',legs='wrap',belt=C,boots='sandal',tool='hoe',pat=(5,LIN,.55,0),slm=A,beltw=1.2),
 m2=M_(skirt=1.,skm=B,hair='topknot',belt=C,beltw=1.5,sleeve='wide',pat=(5,LIN,.6,0),beard='stub',boots='sandal',over=(.30,A)),
 m3=M_(skirt=.96,hat='kasa',sleeve='wide',belt=C,beltw=1.4,cuff=C,tool='rod',back='basket',boots='sandal',pat=(5,LIN,.55,0)),
 w1=W_(skirt=1.,hair='bun',hat='pins',sleeve='wide',belt=C,beltw=2.6,cuff=ACC,hem=ACC,skpat=(7,ACC,3.2,1.6),pat=(5,LIN,.55,0),boots='sandal',flare=.84,flat=1),
 w2=W_(skirt=1.,hair='veryl',hat='flower',sleeve='wide',belt=C,beltw=2.6,hem=C,tool='flowers',pat=(5,LIN,.55,0),boots='sandal',flare=.84,flat=1),
 om=OM(skirt=1.,hair='bun',beard='long',tool='staff',sleeve='wide',belt=C,pat=(5,LIN,.6,0),boots='sandal',over=(.7,B)), ow=OW(skirt=1.,hair='bun',tool='cane',sleeve='wide',belt=C,beltw=2,shawl=B,flare=.86,flat=1),
 b=K_(skirt=.5,hair='topknot',belt=C,legs='bare',boots='sandal',pat=(5,LIN,.45,0)), g=KG(skirt=.95,hair='puffs',belt=C,beltw=1.8,sleeve='wide',hem=ACC,flare=.86,pat=(5,LIN,.45,0)))
# ---- the Ashen Reach: smiths of the burning land
people('lava',{SKIN:SK_M[1:]+SK_D[:1],A:['4e342a','3c2e2a','5e3a28'],B:['2e2622','38302c'],C:['b04a20','8a2c1c','c8781e'],LEA:['5a3420','44281c'],BOOT:['221a18'],LIN:['8a7a6a'],ACC:['e07020','d04018'],GLOW:['ffb040'],MET:['6a6468'],GOLD:['b06a30']},['1c1614','3a2018','5a2a18'],
 m1=M_(skirt=.62,topm=SKIN,sleeve='none',bodice=LEA,skm=LEA,belt=B,buckle=GOLD,hair='mohawk',beard='full',tool='hammer',glove=LEA,bulk=1.3,band=MET),
 m2=M_(skirt=.45,hat='bandana',hatm=C,vest=LEA,belt=LEA,tool='pick',boots='tall',glove=LEA,back='basket',beard='stub',load=GLOW),
 m3=M_(skirt=.9,hat='hood',hatm=B,hoodhem=C,belt=C,cape=B,capehem=C,tool='staff',stafft='orb',hem=C,mask=1),
 w1=W_(skirt=.92,hat='bandana',hatm=C,hair='long',bodice=LEA,lace=1,sleeve='roll',glove=LEA,hem=C,belt=LEA,off='bucket'),
 w2=W_(skirt=.8,hair='pony',topm=B,shawl=C,shl=3.6,belt=LEA,over=(.6,LEA,C),boots='tall',glove=LEA,tool='hammer'),
 om=OM(skirt=1.,hair='ring',beard='fork',tool='staff',stafft='orb',cape=C,belt=LEA,hem=C), ow=OW(skirt=1.,hat='kerchief',hatm=C,shawl=B,tool='cane',shhem=C),
 b=K_(skirt=.4,vest=LEA,topm=SKIN,sleeve='none',belt=C,hair='wild'), g=KG(skirt=.75,hair='puffs',belt=C,hem=C,bodice=LEA))
# ---- the Sunken Kingdom & the drowned shores: shell, net and teal
people('sunken',{SKIN:['b8a890','a89a88','c0a48a','8aa098'],A:['2f6068','3a5a5c','4a7078','2c4a5c'],B:['2c4448','36403e'],C:['c8785a','6aa8a0','c0a868'],LIN:['d8cdb8'],ACC:['d8705a','60c0b0','e0c0a0'],WOOD:['7a7058'],GOLD:['b0a070'],LEA:['4a4a3c'],BOOT:['2a3434'],GLOW:['80f0e0']},['2a4a44','1c2c30','5a6a5a','8a4a34'],
 m1=M_(skirt=.45,sleeve='roll',legs='wrap',belt=LEA,hat='bandana',hatm=C,back='net',tool='trident',boots='bare',beard='full'),
 m2=M_(skirt=.55,topm=SKIN,sleeve='none',collar=LIN,colpat=(4,0,1.2,2),beads=ACC,skm=A,hem=C,belt=GOLD,hair='locks',beard='fork',tool='rod',boots='bare',bulk=1.15),
 m3=M_(skirt=.95,hat='hood',cape=A,capehem=C,capepat=(4,0,1.8,1.8),belt=C,off='bucket',boots='bare',beard='stub'),
 w1=W_(skirt=1.,hair='veryl',hat='shell',hatm=C,skpat=(4,0,1.6,2.2),bodice=C,sleeve='none',beads=LIN,beads2=ACC,hem=ACC,off='basket',boots='bare'),
 w2=W_(skirt=.95,hair='braid',hat='kerchief',hatm=C,shawl=B,shhem=C,sleeve='wide',belt=GOLD,off='bucket',boots='bare'),
 om=OM(skirt=1.,hair='long',beard='long',tool='staff',stafft='orb',beads=ACC,shawl=C,boots='bare'), ow=OW(skirt=1.,hair='veryl',hat='shell',shawl=B,tool='cane'),
 b=K_(skirt=.42,topm=SKIN,sleeve='none',belt=C,boots='bare',legs='bare',hair='wild',beads=LIN), g=KG(skirt=.8,hair='long',hat='shell',hatm=ACC,boots='bare',hem=C))
# ---- Bloodfall: penitents, rags and iron
people('blood',{SKIN:SK_P+SK_M[:1],A:['5c1c20','44242a','6a2a24'],B:['2c1e20','342a2a'],C:['7c1a1e','2a1a1c','521418'],LIN:['b8a48e','a08c78'],GOLD:['7a6058'],ACC:['b02020'],LEA:['3a2420'],BOOT:['1e1616'],MET:['6a6468'],GLOW:['ff5040']},['1a1214','4a1a18','7a7470'],
 m1=M_(skirt=.9,hat='hood',hatm=C,belt=LIN,sash=LIN,sleeve='wide',cuff=LIN,tool='sickle',boots='bare',legs='wrap'),
 m2=M_(skirt=.6,topm=LIN,skm=A,sleeve='none',band=MET,collar=MET,belt=LEA,hair='bald',beard='stub',legs='wrap',boots='bare',tool='pick',bulk=1.15),
 m3=M_(skirt=1.,hat='hood',cape=B,hem=C,belt=LEA,beads=LIN,tool='lantern',mask=1),
 w1=W_(skirt=1.,hat='veil',hatm=C,circ=MET,sleeve='wide',cuff=LIN,belt=LIN,hem=B,off='basket'),
 w2=W_(skirt=.95,hair='long',topm=LIN,bodice=C,shawl=B,hem=C,apron=1,off='bucket',boots='bare'),
 om=OM(skirt=1.,hat='hood',beard='long',tool='staff',stafft='skull',beads=LIN,belt=LIN), ow=OW(skirt=1.,hat='wimple',hatm=C,shawl=B,tool='cane'),
 b=K_(skirt=.6,hat='hood',topm=LIN,boots='bare'), g=KG(skirt=.9,hat='kerchief',hatm=C,hair='long',boots='bare'))
# ---- Valdoria: silk, velvet, feathers
people('capital',{SKIN:SK_F,A:['6a2c60','2c4274','7c2a30','2a6452','8a7230','3c3c4c'],B:['2c2838','3c2c2c','d0c8b0'],C:['c8a04a','a83448','3a5a94','e0d4b8'],LIN:['ece4d0'],GOLD:['d8b050'],ACC:['e0d8c8','c83a3a','4a8ac0'],BOOT:['2a2020'],LEA:['4a3020'],FUR:['e0dace']},H_N+['c8a45a'],
 m1=M_(skirt=.36,legs='trousers',hat='beret',plume=1,cape=C,capel=13,collar=LIN,belt=GOLD,boots='tall',beard='mous',toptr=(1,0,0),pat=(5,GOLD,.5,0)),
 m2=M_(skirt=.98,collar=FUR,hem=FUR,over=(.55,C,GOLD),belt=GOLD,beads=GOLD,hat='beret',hatm=B,beard='fork',sleeve='wide',cuff=FUR,tool='book',bulk=1.25),
 m3=M_(skirt=.42,pat=(6,C,0,1.6),slm=C,belt=LEA,hat='coif',boots='tall',back='sack',cuff=LIN,collar=LIN),
 w1=W_(skirt=1.,flare=1.18,hat='hennin',bodice=C,lace=1,sleeve='wide',cuff=GOLD,hem=GOLD,collar=LIN,skpat=(5,LIN,1.7,0)),
 w2=W_(skirt=1.,flare=1.2,hair='bun',hat='circlet',bodice=A,beads=GOLD,sleeve='wide',cuff=LIN,hem=GOLD,over=(.45,C,GOLD),tool='flowers'),
 om=OM(skirt=1.,collar=FUR,hem=FUR,hat='beret',beard='long',tool='cane',belt=GOLD,cape=C), ow=OW(skirt=1.,flare=1.1,hat='wimple',shawl=C,shhem=GOLD,tool='cane',hem=GOLD),
 b=K_(skirt=.4,hat='beret',plume=1,collar=LIN,belt=GOLD,boots='tall'), g=KG(skirt=.92,flare=1.15,hair='long',hat='circlet',collar=LIN,hem=GOLD))
# ---- the jungles (Xochitan, Verdance): feathers, jade and jaguar
people('jungle',{SKIN:SK_D,A:['d8ceb0','b84a2c','2c7a68','d09a34'],B:['c03a2a','2a6a8a','e0b040'],C:['1f8a6a','c8402c','e0a030'],LIN:['e8dfc4'],GOLD:['d8a83c'],ACC:['d83a34','28a0a0','f0c040'],LEA:['7a4a28'],BOOT:['7a5030'],FUR:['c89048'],GLOW:['a0ffb0'],WOOD:['8a6238']},H_B,
 m1=M_(skirt=.55,topm=SKIN,sleeve='none',legs='bare',boots='sandal',collar=GOLD,colpat=(6,C,1.2,2.4),band=GOLD,hat='feathers',belt=C,hem=B,tool='sickle',skpat=(10,B,3,0),bulk=1.1),
 m2=M_(skirt=.45,topm=SKIN,sleeve='none',legs='bare',boots='bare',band=C,beads=ACC,beads2=LIN,hat='band',hatm=C,hair='long',belt=LEA,tool='spear',back='basket'),
 m3=M_(skirt=.9,cape=C,capepat=(10,B,3.4,0),capehem=GOLD,hat='feather1',belt=GOLD,hem=B,boots='sandal',tool='book',beads=GOLD,sleeve='short'),
 w1=W_(skirt=.96,hair='braids',sleeve='short',shawl=LIN,shhem=C,shl=4.6,hem=B,hem2=C,belt=C,beads=ACC,hat='flower',off='basket',boots='sandal'),
 w2=W_(skirt=.9,hair='veryl',hat='feathers',nf=5,fl=3.6,topm=C,sleeve='none',band=GOLD,collar=GOLD,colpat=(6,ACC,1.2,2.4),hem=GOLD,skpat=(10,B,3.4,0),boots='sandal',off='jug'),
 om=OM(skirt=1.,hat='feathers',nf=7,fl=4.4,cape=FUR,capepat=(7,BOOT,2.6,1.6),tool='staff',stafft='skull',beads=GOLD), ow=OW(skirt=1.,hair='braids',shawl=C,shhem=ACC,tool='cane',beads=ACC,hem=B),
 b=K_(skirt=.5,topm=SKIN,sleeve='none',legs='bare',boots='bare',hat='feather1',beads=ACC), g=KG(skirt=.8,hair='braids',hat='flower',hem=C,sleeve='short',boots='bare'))
# ---- Coral pirates & port folk
people('coral',{SKIN:SK_M+SK_D[:2],A:['e0d8c4','35506c','8a2e2c','c8a45a'],B:['3a3844','5a4030','2c3c4c'],C:['b0302c','28505c','c88a2c'],LIN:['e4dcc8'],GOLD:['d0a040'],ACC:['d84a3a','e0b040'],LEA:['5a3a24'],BOOT:['2e221a']},H_N,
 m1=M_(skirt=.0,pat=(1,C,1.9,0),slm=A,sleeve='roll',hat='bandana',belt=C,sash=C,legs='shin',boots='bare',beard='stub'),
 m2=M_(skirt=.55,topm=LIN,skm=C,vest=C,slm=C,cuff=GOLD,hat='tricorn',belt=LEA,buckle=GOLD,boots='tall',beard='fork',strap=LEA,hem=GOLD,bulk=1.12),
 m3=M_(skirt=.3,vest=B,topm=LIN,sleeve='roll',hat='cap',legs='baggy',belt=LEA,back='net',tool='rod',boots='bare'),
 w1=W_(skirt=.92,topm=LIN,skm=C,bodice=B,lace=1,hat='bandana',hair='long',sleeve='roll',sash=ACC,hem=GOLD,off='basket'),
 w2=W_(skirt=.45,topm=LIN,vest=C,hat='tricorn',hair='pony',boots='tall',belt=LEA,buckle=GOLD,sash=C),
 om=OM(skirt=.6,topm=LIN,vest=B,hat='tricorn',beard='long',tool='cane',boots='tall',belt=LEA), ow=OW(skirt=1.,hat='kerchief',shawl=B,tool='cane',beads=GOLD),
 b=K_(skirt=.0,pat=(1,C,1.7,0),hat='bandana',belt=C,boots='bare'), g=KG(skirt=.8,topm=LIN,skm=C,hair='pony',sash=ACC,boots='bare'))
# ---- Avalorn & the bright lands: white and gold
people('aval',{SKIN:SK_F,A:['ddd4c0','c8d0cc','d8c4a8','b8c4d0'],B:['8a7a5a','a89468'],C:['b89040','5a86a0','8a5a78','6a8a5a'],LIN:['f0ead8'],GOLD:['dcb452'],ACC:['e08a9a','70a0c0','e0c060'],BOOT:['9a7a4a'],LEA:['8a6a40'],GLOW:['fff0b0'],WOOD:['a88a5a']},H_L+['e0d0a0'],
 m1=M_(skirt=1.,sleeve='short',cape=C,onesh=1,capel=17,capehem=GOLD,belt=GOLD,boots='sandal',hat='circlet',hem=GOLD),
 m2=M_(skirt=.6,hem=GOLD,sleeve='none',band=GOLD,belt=LEA,legs='bare',boots='sandal',beard='full',tool='sickle',bulk=1.15,hat='straw',hatm=GOLD),
 m3=M_(skirt=.98,sleeve='wide',cuff=GOLD,belt=GOLD,shawl=C,shhem=GOLD,tool='book',hair='long',boots='sandal'),
 w1=W_(skirt=1.,hair='veryl',hat='flowers',sleeve='none',band=GOLD,belt=GOLD,sash=C,hem=GOLD,off='jug',boots='sandal'),
 w2=W_(skirt=1.,hair='bun',hat='circlet',sleeve='wide',cuff=GOLD,belt=C,cape=C,capel=15,hem=C,tool='flowers',boots='sandal'),
 om=OM(skirt=1.,hair='long',beard='long',hat='circlet',tool='staff',stafft='orb',sleeve='wide',belt=GOLD,hem=GOLD), ow=OW(skirt=1.,hat='veil',hatm=LIN,circ=GOLD,tool='cane',belt=GOLD,shawl=C),
 b=K_(skirt=.6,sleeve='short',belt=GOLD,legs='bare',boots='sandal'), g=KG(skirt=.9,hair='long',hat='flowers',belt=GOLD,boots='sandal',sleeve='none'))
# ---- the savanna, canyon and salt peoples: beads, wraps, bare feet
people('sava',{SKIN:SK_K,A:['b03a24','c86a24','a82c3a','d09a3a'],B:['7a2a20','5a3420'],C:['2c4a7a','e0a030','2a7a5a'],LIN:['ece0c4'],GOLD:['d8a040'],ACC:['e04a2a','f0c040','3a8ac0'],LEA:['7a4a2a'],BOOT:['5a3420'],FUR:['c89850'],WOOD:['7a5434'],SHD:['b03a24']},H_B,
 m1=M_(skirt=.62,skpat=(2,C,2.6,2.),topm=SKIN,sleeve='none',plaid=A,legs='bare',boots='sandal',beads=ACC,beads2=LIN,tool='spear',hair='short',band=GOLD),
 m2=M_(skirt=.55,topm=SKIN,sleeve='none',legs='bare',boots='bare',collar=ACC,colpat=(1,LIN,1.0,0),belt=GOLD,hair='locks',band=ACC,tool='hoe',hem=GOLD,bulk=1.12),
 m3=M_(skirt=.98,sleeve='wide',hem=GOLD,hem2=C,hat='cap',hatm=C,beads=GOLD,boots='sandal',pat=(5,GOLD,.8,0),back='sack'),
 w1=W_(skirt=1.,skpat=(10,C,3.6,0),collar=ACC,colpat=(1,LIN,1.0,0),sleeve='none',band=GOLD,hat='kerchief',hatm=A,off='jug',boots='bare',hem=GOLD),
 w2=W_(skirt=.96,hair='puffs',sleeve='none',shawl=C,shl=4,shhem=GOLD,beads=ACC,beads2=GOLD,hem=ACC,off='basket',boots='bare',belt=GOLD),
 om=OM(skirt=1.,plaid=C,topm=A,tool='staff',beard='full',beads=GOLD,hat='cap',hatm=C,boots='sandal'), ow=OW(skirt=1.,hat='kerchief',hatm=C,shawl=A,beads=ACC,tool='cane',boots='bare',hem=GOLD),
 b=K_(skirt=.5,topm=SKIN,sleeve='none',legs='bare',boots='bare',beads=ACC), g=KG(skirt=.8,hair='puffs',beads=ACC,beads2=GOLD,sleeve='none',boots='bare',hem=GOLD))
# ================================================================= the men-at-arms
N={}
def men(k,pal,**d): N['k_'+k]=mk({'pal':{SKIN:SK_F,HAIR:H_N,**pal},'bulk':1.2},**d)
PL=dict(legs='plate',boots='plate',sleeve='plate',topm=MET,pauld=MET)
men('town',{A:['8a2824'],C:['8a2824'],SHD:['8a2824'],MET:['98a2ae'],B:['3c3438'],ACC:['c03028']},**PL,hat='greathelm',crest='plume',skirt=.55,skm=C,hem=GOLD,belt=LEA,buckle=GOLD,cape=C,capehem=GOLD,tool='sword',off='heater',emb='cross',sht=GOLD,pat=(5,C,2.2,0))
men('town2',{A:['8a2824'],C:['8a2824'],SHD:['98a2ae'],MET:['8a949e'],B:['4a3c34'],ACC:['c03028']},legs='trousers',boots='plate',sleeve='mail',topm=C,pauld=MET,pr=2.2,hat='kettle',beard='full',skirt=.6,skm=C,hem=GOLD,belt=LEA,tool='halberd',pat=(5,GOLD,.6,0),scarf=B,scarfshort=1)
men('forest',{A:['3c5a30'],C:['2c4a28'],SHD:['3a5a34'],MET:['7a8a74'],LEA:['6a4628'],GOLD:['b08a3c'],ACC:['c8a040'],B:['4a3c28']},legs='trousers',boots='tall',sleeve='mail',topm=LEA,pat=(4,0,1.7,2.),pauld=LEA,lam=1,pr=2.5,hat='hood',hatm=C,hoodhem=GOLD,skirt=.55,skm=C,hem=GOLD,over=(.55,LEA),belt=LEA,buckle=GOLD,cape=C,capehem=GOLD,tool='sword',off='kite',emb='tree',shm=SHD,sht=GOLD,back='quiver')
men('forest2',{A:['4a5c34'],C:['2c4a28'],SHD:['5a4a2c'],MET:['7a8a74'],WOOD:['8a6a40'],ACC:['c8a040'],B:['4a3c28']},legs='wrap',boots='tall',sleeve='long',slm=A,topm=LEA,vest=C,pauld=FUR,hat='nasal',crest='leaf',beard='full',skirt=.6,skm=A,hem=LEA,belt=LEA,cape=C,capel=14,tool='spear',off='round',shp=(6,C,0,1.0),pennon=1)
men('desert',{SKIN:SK_D,HAIR:H_B,A:['d8caa8'],C:['a84428'],LIN:['e8dec4'],SHD:['a84428'],MET:['c0a468'],GOLD:['d8a83c'],B:['d0bc90'],ACC:['c83a2a'],LEA:['7a4e2c']},legs='baggy',boots='tall',sleeve='wide',slm=LIN,topm=MET,pat=(4,0,1.4,2.2),pauld=GOLD,pr=2.3,hat='spiked',hatm=LIN,skirt=.7,skm=LIN,hem=C,sash=C,belt=C,beltw=1.7,cape=LIN,capehem=C,tool='scimitar',off='round',sht=GOLD,shp=(6,GOLD,0,1.0))
men('desert2',{SKIN:SK_D,HAIR:H_B,A:['2c5a6a'],C:['2c5a6a'],LIN:['e8dec4'],SHD:['2c5a6a'],MET:['b8a070'],GOLD:['d8a83c'],B:['c8b488'],ACC:['c83a2a'],LEA:['7a4e2c']},legs='baggy',boots='sandal',sleeve='none',topm=LEA,pat=(4,0,1.5,2.),band=GOLD,hat='turban',hatm=C,plume=1,facev=C,beard='full',skirt=.6,skm=C,hem=GOLD,sash=ACC,belt=GOLD,beltw=1.6,tool='glaive',cape=C,capel=13,maskm=C)
men('snow',{A:['3c5878'],C:['2c4866'],SHD:['3c5878'],MET:['a0aebc'],FUR:['c8bca8'],B:['4a4640'],HAIR:['c8a45a','8a5a2a'],GOLD:['a8a090'],ACC:['4a80b0'],LEA:['5e4028']},legs='trousers',boots='fur',sleeve='mail',topm=MET,pat=(4,0,1.4,2.2),pauld=FUR,pr=3.0,hat='horned',beard='long',skirt=.6,skm=A,hem=FUR,belt=LEA,buckle=MET,cape=FUR,capepat=(8,0,0,0),capec=FUR,capel=15,glove=LEA,tool='baxe',off='round',shp=(6,LIN,0,.64))
men('snow2',{A:['5a6a80'],C:['7a2e2c'],SHD:['7a2e2c'],MET:['a0aebc'],FUR:['8a7258'],B:['4a4640'],HAIR:['8a4a22','c8a45a'],LEA:['5e4028']},legs='wrap',boots='fur',sleeve='long',slm=A,topm=LEA,pauld=FUR,pr=2.9,hat='nasal',aven=MET,beard='fork',skirt=.62,skm=A,hem=FUR,belt=LEA,buckle=GOLD,cape=C,capec=FUR,capel=16,glove=LEA,tool='spear',off='round',shp=(6,LIN,0,.64))
men('high',{A:['7a3230'],C:['26382c'],MET:['8a8a8c'],LIN:['cdc6ae'],HAIR:['a84e22','7a3a1c'],SHD:['6a4628'],ACC:['c03a30'],GOLD:['c8a048']},legs='kilt',boots='tall',sleeve='mail',topm=LEA,pauld=MET,pr=2.2,hat='nasal',crest='tail',beard='full',skirt=.62,skpat=tar,plaid=A,belt=LEA,buckle=GOLD,tool='great',two=1)
men('swamp',{SKIN:['b89a78'],A:['4c5a3c'],C:['33443a'],LIN:['c0b894'],SHD:['6a6a44'],LEA:['4a3a24'],MET:['7a7a60'],ACC:['7a8a3a']},legs='wrap',boots='bare',sleeve='roll',topm=LEA,pauld=LIN,pr=2.3,hat='bone',skirt=.6,skm=C,over=(.5,LEA),beads=LIN,cape=C,capel=14,tool='trident',off='tower',shp=(1,LEA,2.2,0),shm=SHD,sht=LEA)
men('hollow',{SKIN:SK_P,A:['3a2c50'],C:['2a2040'],SHD:['4a3a68'],MET:['5a5a6c'],GOLD:['8a80a8'],ACC:['7a4a9a'],GLOW:['b08aff']},**PL,hat='closed',crest='wings',crm=MET,skirt=.85,skm=C,hem=GOLD,belt=LEA,cape=C,capehem=GOLD,tool='flame',two=1)
men('japan',{SKIN:SK_J,HAIR:H_B,A:['7a2228'],MET:['3c4048'],C:['7a2228'],GOLD:['d0a444'],B:['2c2c38'],LEA:['4a2e24'],ACC:['b02c2c'],STEEL:['c0c8d0']},legs='shin',boots='sandal',sleeve='long',slm=B,cuff=MET,topm=A,pat=(1,MET,1.7,0),pauld=A,lam=1,pr=2.9,ptrim=GOLD,hat='kabuto',skirt=.62,skm=A,skm2=A,skpat=(1,MET,1.7,0),flare=1.1,belt=LIN,tool='katana',two=1)
men('lava',{A:['2e2624'],C:['b04a20'],SHD:['3a2e2c'],MET:['565058'],GOLD:['c86a28'],ACC:['e07020'],GLOW:['ffa030'],B:['2e2622']},**PL,spike=MET,hat='closed',crest='spikes',skirt=.55,skm=B,hem=C,belt=C,tool='war',two=1,cape=B,capehem=C,ptrim=C)
men('sunken',{SKIN:['a89a88','8aa098'],A:['2f6068'],C:['24505c'],SHD:['c8b89a'],MET:['6a9a94'],GOLD:['c0a868'],ACC:['d8705a'],LIN:['d8cdb8']},legs='mail',boots='plate',sleeve='mail',topm=MET,pat=(4,0,1.6,2.),pauld=LIN,lam=1,pr=2.7,hat='nasal',crest='wings',crm=ACC,aven=MET,skirt=.62,skm=C,hem=GOLD,belt=GOLD,tool='trident',off='round',shp=(6,ACC,0,1.3),sht=GOLD,cape=C)
men('blood',{SKIN:SK_P,A:['5c1418'],C:['7c1a1e'],SHD:['3a2224'],MET:['6a5a5e'],GOLD:['8a5a50'],ACC:['b02020'],LIN:['b8a48e'],GLOW:['ff5040']},**PL,hat='greathelm',crest='spikes',skirt=.9,skm=C,over=(.6,LIN),belt=LEA,cape=C,tool='mace',off='tower',emb='cross',embm=ACC,spike=MET)
men('capital',{A:['2c4274'],C:['2c4274'],SHD:['e0dcd0'],MET:['c0c8d0'],GOLD:['e0b850'],ACC:['3a62a8'],LIN:['ece4d0'],B:['2c2838']},**PL,gild=1,ptrim=GOLD,hat='closed',crest='plume',skirt=.6,skm=C,hem=GOLD,belt=GOLD,cape=C,capehem=GOLD,tool='halberd',off='heater',emb='orb',sht=GOLD,pat=(5,GOLD,.6,0))
men('jungle',{SKIN:SK_D,HAIR:H_B,A:['1f7a62'],C:['c8402c'],SHD:['2a8a7a'],FUR:['c89048'],BOOT:['4a2c1a'],GOLD:['d8a83c'],ACC:['d83a34'],LIN:['e8dfc4'],STEEL:['5a6a5e'],B:['e0b040'],MET:['c89a40']},legs='bare',boots='sandal',sleeve='none',band=GOLD,topm=FUR,pat=(7,BOOT,2.,1.6),pauld=GOLD,pr=2.2,hat='jaguar',skirt=.6,skm=C,hem=GOLD,skpat=(10,B,3,0),collar=GOLD,colpat=(6,A,1.2,2.4),belt=A,tool='club',off='round',shp=(6,ACC,0,1.3),sht=GOLD)
men('coral',{SKIN:SK_M,A:['35506c'],C:['8a2824'],SHD:['5a3a24'],MET:['9aa0a4'],GOLD:['d0a040'],LEA:['5a3a24'],LIN:['e4dcc8'],B:['3a3844']},legs='trousers',boots='tall',sleeve='long',slm=C,cuff=GOLD,topm=LIN,vest=C,hat='tricorn',beard='fork',skirt=.62,skm=C,hem=GOLD,belt=LEA,buckle=GOLD,strap=LEA,sash=GOLD,tool='scimitar',off='buckler')
men('aval',{A:['ddd4c0'],C:['e8e0cc'],SHD:['e8dfc8'],MET:['d8c078'],GOLD:['ecc860'],ACC:['5a90b8'],LIN:['f0ead8'],B:['8a7a5a'],GLOW:['fff0b0']},**PL,hat='nasal',crest='wings',crm=LIN,aven=MET,hair='long',skirt=.8,skm=C,hem=GOLD,belt=GOLD,cape=C,capehem=GOLD,tool='lance',off='kite',emb='orb',sht=GOLD)
men('sava',{SKIN:SK_K,HAIR:H_B,A:['b03a24'],C:['b03a24'],SHD:['e0d4b8'],FUR:['c89850'],GOLD:['d8a040'],ACC:['e04a2a'],LIN:['ece0c4'],LEA:['7a4a2a']},legs='bare',boots='sandal',sleeve='none',band=GOLD,topm=LEA,pauld=FUR,pr=2.7,hat='feathers',nf=9,fl=4.2,skirt=.62,skm=A,hem=GOLD,collar=ACC,colpat=(1,LIN,1.0,0),belt=GOLD,plaid=C,tool='spear',off='tower',shp=(7,C,3.4,1.2),sht=LEA)
# ---- named persons of the court
N['king']=mk({'pal':{SKIN:['d6a27c'],HAIR:['b8b0a4'],A:['8a1c22'],C:['a02028'],FUR:['e8e2d4'],GOLD:['e0b44a'],MET:['98a2ae'],ACC:['c82a30'],BOOT:['3a2420'],B:['3a2c34']},'bulk':1.22},skirt=.95,hem=GOLD,over=(.55,B,GOLD),hat='crown',hair='long',beard='full',cape=C,capec=FUR,capehem=FUR,capel=19,capew=1.1,belt=GOLD,beads=GOLD,cuff=FUR,sleeve='wide',tool='sword')
N['advisor']=mk({'pal':{SKIN:['d6a27c'],HAIR:['d8d8d0'],A:['5a2440'],C:['3a3236'],GOLD:['c8a04a'],LIN:['d8ccb0']},'bulk':1.05},old=1,skirt=1.,hem=GOLD,hair='ring',beard='long',cape=C,capehem=GOLD,sleeve='wide',cuff=GOLD,belt=GOLD,beads=GOLD,tool='book')
N['general']=mk({'pal':{SKIN:['c48e66'],HAIR:['4a3a30'],C:['8a1c22'],SHD:['8a1c22'],MET:['b0a078'],ACC:['c83028'],GOLD:['d8b050'],B:['3a2c2c']},'bulk':1.25},**PL,ptrim=GOLD,hat='nasal',crest='plume',beard='full',skirt=.6,skm=C,hem=GOLD,belt=LEA,cape=C,capehem=GOLD,capel=18,tool='sword',off='heater',emb='cross',sht=GOLD)
N['commander']=mk({'pal':{SKIN:['e0b090'],HAIR:['5a2a30'],C:['a02434'],SHD:['b0c0d0'],MET:['b4c4d4'],GOLD:['d8b050'],B:['4a4a5a']},'bulk':1.05,'fem':1},**PL,ptrim=GOLD,pr=2.3,hat='circlet',hair='long',skirt=.6,skm=C,hem=GOLD,belt=GOLD,cape=C,capel=17,tool='sword',off='round',sht=GOLD)
N['merchant']=mk({'pal':{SKIN:['c48e66'],HAIR:['3a2a20'],A:['4a3a5c'],C:['a8742c'],GOLD:['d8b050'],LEA:['6a4628']},'bulk':1.25},skirt=.85,over=(.5,C,GOLD),hat='hood',hatm=A,beard='full',belt=GOLD,back='basket',strap=LEA,tool='lantern',hem=GOLD)
N['bandit']=mk({'pal':{SKIN:SK_M,HAIR:H_B,A:['4a3a34','3a3438','503028'],B:['2e2a2a'],C:['2c2628','4a2024','2a3228'],LEA:['4a3222'],BOOT:['221a16']},'bulk':1.1},skirt=.4,hat='hood',mask=1,belt=LEA,strap=LEA,legs='wrap',pauld=LEA,pr=2.1,onep=1,tool='sword',hilt=MET,glove=LEA)
N['rogue']=mk({'pal':{SKIN:SK_M,HAIR:H_B,A:['2a2832','2c2a2a'],B:['1e1c24'],C:['1e1c26','2a1c24'],LEA:['4a3020'],BOOT:['141218'],STEEL:['a0a8b0']},'bulk':.95},skirt=.36,hat='hood',mask=1,maskm=B,belt=LEA,strap=LEA,legs='wrap',boots='tall',tool='sword',hilt=MET,glove=LEA,cape=C,capel=12,scarf=ACC,scarfshort=1)
N['thug']=mk({'pal':{SKIN:SK_M,HAIR:['3a2418','1c1618'],A:['5a3a2a','4a3a30'],B:['3a2a20'],C:['6a5040'],LEA:['5a4030'],BOOT:['2a1a10']},'bulk':1.4,'tall':1.06},skirt=.42,topm=SKIN,sleeve='none',vest=LEA,skm=A,belt=LEA,beltw=1.6,buckle=MET,hair='bald',beard='full',pauld=LEA,pr=2.6,onep=1,band=LEA,legs='wrap',tool='club')
