// Example export runner. Load this into an HDB analysis process, not an empty q process.
// It expects quote, trade, goldexecution, and orders in that process, plus the
// Kaiko and symbol-map services on the ports used by the original analysis.
\l weekly_client_reports.q

.weekly.fetch:{[port;query]
  h:hopen port;
  result:.[{x y};(h;query);{[handle;err] hclose handle;'err}[h;]];
  hclose h;
  result
 };

// The HDB path needs only the symbol map. The other paths also need Kaiko data.
.weekly.prepare:{[mode]
  if[mode<>`hdb;
    quotes:.weekly.fetch[7004;"KAIKOquote"];
    trades:.weekly.fetch[7004;"KAIKOtrade"];
    KAIKOquote::quotes;
    KAIKOtrade::trades];
  symmap::.weekly.fetch[14998;"symmap"];
  symmap.init[]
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

.weekly.checkOutputs:{[files]
  occupied:files where not {()~key x} each files;
  if[count occupied;'("output already exists: ",string first occupied)]
 };

// Prefix is a full output path without an extension, e.g. "output/dot_2025-01-18".
// Use an existing directory and a separate prefix for each concurrent writer.
.weekly.run:{[mode;SD;ED;S;prefix]
  if[not any mode~/: `kaiko`hdb`combined;'"unknown report mode"];
  if[not all -14h=type each (SD;ED);'"expected date atoms for SD and ED"];
  if[any null (SD;ED);'"expected non-null dates"];
  if[ED<>SD+6;'"expected a seven-day inclusive date range"];
  files:hsym each `$prefix,/:("_daily.csv";"_depth.csv";"_weekly.csv");
  .weekly.checkOutputs files;
  .weekly.prepare mode;

  daily:0! .weekly.report[mode;SD;ED;S];
  if[0=count daily;'"the report returned no daily rows"];
  markets:select date,ex,sym from daily;
  if[count[markets]<>count distinct markets;'"duplicate date/exchange/symbol rows; review account joins before export"];
  depth:raze .weekly.depthOne[mode;0.02;] each markets;
  if[0=count depth;'"the depth calculation returned no rows"];
  depth:select date,ex:ecn,sym,dfdepth,exdepth from 0!depth;
  depthKey:`date`ex`sym xkey depth;
  if[count[depth]<>count distinct key depthKey;'"duplicate depth rows"];
  enriched:daily lj depthKey;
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

  .weekly.checkOutputs files;
  files[0] 0: csv 0: enriched;
  files[1] 0: csv 0: depth;
  files[2] 0: csv 0: 0!weekly;
  weekly
 };
