"""Slot sorts of UADD_WoWForeverFitness: key -> one letter per %s slot (v value, f free name, n game name,
our text, u English unit/word, p the addon's plural letter: "s" or "", which Index.lua drops; our Ukrainian
keeps the %s and writes {one|few|many} after the number).
Keys only: no English (the addon is all rights reserved). Made by hand from the pinned code."""

_RAW = """
# hash=letters, by batch (v value, f free name, n game name, t our text, u English unit)
# batch 1
f817cfad=vt cf59dc42=vt cdb6c347=vvt 84bc90ba=vvt 0ad3ee06=vt bac2c915=vt fb3f29e0=vt
657f1359=vt
# twins made by wff_source.TWINS: the line with the accumulated output's slot taken off
232efcee=vvv 118a6095=vvv
# batch 5
c06e21d6=f ee8c986f=f
# batch 6
abbaf37c=t 216a503f=t 63357ee0=vv 2aa554ca=tvv
# batch 7
0059b80a=vp 38d2d732=vp c2fc80ef=vp b38a3345=vp 4a0f1941=vp 0f9a7406=vp 7fb549f8=tv 36588740=v 6579166c=v
88fadc20=nv 03035dac=nv f460b49f=v 6f5db641=v
# batch 8
4d1075a3=v 792da1c1=vv 9e7fdb22=v 96def6a4=v 28201ff4=v 06320406=vvv 60ffc56c=tv 4813877f=tv eedb71a8=vv
5860c9f3=v b6793bd6=tv 3c879fcb=t 95aa5fa1=v 6f0a05d0=v 23d1d001=v ac675885=v 7df63cd9=v 8b9d42c4=v 2801c9a7=v
97b5b7cf=v 731b91f9=v
# batch 9
1758dedd=v 2ef26913=vv d5c898e2=tfv 6a47c839=vfv 02416f76=v 1b8e9722=v 51bbf5e3=v cf14f6a6=v fd3bd470=v
71de1d49=v e9d64cff=fvu 144f88ae=tvfvv 1898a055=v 2eecbab6=v bae30319=vv 921e2407=v 13118221=v d8de4806=v
73c18765=v 2921513f=v 58f53be4=v a2e4146d=v 85ce08bc=v 422bf231=v cb8c0363=v 5a0f030b=t b0986a52=v b3f02ee2=t
e424c3ef=v e3836e77=v 72dd442e=v 7b65a614=v 73178aed=v a73560ae=v 2ca65726=v 5f8a2f3d=v 2cf62e55=v 7e5baecc=v
87006586=v 3f961bd4=v 395c5038=v 29a478dc=v 210d0b95=v e93a2486=v 0b227e3f=v f8c9cff8=v 59af32db=v 0fd0c3b2=v
25a5e66c=v 0b4dffcc=v 26d26b98=v cd0040fb=t 310b04e8=v 5557c958=v 87b85b4b=v a2ad3809=v ba6748e7=vt daecffbf=v
e780dd05=v 6594bdbd=v bb93d466=tvvv bae994d9=nn 2a11721b=v fdbdf2fb=v 0d68f276=v dc341864=v 45e23790=u
f95c1185=v 86b5b0ff=v 4b3ddd0a=v beb9d21b=vvv 86d8898f=f ab95cdd2=f a895db54=tv 32a8e5bb=t 34b50c6a=t
b3a43118=t ad62fe3e=f ae216253=f
# batch 10
b8a4f223=ff d81a2629=uvvvvv 70856a21=vp 482354eb=u a217c20b=t d25e956d=u 9c9ebfb2=v a6f30c10=vv f6358148=u
e80b1b29=v 9e6c1cc2=v b6b9615d=v cd2de24a=v 1f78dacc=v 82cd94f6=v 4b4bfd75=v 07807ecd=vvv ceebab6d=vvv
7ba90c74=vvv ebc33d0d=vv 140a664b=u ff922320=t 18c6bc61=vv e650edad=v fa787946=v 8acc7d57=v 418927b1=vv
f96ace12=vv f01e1a08=tv dc95ddea=tv 61c9deb9=t e3911114=tv d052a8f6=tv a6a9a072=tv 402c9a59=t 6c2c2f9a=t
7df5eb45=v ca46e00f=v 15b0d799=v d8da423a=t 94092b86=v f0cc45e9=f c1bdab5e=v 46059150=v 92d05b30=v 48dded60=t
0f471f6f=n 360c8ad9=nf 8752dd76=t e4d8b999=u 3f9b95cf=v 1099c587=ff ed2fcf67=t
# batch 11
9ba49217=v b78d065e=vv 720b0488=f 409a7589=f 5d6d72ea=vv b6147598=nvv c2957ddb=n b9adff45=v 464644df=v
3f66a719=v ba29df23=vn 6aa97eb8=v 87b2983c=v 876a3638=v 75c4c5a5=tvv 6f44606b=v a4c73a64=v 15bc68bc=v
3673bee4=vu 0ddcce40=v b0ea2c1f=nvvv 08a85f18=vvvvvvvv ac595da6=n 592743a4=n 15987f61=nn 05f9e9d2=n fd995364=n
fd4db0a7=nn 2adfa1ca=n 86fb62c1=v 0c282436=t 7b8a16f2=v c8a9231f=f b157acf4=ff 87b79ea1=f ca492d7b=vn
ee7bd286=t f69fa14b=t 87602d3c=u 66694968=v ff638ea1=vu 1e01cd37=vn 5931895c=v f93e6965=nu 0509a0d6=n
4b68f641=u bc13e70c=u 0d9a00d7=f 43556d22=f 2efee9c5=fff 2919e5c5=v dcf1d8a8=f 896387e8=f 99690796=vu
567135b5=fvu 27cd7971=v c3325c29=v 4d4acfd9=u 99764898=ff 213cb0c4=f f54addf2=f 831939e2=v ac824d30=u
e4699fc5=u 7ce55265=v 2e030168=u 444b36d7=uuuvvu b0c890b2=t 66f41364=ff eb0ea4a9=u 14268081=uu 8664b7ac=v
2eb03f9f=v 50620068=v dbda3008=v e846b84c=v db9eaa49=f ac1326f1=u f870f218=v e01a8b41=vu bb0850bd=u ca948050=v cb1aa1e7=u
ca7931cf=u 85aefff7=f e79b62bd=u 5e8a86ab=fv 6229e0c8=v 379ed9b6=v c8616998=vu 16c9a22c=vv 550ab63e=vv
# batch 12
de184b2b=v 8f9cf6c3=vv fcf43482=f 120a0b67=v daa2a98b=v 1da276fc=v 8897d332=v 23b077c5=t 0cf28d55=f 89c388f8=u
14e2b481=f 3458d35c=vvp ac5f3766=u 8fbc0a3e=vf 0859fec1=v 9e2eb572=v a1a21b24=v 55160d46=u 6833cffe=ttt
91d930d7=tt d757ee95=vvv 08ad4279=v 0d3ef503=v c09f7393=fvt 43c0052b=fv 0b593ff8=u 9e94d88e=n 9715f36a=n
a75aa9c8=n d57190d7=n 3e319fd6=n da40fb5f=n f1afd06d=n 295d51d6=n 9825b6e4=n 200aa24a=n 172f561d=n 1fb6b74a=n
cb95ffe4=n 1390f26c=n 18e1a7bd=v 9bcf242d=v 7bfd3093=vv 84ed2c3f=v 68319701=v c740fd65=u 3ac93840=vu d4176ee4=vu
59aed0bb=v b3661369=fvu f84113bb=v 47990f1e=vffvvfu 4460cbc1=f cee6faab=f b1a678a3=f 003d0963=u 0281de96=vf
71ed4b74=fvv b5a75cc6=nv 1d6fa796=n 94012692=f 0dcb4d49=v 0b9411e9=f d8d68fab=f 6c9c44b6=fv 67d85723=v
fbbc3edc=v 65434cb5=vfuu e2d42ce2=fv e9528aa7=v a2734ec0=vfuu 0dd75d9f=v 90329805=v 0dd41359=v b02de137=ff
d02fc472=f bd80e4ad=ffv 37413ac9=fffv a1b80d20=fffv bac39af5=fffv 0cf7a307=f 4b5b3d14=fvv f7af976a=ffv
37116a0a=ffvf 65a47e4d=ffuv 66906730=v 8d8290ca=ff 9c023878=ff 28309074=f e92f22ce=vv ed04a2b2=fuv 2ffed5ee=f
58dc9a3a=v 3c3e5418=f c223db22=f f43b7828=f 68ed35a0=fvf 0d2dec8a=f 231947b1=ffv 1ed3be40=ff e048723f=f
81ce9efb=ff 923f3ab0=vpf 02b1cec0=ff 0d2e78eb=f 369ac1c4=ff 0d350d77=f f489d7df=nvn 74fe9cc2=fvvv 7f28a7b8=v
1c87788b=ff
# batch 13
8f73f712=v c24823e1=v c43b2785=v 29f4d416=vf e3093680=vun e1f1879b=v e1e94dec=v bec87e98=f fbda6edb=v
2f11f995=v a91c1d6d=v 444d3510=v 7ab3a114=n ad5ee17f=v 7991ced6=v 73cd2c4c=f 88b71c3e=u 27a9e666=f 1556b774=v
23d7bf6a=uu cef65bff=uu bd3c876b=vt 767f414d=v da984d99=v ca301ea4=v cbe13800=fv 5831d959=v 62bca45e=fu
76849705=fv 84b6e917=v 6c9560a6=fv a8e8c62d=f 8cc3d40d=f 66627b11=f 11c6f473=fv 2921d294=v 2fcd1a12=v
666259d5=v 30af94b9=v 037795a7=u 67970cdd=f 1301a826=vvvv 71dd611c=ff ac875b24=v 9f406338=vu 2f607dae=v
43efa0ed=f 7018d2f3=fv bd21d49b=uvf f37cffe3=v dba5164c=vf 2bb6fa70=f b5c2426e=vvv 588283f0=vv 6bdc5ba4=v
4b9ff945=v eeb4bcac=v 266c1ca2=u dc07a20a=u 38d7f934=fn f0866134=ffv 2e0327c5=v 06c7bcf1=fv 75916685=fv
281ad41e=v e921deee=ffvf 905dc233=u 91991dab=u
"""
SORTS = {"Code." + t.split("=")[0]: t.split("=")[1] for ln in _RAW.splitlines() if ln[:1] != "#"
         for t in ln.split()}
# keys whose given slot (0-based) is the addon's plural letter ("s" or ""): sorted p, Index.lua drops it
PLURAL_SLOT = {"Code.0059b80a": 1,
               "Code.38d2d732": 1,
               "Code.c2fc80ef": 1,
               "Code.b38a3345": 1,
               "Code.4a0f1941": 1,
               "Code.0f9a7406": 1,
               "Code.70856a21": 1,
               "Code.3458d35c": 2,
               "Code.923f3ab0": 1}

# fixed boxes (UI.lua main tabs, QuickBets and Gambling tabs, Tracker tile labels): key -> letters allowed
LONG = {"Code.0b87e37f": 16, "Code.0b8816bb": 5, "Code.0d0f66c2": 14, "Code.0d45c13a": 5,
        "Code.1e97263e": 16, "Code.273abfdf": 16, "Code.2aedcdb9": 16, "Code.37dd14ba": 16,
        "Code.384e2ef3": 8, "Code.3e659073": 8, "Code.4447858f": 16, "Code.444e8d18": 16,
        "Code.47ad15b9": 14, "Code.55e80d01": 8, "Code.573edd74": 11, "Code.58f14629": 16,
        "Code.69749ae1": 12, "Code.70c7788f": 16, "Code.70c88f00": 16, "Code.7c8672a5": 14,
        "Code.7c888a95": 14, "Code.7d7618f2": 7, "Code.857f16ad": 14, "Code.8aca3ff6": 14,
        "Code.9bda8ec9": 14, "Code.a376a21d": 16, "Code.a770e2f7": 7, "Code.ab92fd0a": 16,
        "Code.afb14b74": 16, "Code.c2552b00": 14, "Code.c28f6c1c": 16, "Code.cd4f6d8a": 7,
        "Code.d1ee892f": 16, "Code.d3466e3c": 8, "Code.dc7a4a72": 16, "Code.f698dd46": 16,
        "Code.f7cacd7a": 14}
BOX = set(LONG)
