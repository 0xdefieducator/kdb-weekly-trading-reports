// ####################################################################################################
// WEEKLY REPORT (KAIKO, HDB AND COMBINED)
// ####################################################################################################


// these steps open a port to a different HDB, import the kaiko third party market data onto the same internal HDB server
H: hopen 7004;
KAIKOquote: H "KAIKOquote";
KAIKOtrade: H "KAIKOtrade";
hclose H;
KAIKOtrade:(); .Q.gc[]

H: hopen 25001;
kaikoquote1: H "quote";
kaikotrade6: H "trade";
hclose H;
KAIKOquote: KAIKOquote, kaikoquote1;
KAIKOquote: KAIKOquote, kaikoquote1, kaikoquote2, kaikoquote3, kaikoquote4, kaikoquote5, kaikoquote6;
KAIKOtrade: KAIKOtrade, kaikotrade1, kaikotrade2, kaikotrade3, kaikotrade4, kaikotrade5, kaikotrade6;
KAIKOquote: `date xasc select from KAIKOquote;
KAIKOtrade: `date xasc select from KAIKOtrade;


// this is a the function to create a report based on kaiko data. Kaiko is there as a back-up in case there were any outages with the firms trading and logging systems that week.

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
incLIST: enlist[`main;`client1subaccount1;`client1subaccount2;`client1subaccount3;client2subaccount1;`client2subaccount2;`client2subaccount3];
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

KAIKOWeeklyReport[2024.08.04;2024.08.10;"UNI*"]


 
// ####################################################################################################
// ####################################################################################################

// if there were no outages in the week, then we use the internal HDB system to create the report.

HDBWeeklyReport:{[SD;ED;S]
//GATE TRADE
 F: select exVol: sum tv, exVolUSD: sum (pt*tv), avgPx: avg pt by ex, sym, date from trade where date within (SD;ED), sym like S; //, (ex=`GATEIO)|(ex=`BITBANK);
//GATE QUOTE
 G: select from quote where date within (SD;ED), sym like S; //, (ex=`GATEIO)|(ex=`BITBANK);
 G: update spread: (bask-bbid), depth:(bavol+bbvol)%2 from G;
 G1: select med_spread:med spread, med_depth:med depth by ex, sym, date from G;
 H: F lj G1;
 //GATE GOLDEX
 //incLIST: enlist[`main;`client1subaccount1;`client1subaccount2;`client1subaccount3;client2subaccount1;`client2subaccount2;`client2subaccount3];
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

HDBWeeklyReport[2024.09.08;2024.09.14;"AVAX*"] 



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
//incLIST: enlist[`main;`client1subaccount1;`client1subaccount2;`client1subaccount3;client2subaccount1;`client2subaccount2;`client2subaccount3];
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
//Combining Kaiko report + Gate.io report, because kaiko doesn't provide gate.io exchange data.
E1, M
}

WeeklyReport[2024.09.08;2024.09.14;"XRP*"]


/##################################################################################################
// Median Relative Depth Function - using HDB OR KAIKO
//##################################################################################################

// the following code shows how to calculate the relative depth. This is the compute intensive part of the calculation best run separately as it can timeout. 
// fn.hdb.report.liquidity[<symbol>;<ecn>;<date>;<percentage from mid>]

// make sure there is a symbol-map on the process
H: hopen 14998;
symmap: H "symmap";
symmap.init[];
hclose H;

// needs an orders table and a quote table to work properly. quote table can be the firms or Kaiko's.
// get orders table to a Kaiko date process:
H: hopen 25001;
kaikoquote: H "(select from quote)";
orders: H ({[D;S;E] select from orders where date within (D;D+7), sym like S, ex=E};2024.01.08;"BTC*";`CRYPTOCOM)
hclose H


// ------------ USING KAIKO AS QUOTE DATA  --------------------
// the following example is using orderbook data from the Kaiko

fn.hdb.report.liquidityKAIKO: {[S;E;D;PC]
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

fn.hdb.report.liquidityKAIKO[`ETHUSD;`KRAKEN;2024.08.04;0.02] 

// if you want to run a whole week at once, this can be run instead:
{[S;E;SD;PC]
 result:fn.hdb.report.liquidityKAIKO[S;E;SD;PC]; 
 result1:fn.hdb.report.liquidityKAIKO[S;E;SD+1;PC];
 result2:fn.hdb.report.liquidityKAIKO[S;E;SD+2;PC];
 result3:fn.hdb.report.liquidityKAIKO[S;E;SD+3;PC];
 result4:fn.hdb.report.liquidityKAIKO[S;E;SD+4;PC];
 result5:fn.hdb.report.liquidityKAIKO[S;E;SD+5;PC];
 result6:fn.hdb.report.liquidityKAIKO[S;E;SD+6;PC];
 result, result1, result2, result3, result4, result5, result6
}[`ETHUSD;`COINBASE;2024.09.01;0.02]


// ------------ USING HDB AS QUOTE DATA  --------------------
// the following example is using orderbook data from the firms internal HDB


fn.hdb.report.liquidity: {[S;E;D;PC]
 // symmapp the sym to get exhange sym for orders table
 // S: symbol, E: Exchange, D: Date, PC: Percent 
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
fn.hdb.report.liquidity[`BTCUSDT;`BYBIT;2024.09.13;0.02] 

// if you want to run a whole week at once, this can be run instead:
{[S;E;SD;PC]
 result:fn.hdb.report.liquidity[S;E;SD;PC]; 
 result1:fn.hdb.report.liquidity[S;E;SD+1;PC];
 result2:fn.hdb.report.liquidity[S;E;SD+2;PC];
 result3:fn.hdb.report.liquidity[S;E;SD+3;PC];
 result4:fn.hdb.report.liquidity[S;E;SD+4;PC];
 result5:fn.hdb.report.liquidity[S;E;SD+5;PC];
 result6:fn.hdb.report.liquidity[S;E;SD+6;PC];
 result, result1, result2, result3, result4, result5, result6
}[`BTCUSDT;`BINANCE;2024.09.08;0.02] 


//---------------------------------------------------------------------------------------------------------------------------------------------
// fin
