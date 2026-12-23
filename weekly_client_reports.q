// ####################################################################################################
// WEEKLY REPORT (KAIKO, HDB AND COMBINED)
// ####################################################################################################

H: hopen 7004;
KAIKOquote: H "KAIKOquote";
KAIKOtrade: H "KAIKOtrade";
hclose H;
KAIKOtrade:(); .Q.gc[]
select count i by date from KAIKOtrade
//adding only 1 day
H: hopen 25001;
kaikoquote1: H "quote";
kaikotrade6: H "trade";
hclose H;
KAIKOquote: KAIKOquote, kaikoquote1;
KAIKOquote: KAIKOquote, kaikoquote1, kaikoquote2, kaikoquote3, kaikoquote4, kaikoquote5, kaikoquote6;
KAIKOtrade: KAIKOtrade, kaikotrade1, kaikotrade2, kaikotrade3, kaikotrade4, kaikotrade5, kaikotrade6;
KAIKOquote: `date xasc select from KAIKOquote;
KAIKOtrade: `date xasc select from KAIKOtrade;



KAIKOWeeklyReport:{[SD;ED;S]
// Kaiko Trade table
AA:select exVol: sum tv, exVolUSD: sum (pt*tv), avgPx: avg pt by ex, sym, date from KAIKOtrade where date within (SD;ED), sym like S;

//Kaiko Quote table
B: select from KAIKOquote where date within (SD;ED), sym like S;
B: update spread: (bask-bbid), depth:(bavol+bbvol)%2 from B;
BB:select med_spread:med spread, med_depth:med depth by ex, sym, date from B;

// Join Kaiko Quote Onto Kaiko Trade
A: AA lj BB;

// Add Goldexecution data for marketmaking data only (not execution or prop)
incLIST: enlist[`main;`dfastr00;`mastrbitbankastrjpy0;`mastrcryptoastrusd0;`mastrokxastrusdc0;`mastrgateastrusdt0;`mastrokxastrusdt0;`mastrcryptoastrusdt0;`mewtkrakenewtusd0;`intrlp00;`mintrgateintrusdt0;`mintrmexcintrusdt0;`kiltlp00;`mkiltmexckiltusdt0;`mmythmexcmythusdt0;`mmythgatemythusdt0;`mnearcryptonearusd0;`mnearokxnearusdc0;`mnearokxnearusdt0;`mneargatenearusdt0;`mnearcryptonearusdt0;`nodlmrktmkngkrakennodlusdeur;`mnodlmexcnodlusdt0;`mnodlgatenodlusdt0;`msklcryptosklusd0;`msklmexcsklusdt0;`msklcryptosklusdt0;`msklkucoinsklusdt0;`msklgatesklusdt0;`msklokxsklusdt0;`mtraccoinbasetracusd0;`mtraccryptotracusd0;`mtrackucointracusdt0;`mwcfgcoinbasewcfgusd0;`mwcfgokxwcfgusdt0;`mkiltgatekiltusdt0;`msklcoinbasesklusd0;`mintrlp00;`mkyvegatekyveusdt0;`MDOTCRYPTODOTUSD0;`MDOTOKXDOTUSDT0;`MDOTCRYPTODOTUSDT0;`MDOTGATEDOTUSDT0;`MDOTKUCOINDOTUSDT0;`MKYVECRYPTOKYVEUSD0;`MKYVEGATEKYVEUSDT0;`MXARBYBITXARUSDT1;`MASTROKXASTRUSDT01;`MASTROKXASTRUSDT2];
C: select from goldexecution where date within (SD;ED), sym like S, account in incLIST;
C: update sym: `CFGUSDT from C where ecn=`okx, sym=`WCFGUSDT;
C: update ex: upper [ecn] from C;
C1: select avgBuyPx:wavg[vol;price], buyVol: sum vol by ex, ts.date, sym, client, account from C where side=`buy;
C2: select avgSellPx:wavg[vol;price], sellVol: sum vol by ex, ts.date, sym, client, account from C where side=`sell;
C3: lj [C1;C2];
C3: update avgBuyPx: 0f^avgBuyPx, buyVol: 0f^buyVol,avgSellPx: 0f^avgSellPx, sellVol: 0f^sellVol from C3;
C3: update dfVol: buyVol+sellVol by sym, ex, account from C3;
C3: update dfVol: 0f^dfVol, dfVolUSD: (avgBuyPx*buyVol)+(avgSellPx*sellVol) from C3;
C3: update spreadcaptured: (avgSellPx-avgBuyPx) from C3 where avgBuyPx>0f, avgSellPx>0f;            
C3: update spreadcaptured: 0f from C3 where (avgSellPx=0f)|(avgBuyPx=0f);        
X: select fee: sum ?[`USDT=feeccy;fee;fee*price] by ts.date, ex, sym, account from C;
D: 0! lj [C3;X];
D:3!D;

// JOIN goldex table onto (QUOTE|~|TRADE) table
E: A lj D;
E: update med_spreadpct: (med_spread%avgBuyPx) from E;
E: update med_spreadpct: (med_spread%avgPx) from E where (avgBuyPx=0f)|(avgBuyPx=0N);
E: update mktShare: (dfVol % exVol) from E;
E: update mktShare:0f from E where (dfVol=0f)|(dfVol=0N);

3! `sym`ex xasc select ex, sym, date, avgBuyPx, avgSellPx, spreadcaptured, med_spread, med_spreadpct, dfVol, dfVolUSD, exVol, exVolUSD, fee, mktShare, med_depth from E
}

KAIKOWeeklyReport[2024.08.04;2024.08.10;"EWT*"]


 
// ####################################################################################################
// ####################################################################################################


HDBWeeklyReport:{[SD;ED;S]

//GATE TRADE
 F: select exVol: sum tv, exVolUSD: sum (pt*tv), avgPx: avg pt by ex, sym, date from trade where date within (SD;ED), sym like S; //, (ex=`GATEIO)|(ex=`BITBANK);

//GATE QUOTE
 G: select from quote where date within (SD;ED), sym like S; //, (ex=`GATEIO)|(ex=`BITBANK);
 G: update spread: (bask-bbid), depth:(bavol+bbvol)%2 from G;
 G1: select med_spread:med spread, med_depth:med depth by ex, sym, date from G;
 H: F lj G1;

//GATE GOLDEX
 //incLIST: enlist[`main;`dfastr00;`mastrbitbankastrjpy0;`mastrcryptoastrusd0;`mastrokxastrusdc0;`mastrgateastrusdt0;`mastrokxastrusdt0;`mastrcryptoastrusdt0;`mewtkrakenewtusd0;`intrlp00;`mintrgateintrusdt0;`mintrmexcintrusdt0;`kiltlp00;`mkiltmexckiltusdt0;`mmythmexcmythusdt0;`mmythgatemythusdt0;`mnearcryptonearusd0;`mnearokxnearusdc0;`mnearokxnearusdt0;`mneargatenearusdt0;`mnearcryptonearusdt0;`nodlmrktmkngkrakennodlusdeur;`mnodlmexcnodlusdt0;`mnodlgatenodlusdt0;`msklcryptosklusd0;`msklmexcsklusdt0;`msklcryptosklusdt0;`msklkucoinsklusdt0;`msklgatesklusdt0;`msklokxsklusdt0;`mtraccoinbasetracusd0;`mtraccryptotracusd0;`mtrackucointracusdt0;`mwcfgcoinbasewcfgusd0;`mwcfgokxwcfgusdt0;`mkiltgatekiltusdt0;`msklcoinbasesklusd0;`mintrlp00;`mkyvegatekyveusdt0;`MDOTCRYPTODOTUSD0;`MDOTOKXDOTUSDT0;`MDOTCRYPTODOTUSDT0;`MDOTGATEDOTUSDT0;`MDOTKUCOINDOTUSDT0;`MKYVECRYPTOKYVEUSD0;`MKYVEGATEKYVEUSDT0;`MXARBYBITXARUSDT1;`MASTROKXASTRUSDT01;`MASTROKXASTRUSDT2];
 I: select from goldexecution where date within (SD;ED), sym like S; //account in incLIST, (ecn=`gateio)|(ecn=`bitbank);
 I: update ex: upper [ecn] from I;
 J1: select avgBuyPx:wavg[vol;price], buyVol: sum vol by ex, ts.date, sym, client, account from I where side=`buy;
 J2: select avgSellPx:wavg[vol;price], sellVol: sum vol by ex, ts.date, sym, client, account from I where side=`sell;
 J3: lj [J1;J2];
 J3: update avgBuyPx: 0f^avgBuyPx, buyVol: 0f^buyVol,avgSellPx: 0f^avgSellPx, sellVol: 0f^sellVol from J3;
 J3: update dfVol: buyVol+sellVol by sym, ex, account from J3;
 J3: update dfVol: 0f^dfVol, dfVolUSD: (avgBuyPx*buyVol)+(avgSellPx*sellVol) from J3;
 J3: update spreadcaptured: (avgSellPx-avgBuyPx) from J3 where avgBuyPx>0f, avgSellPx>0f;            
 J3: update spreadcaptured: 0f from J3 where (avgSellPx=0f)|(avgBuyPx=0f);        
 X1: select fee: sum ?[`USDT=feeccy;fee;fee*price] by ts.date, ex, sym, account from I;
 K: 0! lj [J3;X1];
 K:3!K;

 L: H lj K;
 L: update med_spreadpct: (med_spread%avgBuyPx) from L;
 L: update med_spreadpct: (med_spread%avgPx) from L where (avgBuyPx=0f)|(avgBuyPx=0N);
 L: update mktShare: (dfVol % exVol) from L;
 L: update mktShare:0f from L where (dfVol=0f)|(dfVol=0N);

 3! `sym`ex xasc select ex, sym, date, avgBuyPx, avgSellPx, spreadcaptured, med_spread, med_spreadpct, dfVol, dfVolUSD, exVol, exVolUSD, fee, mktShare, med_depth from L
}

HDBWeeklyReport[2024.09.08;2024.09.14;"ASTRJP*"] 



// ####################################################################################################
// ####################################################################################################



WeeklyReport:{[SD;ED;S]
// Kaiko Trade table
AA:select exVol: sum tv, exVolUSD: sum (pt*tv), avgPx: avg pt by ex, sym, date from KAIKOtrade where date within (SD;ED), sym like S;

//Kaiko Quote table
B: select from KAIKOquote where date within (SD;ED), sym like S;
B: update spread: (bask-bbid), depth:(bavol+bbvol)%2 from B;
BB:select med_spread:med spread, med_depth:med depth by ex, sym, date from B;

// Join Kaiko Quote Onto Kaiko Trade
A: AA lj BB;

// Add Goldexecution data for marketmaking data only (not execution or prop)
//incLIST: enlist[`main;`dfastr00;`mastrbitbankastrjpy0;`mastrokxastrusdt0;`mastrcryptoastrusd0;`mastrokxastrusdc0;`mastrgateastrusdt0;`mastrokxastrusdt0;`mastrcryptoastrusdt0;`mewtkrakenewtusd0;`intrlp00;`mintrgateintrusdt0;`mintrmexcintrusdt0;`kiltlp00;`mkiltmexckiltusdt0;`mmythmexcmythusdt0;`mmythgatemythusdt0;`mnearcryptonearusd0;`mnearokxnearusdc0;`mnearokxnearusdt0;`mneargatenearusdt0;`mnearcryptonearusdt0;`nodlmrktmkngkrakennodlusdeur;`mnodlmexcnodlusdt0;`mnodlgatenodlusdt0;`msklcryptosklusd0;`msklmexcsklusdt0;`msklcryptosklusdt0;`msklkucoinsklusdt0;`msklgatesklusdt0;`msklokxsklusdt0;`mtraccoinbasetracusd0;`mtraccryptotracusd0;`mtrackucointracusdt0;`mwcfgcoinbasewcfgusd0;`mwcfgokxwcfgusdt0;`mkiltgatekiltusdt0;`msklcoinbasesklusd0;`mintrlp00;`mkyvegatekyveusdt0;`MDOTCRYPTODOTUSD0;`MDOTOKXDOTUSDT0;`MDOTCRYPTODOTUSDT0;`MDOTGATEDOTUSDT0;`MDOTKUCOINDOTUSDT0;`MKYVECRYPTOKYVEUSD0;`MKYVEGATEKYVEUSDT0;`MXARBYBITXARUSDT1;`MASTROKXASTRUSDT01;`MASTROKXASTRUSDT20];
C: select from goldexecution where date within (SD;ED), sym like S;
C: update sym: `CFGUSDT from C where ecn=`okx, sym=`WCFGUSDT;
C: update ex: upper [ecn] from C;
C1: select avgBuyPx:wavg[vol;price], buyVol: sum vol by ex, ts.date, sym, client, account from C where side=`buy;
C2: select avgSellPx:wavg[vol;price], sellVol: sum vol by ex, ts.date, sym, client, account from C where side=`sell;
C3: lj [C1;C2];
C3: update avgBuyPx: 0f^avgBuyPx, buyVol: 0f^buyVol,avgSellPx: 0f^avgSellPx, sellVol: 0f^sellVol from C3;
C3: update dfVol: buyVol+sellVol by sym, ex, account from C3;
C3: update dfVol: 0f^dfVol, dfVolUSD: (avgBuyPx*buyVol)+(avgSellPx*sellVol) from C3;
C3: update spreadcaptured: (avgSellPx-avgBuyPx) from C3 where avgBuyPx>0f, avgSellPx>0f;            
C3: update spreadcaptured: 0f from C3 where (avgSellPx=0f)|(avgBuyPx=0f);        
X: select fee: sum ?[`USDT=feeccy;fee;fee*price] by ts.date, ex, sym, account from C;
D: 0! lj [C3;X];
D:3!D;

// JOIN goldex table onto (QUOTE|~|TRADE) table
E: A lj D;
E: update med_spreadpct: (med_spread%avgBuyPx) from E;
E: update med_spreadpct: (med_spread%avgPx) from E where (avgBuyPx=0f)|(avgBuyPx=0N);
E: update mktShare: (dfVol % exVol) from E;
E: update mktShare:0f from E where (dfVol=0f)|(dfVol=0N);

E1: 3! `sym`ex xasc select ex, sym, date, avgBuyPx, avgSellPx, spreadcaptured, med_spread, med_spreadpct, dfVol, dfVolUSD, exVol, exVolUSD, fee, mktShare, med_depth from E;

//GATE TRADE
F: select exVol: sum tv, exVolUSD: sum (pt*tv), avgPx: avg pt by ex, sym, date from trade where date within (SD;ED), sym like S; , (ex=`GATEIO)|(ex=`BITBANK)|(ex=`BYBIT);

//GATE QUOTE
 G: select from quote where date within (SD;ED), sym like S, (ex=`GATEIO)|(ex=`BITBANK)|(ex=`BYBIT);
 G: update spread: (bask-bbid), depth:(bavol+bbvol)%2 from G;
 G1: select med_spread:med spread, med_depth:med depth by ex, sym, date from G;
 H: F lj G1;

//GATE GOLDEX
 I: select from goldexecution where date within (SD;ED), sym like S, (ecn=`gateio)|(ecn=`bitbank)|(ecn=`bybit);
 I: update ex: upper [ecn] from I;
J1: select avgBuyPx:wavg[vol;price], buyVol: sum vol by ex, ts.date, sym, client, account from I where side=`buy;
J2: select avgSellPx:wavg[vol;price], sellVol: sum vol by ex, ts.date, sym, client, account from I where side=`sell;
J3: lj [J1;J2];
J3: update avgBuyPx: 0f^avgBuyPx, buyVol: 0f^buyVol,avgSellPx: 0f^avgSellPx, sellVol: 0f^sellVol from J3;
J3: update dfVol: buyVol+sellVol by sym, ex, account from J3;
J3: update dfVol: 0f^dfVol, dfVolUSD: (avgBuyPx*buyVol)+(avgSellPx*sellVol) from J3;
J3: update spreadcaptured: (avgSellPx-avgBuyPx) from J3 where avgBuyPx>0f, avgSellPx>0f;            
J3: update spreadcaptured: 0f from J3 where (avgSellPx=0f)|(avgBuyPx=0f);        
X1: select fee: sum ?[`USDT=feeccy;fee;fee*price] by ts.date, ex, sym, account from I;
K: 0! lj [J3;X1];
K:3!K;

L: H lj K;
L: update med_spreadpct: (med_spread%avgBuyPx) from L;
L: update med_spreadpct: (med_spread%avgPx) from L where (avgBuyPx=0f)|(avgBuyPx=0N);
L: update mktShare: (dfVol % exVol) from L;
L: update mktShare:0f from L where (dfVol=0f)|(dfVol=0N);

M:3! `sym`ex xasc select ex, sym, date, avgBuyPx, avgSellPx, spreadcaptured, med_spread, med_spreadpct, dfVol, dfVolUSD, exVol, exVolUSD, fee, mktShare, med_depth from L;

//Combining Kaiko report + Gate.io report
E1, M
}

WeeklyReport[2024.09.08;2024.09.14;"NODL*"]




// Spreadcaptured for the week
{[SD;ED]
 //incLIST: enlist[`main;`dfastr00;`mastrbitbankastrjpy0;`mastrcryptoastrusd0;`mastrokxastrusdc0;`mastrgateastrusdt0;`mastrokxastrusdt0;`mastrcryptoastrusdt0;`mewtkrakenewtusd0;`intrlp00;`mintrgateintrusdt0;`mintrmexcintrusdt0;`kiltlp00;`mkiltmexckiltusdt0;`mmythmexcmythusdt0;`mmythgatemythusdt0;`mnearcryptonearusd0;`mnearokxnearusdc0;`mnearokxnearusdt0;`mneargatenearusdt0;`mnearcryptonearusdt0;`nodlmrktmkngkrakennodlusdeur;`mnodlmexcnodlusdt0;`mnodlgatenodlusdt0;`msklcryptosklusd0;`msklmexcsklusdt0;`msklcryptosklusdt0;`msklkucoinsklusdt0;`msklgatesklusdt0;`msklokxsklusdt0;`mtraccoinbasetracusd0;`mtraccryptotracusd0;`mtrackucointracusdt0;`mwcfgcoinbasewcfgusd0;`mwcfgokxwcfgusdt0;`mkiltgatekiltusdt0;`msklcoinbasesklusd0;`mintrlp00;`mkyvegatekyveusdt0;`MDOTCRYPTODOTUSD0;`MDOTOKXDOTUSDT0;`MDOTCRYPTODOTUSDT0;`MDOTGATEDOTUSDT0;`MDOTKUCOINDOTUSDT0;`MKYVECRYPTOKYVEUSD0;`MKYVEGATEKYVEUSDT0;`MXARBYBITXARUSDT1;`MASTROKXASTRUSDT01;`MASTROKXASTRUSDT2];
 C: select from goldexecution where date within (SD;ED); //, account in incLIST;
 C: update sym: `CFGUSDT from C where ecn=`okx, sym=`WCFGUSDT;
 C: update ex: upper [ecn] from C;
 C1:select avgBuyPx:wavg[vol;price] by ex, sym from C where side=`buy;
 C2:select avgSellPx:wavg[vol;price] by ex, sym from C where side=`sell;
 C3: lj [C1;C2];
 C3: update spreadcaptured: (avgSellPx-avgBuyPx) from C3;
 C3
}[2024.09.01;2024.09.07]



/##################################################################################################
// Median Relative Depth Function - using HDB OR KAIKO
//##################################################################################################

// make sure there is a symbol-map on the process
H: hopen 14998;
symmap: H "symmap";
symmap.init[];
hclose H;

//EXAMPLE RUN
D:2024.01.18;
S:`NEARUSDT;
E:`GATEIO;

// fn.hdb.report.liquidity[<symbol>;<ecn>;<date>;<percentage from mid>]
// long run times - assign output to a variable on the server incase the GUI breaks ;-)
// DATA: fn.hdb.report.liquidity[`NEARUSDC;`OKX;2024.01.08;0.01]

fn.hdb.report.liquidityxbar[`NEARUSDT;`GATEIO;2024.03.03;0.01]

// needs an orders table and a quote table to work properly. quote table can be ours or a Kiako.
// get orders table to a Kaiko date process:
H: hopen 25001;
kaikoquote: H "(select from quote)";
orders: H ({[D;S;E] select from orders where date within (D;D+7), sym like S, ex=E};2024.01.08;"NEAR*";`CRYPTOCOM)
hclose H

select count i by date, sym, ex from KAIKOquote where date>2024.07.21, sym=`ASTRUSDT, ex=`OKX

// ------------ USING HDB AS QUOTE DATA  --------------------


fn.hdb.report.liquidityxbar: {[S;E;D;PC]
 // symmapp the sym to get exhange sym for orders table
 EXS: symmap.in[S;lower E];
 // get public data and get total volume PC away from midprice.
 A: select by 1 xbar et.second from distinct 0!select et,sym,bask, bbid, ap, av, bp, bv from quote where date=D, ex=E, sym=S;
 A: update X: 0.5*(bbid+bask) from A;
 A: update AP: X+(X*PC), BP: X-(X*PC) from A;
 A: update av2: {[V;P;X] sum V where P<=X}'[av;ap;AP], bv2: {[V;P;X] sum V where P>=X}'[bv;bp;BP] from A;
 A: `et xasc select et, sym, AP, BP, av2, bv2 from A;
 // get our orders and their window etc.
 AA: select startts: first sts, endts:  last ts, vol: first vol, price: first price, ecn: first ex, ident: last ident, sym:S, last side by lid from orders where date=D, sym=EXS, status in `open, ex=E; 

 PICK: {[AA;E;AP;BP;S;TS]
  DS: select from AA where sym=S, TS within(startts;endts);
  AV: exec sum vol from DS where side=`sell, price<=AP;
  BV: exec sum vol from DS where side=`buy, price>=BP;
  :enlist (`et`sym`dfav`dfbv`orders`lids)!(TS;S;AV;BV;count[DS];exec lid from DS);
 };

 J: {[AA;E;PICK;A] PICK[`startts xasc AA;E;;]'[A[`AP];A[`BP];A[`sym];A[`et]] }[AA;E;PICK; ] peach A;

 // generate percentage values on top of the absolute values, calculate exdepth and df depth seperately in case df depth = 0
 D1: update dfaskpc: dfav%av2, dfbidpc: dfbv%bv2 from lj[A;select by et, sym from raze[J]];
 DD: select from D1;
 E1: select ecn:E, askmed: med[av2], bidmed: med[bv2] by sym from DD;
 E2: select ecn:E, dfaskmed: med[dfav], dfbidmed: med[dfbv] by sym from DD;
 E3: E1 uj E2;
 select date:D, ecn, sym, dfdepth: (0f^dfbidmed+0f^dfaskmed), exdepth: (bidmed+askmed) from E3
}

fn.hdb.report.liquidityxbar[`ASTRUSDT;`OKX;2024.07.21;0.005] 


{[S;E;SD;PC]
 result:fn.hdb.report.liquidityxbar[S;E;SD;PC]; 
 result1:fn.hdb.report.liquidityxbar[S;E;SD+1;PC];
 result2:fn.hdb.report.liquidityxbar[S;E;SD+2;PC];
 result3:fn.hdb.report.liquidityxbar[S;E;SD+3;PC];
 result4:fn.hdb.report.liquidityxbar[S;E;SD+4;PC];
 result5:fn.hdb.report.liquidityxbar[S;E;SD+5;PC];
 result6:fn.hdb.report.liquidityxbar[S;E;SD+6;PC];
 result, result1, result2, result3, result4, result5, result6
}[`KYVEUSDT;`GATEIO;2024.07.14;0.01]


// ------------ USING KAIKO AS QUOTE DATA  --------------------

fn.hdb.report.liquidityKAIKOv2: {[S;E;D;PC]
 // symmapp the sym to get exhange sym for orders table

 EXS: symmap.in[S;lower E];
 // get public data and get total volume PC away from midprice.
 A: select by 1 xbar et.second from distinct 0!select et,sym,bask, bbid, ap, av, bp, bv from KAIKOquote where date=D, ex=E, sym=S;
 A: update X: 0.5*(bbid+bask) from A;
 A: update AP: X+(X*PC), BP: X-(X*PC) from A;
 A: update av2: {[V;P;X] sum V where P<=X}'[av;ap;AP], bv2: {[V;P;X] sum V where P>=X}'[bv;bp;BP] from A;
 A: `et xasc select et, sym, AP, BP, av2, bv2 from A;
 // get our orders and their window etc.
 AA: select startts: first sts, endts:  last ts, vol: first vol, price: first price, ecn: first ex, ident: last ident, sym:S, last side by lid from orders where date=D, sym=EXS, status in `open, ex=E; 
  
 PICK: {[AA;E;AP;BP;S;TS]
  DS: select from AA where sym=S, TS within(startts;endts);
  AV: exec sum vol from DS where side=`sell, price<=AP;
  BV: exec sum vol from DS where side=`buy, price>=BP;
  :enlist (`et`sym`dfav`dfbv`orders`lids)!(TS;S;AV;BV;count[DS];exec lid from DS);
 };

 J: {[AA;E;PICK;A] PICK[`startts xasc AA;E;;]'[A[`AP];A[`BP];A[`sym];A[`et]] }[AA;E;PICK; ] peach A;
 
  // generate percentage values on top of the absolute values, calculate exdepth and df depth seperately in case df depth = 0
 D1: update dfaskpc: dfav%av2, dfbidpc: dfbv%bv2 from lj[A;select by et, sym from raze[J]];
 //DD: select from D1 where (dfav>0f)|(dfbv>0f), dfaskpc<100, dfbidpc<100;
 D10: select from D1 where (dfav>0f), dfaskpc<1;
 D20: select from D1 where (dfbv>0f), dfbidpc<1;
 E10: select ecn:E, dfaskmed: med[dfav], askmed: med[av2] by sym from D10;
 E20: select ecn:E, dfbidmed: med[dfbv], bidmed: med[bv2] by sym from D20;
 E30: E10 uj E20;
 select date:D, ecn, sym, dfdepth: (0f^dfbidmed+0f^dfaskmed), exdepth: (bidmed+askmed) from E30
}

fn.hdb.report.liquidityKAIKOv2[`ASTRUSDT;`OKX;2024.08.04;0.02] 



{[S;E;SD;PC]
 result:fn.hdb.report.liquidityKAIKOv2[S;E;SD;PC]; 
 result1:fn.hdb.report.liquidityKAIKOv2[S;E;SD+1;PC];
 result2:fn.hdb.report.liquidityKAIKOv2[S;E;SD+2;PC];
 result3:fn.hdb.report.liquidityKAIKOv2[S;E;SD+3;PC];
 result4:fn.hdb.report.liquidityKAIKOv2[S;E;SD+4;PC];
 result5:fn.hdb.report.liquidityKAIKOv2[S;E;SD+5;PC];
 result6:fn.hdb.report.liquidityKAIKOv2[S;E;SD+6;PC];
 result, result1, result2, result3, result4, result5, result6
}[`MYTHUSDT;`MEXC;2024.09.01;0.02]



// _____________________________________________________________________________________________________________________________
// specifically for ASTRJPY BITBANK, because often >100% with other calcs
dotCCquote: select et, ex, sym, bask, bbid, ap, av, bp, bv from quote where date within (2024.08.11;2024.08.17), sym like "DOT*", ex=`CRYPTOCOM;
dotCCquote: update avcount: count each av from dotCCquote;
dotCCquote: select from dotCCquote where avcount>20f;
dotCCquote: select by 5 xbar et.second from distinct 0!select from dotCCquote;


fn.hdb.report.liquidityxbarv2: {[S;E;D;PC]
 // symmapp the sym to get exhange sym for orders table

 EXS: symmap.in[S;lower E];
 // get public data and get total volume PC away from midprice.
 A: select et,sym,bask, bbid, ap, av, bp, bv from quote where date=D, ex=E, sym=S; 
        // A1: select by 1 xbar et.second from distinct 0!select et,sym,bask, bbid, ap, av, bp, bv from quote where date=D, ex=E, sym=S;   // t=40666
 A: update avcount: count each av from A;
 A: select from A where avcount>20f;
 A: select by 10 xbar et.second from distinct 0!select from A;
 A: update X: 0.5*(bbid+bask) from A;
 A: update AP: X+(X*PC), BP: X-(X*PC) from A;
 A: update av2: {[V;P;X] sum V where P<=X}'[av;ap;AP], bv2: {[V;P;X] sum V where P>=X}'[bv;bp;BP] from A;
 A: `et xasc select et, sym, AP, BP, av2, bv2 from A;
 // get our orders and their window etc.
 AA: select startts: first sts, endts:  last ts, vol: first vol, price: first price, ecn: first ex, sym:S, ident: last ident, last side by lid from orders where date=D, sym=EXS, ex=E; // status in `open

 PICK: {[AA;E;AP;BP;S;TS]
  DS: select from AA where sym=S, TS within(startts;endts);
  AV: exec sum vol from DS where side=`sell, price<=AP;
  BV: exec sum vol from DS where side=`buy, price>=BP;
  :enlist (`et`sym`dfav`dfbv`orders`lids)!(TS;S;AV;BV;count[DS];exec lid from DS);
 };

 J: {[AA;E;PICK;A] PICK[`startts xasc AA;E;;]'[A[`AP];A[`BP];A[`sym];A[`et]] }[AA;E;PICK; ] peach A;

 // generate percentage values on top of the absolute values, calculate exdepth and df depth seperately in case df depth = 0
 D1: update dfaskpc: dfav%av2, dfbidpc: dfbv%bv2 from lj[A;select by et, sym from raze[J]];
 //DD: select from D1 where (dfav>0f)|(dfbv>0f), dfaskpc<100, dfbidpc<100;
 D10: select from D1 where (dfav>0f), dfaskpc<1;
 D20: select from D1 where (dfbv>0f), dfbidpc<1;
 E10: select ecn:E, dfaskmed: med[dfav], askmed: med[av2] by sym from D10;
 E20: select ecn:E, dfbidmed: med[dfbv], bidmed: med[bv2] by sym from D20;
 E30: E10 uj E20;
 select date:D, ecn, sym, dfdepth: (0f^dfbidmed+0f^dfaskmed), exdepth: (bidmed+askmed) from E30
}

fn.hdb.report.liquidityxbarv2[`DOTUSDT;`CRYPTOCOM;2024.09.13;0.02] 


{[S;E;SD;PC]
 result:fn.hdb.report.liquidityxbarv2[S;E;SD;PC]; 
 result1:fn.hdb.report.liquidityxbarv2[S;E;SD+1;PC];
 result2:fn.hdb.report.liquidityxbarv2[S;E;SD+2;PC];
 result3:fn.hdb.report.liquidityxbarv2[S;E;SD+3;PC];
 result4:fn.hdb.report.liquidityxbarv2[S;E;SD+4;PC];
 result5:fn.hdb.report.liquidityxbarv2[S;E;SD+5;PC];
 result6:fn.hdb.report.liquidityxbarv2[S;E;SD+6;PC];
 result, result1, result2, result3, result4, result5, result6
}[`KYVEUSDT;`GATEIO;2024.09.08;0.02] 


//---------------------------------------------------------------------------------------------------------------------------------------------

fn.hdb.report.KYVE: {[S;E;D;PC]
 // symmapp the sym to get exhange sym for orders table

 EXS: symmap.in[S;lower E];
 // get public data and get total volume PC away from midprice.
 A: select by 1 xbar et.second from distinct 0!select et,sym,bask, bbid, ap, av, bp, bv from quote where date=D, ex=E, sym=S;
 A: update X: 0.5*(bbid+bask) from A;
 A: update AP: X+(X*PC), BP: X-(X*PC) from A;
 A: update av2: {[V;P;X] sum V where P<=X}'[av;ap;AP], bv2: {[V;P;X] sum V where P>=X}'[bv;bp;BP] from A;
 A: `et xasc select et, sym, AP, BP, av2, bv2 from A;
 // get our orders and their window etc.
 AA: select startts: first sts, endts:  last ts, vol: first vol, price: first price, ecn: first ex, sym:S, last side by lid from orders where date=D, ident=`kyveCCKYVEUSD, status in `open, ex=E; 

 PICK: {[AA;E;AP;BP;S;TS]
  DS: select from AA where sym=S, TS within(startts;endts);
  AV: exec sum vol from DS where side=`sell, price<=AP;
  BV: exec sum vol from DS where side=`buy, price>=BP;
  :enlist (`et`sym`dfav`dfbv`orders`lids)!(TS;S;AV;BV;count[DS];exec lid from DS);
 };

 J: {[AA;E;PICK;A] PICK[`startts xasc AA;E;;]'[A[`AP];A[`BP];A[`sym];A[`et]] }[AA;E;PICK; ] peach A;

 // generate percentage values on top of the absolute values, calculate exdepth and df depth seperately in case df depth = 0
 D1: update dfaskpc: dfav%av2, dfbidpc: dfbv%bv2 from lj[A;select by et, sym from raze[J]];
 //DD: select from D1 where (dfav>0f)|(dfbv>0f), dfaskpc<100, dfbidpc<100;
 D10: select from D1 where (dfav>0f), dfaskpc<1;
 D20: select from D1 where (dfbv>0f), dfbidpc<1;
 E10: select ecn:E, dfaskmed: med[dfav], askmed: med[av2] by sym from D10;
 E20: select ecn:E, dfbidmed: med[dfbv], bidmed: med[bv2] by sym from D20;
 E30: E10 uj E20;
 select date:D, ecn, sym, dfdepth: (0f^dfbidmed+0f^dfaskmed), exdepth: (bidmed+askmed) from E30
}

fn.hdb.report.KYVE[`KYVEUSD;`CRYPTOCOM;2024.07.27;0.02] 

select avg vol from orders where date=2024.08.18, ident=`kyveCCKYVEUSD, status in `open 

{[S;E;SD;PC]
 result:fn.hdb.report.KYVE[S;E;SD;PC]; 
 result1:fn.hdb.report.KYVE[S;E;SD+1;PC];
 result2:fn.hdb.report.KYVE[S;E;SD+2;PC];
 result3:fn.hdb.report.KYVE[S;E;SD+3;PC];
 result4:fn.hdb.report.KYVE[S;E;SD+4;PC];
 result5:fn.hdb.report.KYVE[S;E;SD+5;PC];
 result6:fn.hdb.report.KYVE[S;E;SD+6;PC];
 result, result1, result2, result3, result4, result5, result6
}[`KYVEUSD;`CRYKPTOCOM;2024.09.08;0.02]


select last uptime1mn by sym, ecn, date from rptliquidity where date within (2024.09.01;2024.09.07)


 AA: select startts: first sts, endts:  last ts, vol: first vol, price: first price, ecn: first ex, sym:S, last side by lid from orders where date=2024.08.10, ident=`dotGATEDOTUSDT, status in `open, ex=`GATEIO;

 
// IF MISSING EX DEPTH DATA, FILL IN BLANKS WITH THIS 

fn.base.depth:{[SD;ED;S;EX;D]
 //Get mother table ready, assuming it's from kaiko it needs no further manipulation
 A: select from quote where date within (SD;ED), sym=S, ex=EX;
 A: update midprice: ((bask+bbid)%2) from A;
 //Select depth level, where 1% is D:0.01
 X1: D;
 //Take only those volumes where the price is within x% range of midprice 
 A: select date, sym, et, midprice,
  filteredbp: @'[bp;vecsbid],
  filteredbv: @'[bv;vecsbid],
  filteredap: @'[ap;vecsask],
  filteredav: @'[av;vecsask]
  from update
        vecsbid: {[a;b;c] :where raze[a] within(b;c)}'[bp;midprice*(1-X1); midprice],
        vecsask: {[a;b;c] :where raze[a] within(b;c)}'[ap;midprice; midprice*(1+X1)]
  from A;
 //Take the sums of bids and asks and then sum them together to get total
 A: update bidDepth: sum each filteredbv, askDepth: sum each filteredav from A;
 A: update totalDepth: bidDepth+askDepth from A;
 select med totalDepth by date, sym from A
}

fn.base.depth[2024.08.18;2024.08.24;`KYVEUSDT;`GATEIO;0.02]



A: select from quote where date=.z.d-30, sym=`ASTRJPY, ex=`BITBANK
A: update avcount: count each av from A;
select count i by avcount from A

fn.base.filter:{[SD;ED;S;EX;D]
 //Get mother table ready, assuming it's from kaiko it needs no further manipulation
 A: select from quote where date within (SD;ED), sym=S, ex=EX;
 A: update avcount: count each av from A;
 A: select from A where avcount>20f;
 A: update midprice: ((bask+bbid)%2) from A;
 //Select depth level, where 1% is D:0.01
 X1: D;
 //Take only those volumes where the price is within x% range of midprice 
 A: select date, sym, et, midprice,
  filteredbp: @'[bp;vecsbid],
  filteredbv: @'[bv;vecsbid],
  filteredap: @'[ap;vecsask],
  filteredav: @'[av;vecsask]
  from update
        vecsbid: {[a;b;c] :where raze[a] within(b;c)}'[bp;midprice*(1-X1); midprice],
        vecsask: {[a;b;c] :where raze[a] within(b;c)}'[ap;midprice; midprice*(1+X1)]
  from A;
 //Take the sums of bids and asks and then sum them together to get total
 A: update bidDepth: sum each filteredbv, askDepth: sum each filteredav from A;
 A: update totalDepth: bidDepth+askDepth from A;
 select avg totalDepth by date, sym from A
}

fn.base.filter[2024.09.08;2024.09.14;`KYVEUSDT;`GATEIO;0.02]


TotalWeeklyReportV2:{[SD;ED;S]
 A: select from goldexecution where date within (SD;ED), sym like S;
 B1: select avgBuyPx:wavg[vol;price], buyVol: sum vol by ecn, ts.date, sym from A where side=`buy;
 B2: select avgSellPx:wavg[vol;price], sellVol: sum vol by ecn, ts.date, sym from A where side=`sell;
 B3: B1 lj B2;
 B3: update buyVol: (0.0^buyVol), sellVol:(0.0^sellVol) from B3;
 B3: update spreadcaptured: (avgSellPx-avgBuyPx) from B3;
 X: select fee: sum ?[`USDT=feeccy;fee;fee*price] by ts.date,ecn,sym from A;
 B: lj [B3;X];
 B: update ex: upper [ecn] from B;
 B: delete ecn from B;
 B: `date xasc `date`ex`sym xcols B;
 syms: exec distinct sym from A; 
 ECNS: upper [exec distinct ecn from A];
 ecns: lower [exec distinct ecn from A];
 C: select from quote where date within (SD;ED), sym in syms, ex in ECNS; 
 C: update spread: (bask-bbid), depth:(bavol+bbvol)%2 from C;
 D:`date xasc select med_spread:med spread, med_depth:med depth by ex, date, sym from C;
 E: B lj D;
 E: update med_spreadpct: (med_spread%avgBuyPx) from E;
 E: update dfVol: (0.0^buyVol) + (0.0^sellVol) from E;
 E: update buyUSD: (avgBuyPx * buyVol) from E;
 E: update sellUSD: (avgSellPx * sellVol) from E; 
 E: update dfvolUSD: (buyUSD+sellUSD) from E;
 E: delete buyVol, sellVol, buyUSD, sellUSD from E;
 F: select vol: sum tv, volusd: sum (pt*tv) by ex, sym, date from select from trade where date within (SD;ED), sym in syms, ex in ECNS;
 G: E lj F;
 G: update mktShare: (dfVol % vol) from G;
 G: 0!G;
 G: `sym`ex`date xasc `date`sym`ex`avgBuyPx`avgSellPx`spreadcaptured`med_spread`med_spreadpct`dfVol`dfvolUSD`vol`volusd`fee`mktShare`med_depth xcols G;
 3!G
}


TotalWeeklyReportV2[2024.08.18;2024.08.24;"SKL*"]
 
 
 
{[]
 A: select from rptdepth where date within (2024.08.25;2024.08.31), sym like "SKL*", pc=0.005;
 A: update dfdepth: dfbidv+dfaskv from A;
 select last dfdepth by date, ecn, sym from A
}[]


select count i by date from orders where date within (2024.09.01;2024.09.07), ident=`nodlMEXCNODLUSDT

select distinct host by ident from orders where date=2024.09.07

kyveCCKYVEUSD
kyveGATEIOKYVEUSDT
