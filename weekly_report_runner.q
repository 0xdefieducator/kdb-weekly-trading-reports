// Example export runner. Load this into an HDB analysis process, not an empty q process.
// It expects quote, trade, goldexecution, and orders in that process, plus the
// Kaiko and symbol-map services on the ports used by the original analysis.
\l weekly_client_reports.q

// The HDB path needs only the symbol map. The other paths also need Kaiko data.
.weekly.prepare:{[mode]
  if[mode<>`hdb;
    h:hopen 7004;
    KAIKOquote::h "KAIKOquote";
    KAIKOtrade::h "KAIKOtrade";
    hclose h];
  h:hopen 14998;
  symmap::h "symmap";
  symmap.init[];
  hclose h;
 };

// These are the three report paths in weekly_client_reports.q.
.weekly.report:{[mode;SD;ED;S]
  $[mode=`kaiko;KAIKOWeeklyReport[SD;ED;S];
    mode=`hdb;HDBWeeklyReport[SD;ED;S];
    mode=`combined;WeeklyReport[SD;ED;S];
    '"mode must be kaiko, hdb, or combined"]
 };

// Match each daily market row with the appropriate 2% depth calculation.
// The combined report uses the HDB path for its explicitly appended venues.
.weekly.depthOne:{[mode;PC;r]
  S:r`sym; E:r`ex; D:r`date;
  $[(mode=`hdb)|((mode=`combined)&(E in `GATEIO`BITBANK`BYBIT));
    fn.hdb.report.liquidity[S;E;D;PC];
    fn.hdb.report.liquidityKAIKO[S;E;D;PC]]
 };

// Prefix is a full output path without an extension, e.g. "output/dot_2025-01-18".
// The directory must already exist. Existing files are never overwritten.
.weekly.run:{[mode;SD;ED;S;prefix]
  if[not mode in `kaiko`hdb`combined;'"unknown report mode"];
  if[ED<>SD+6;'"expected a seven-day inclusive date range"];
  .weekly.prepare mode;

  daily:0! .weekly.report[mode;SD;ED;S];
  if[0=count daily;'"the report returned no daily rows"];
  duplicates:select n:count date by date,ex,sym from daily;
  if[any duplicates`n>1;'"duplicate date/exchange/symbol rows; review account joins before export"];

  markets:select distinct date,ex,sym from daily;
  depth:raze .weekly.depthOne[mode;0.02;] each markets;
  if[0=count depth;'"the depth calculation returned no rows"];
  depth:select date,ex:ecn,sym,dfdepth,exdepth from 0!depth;
  depthDuplicates:select n:count date by date,ex,sym from depth;
  if[any depthDuplicates`n>1;'"duplicate depth rows"];

  dailyKey:`date`ex`sym xkey daily;
  depthKey:`date`ex`sym xkey depth;
  enriched:0! dailyKey lj depthKey;
  enriched:update relativeDepth:?[exdepth=0;0n;dfdepth%exdepth] from enriched;

  // Volumes and fees are summed. Daily medians and depth figures are averaged.
  // Ratios are calculated from the weekly quantities, not averaged by day.
  weekly:select days:count distinct date,depthDays:sum not null dfdepth,
    dfVol:sum dfVol,dfVolUSD:sum dfVolUSD,
    exVol:sum exVol,exVolUSD:sum exVolUSD,fee:sum fee,
    med_spread:avg med_spread,med_spreadpct:avg med_spreadpct,
    med_depth:avg med_depth,dfdepth:avg dfdepth,exdepth:avg exdepth
    by ex,sym from enriched;
  weekly:update weekStart:SD,weekEnd:ED,
    mktShare:?[exVol=0;0n;dfVol%exVol],
    relativeDepth:?[exdepth=0;0n;dfdepth%exdepth] from weekly;

  dailyFile:hsym (`$ (prefix,"_daily.csv"));
  depthFile:hsym (`$ (prefix,"_depth.csv"));
  weeklyFile:hsym (`$ (prefix,"_weekly.csv"));
  if[0<count key dailyFile;'"daily CSV already exists"];
  if[0<count key depthFile;'"depth CSV already exists"];
  if[0<count key weeklyFile;'"weekly CSV already exists"];
  dailyFile 0: csv 0: enriched;
  depthFile 0: csv 0: depth;
  weeklyFile 0: csv 0: 0!weekly;
  weekly
 };
