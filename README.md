# kdb-weekly-trading-reports
kdb+/q script to produce weekly institutional client reports required under the firm's liquidity provision agreements

This repository showcases the kdb+/q code used to produce weekly institutional client reports required under the firm's liquidity provision agreements. The underlying market data lived in the firm's internal historical database and is not included, so the reports cannot be reproduced from this repository alone. The diagram below shows the datasets, their sources, and the scale and resolution of the analysis; a sample report image shows the output for one client. Exchange integrations, third-party data collection scripts, and the market data itself are also outside this repository. In high-frequency trading (HFT), order book feeds can easily contain millions of quotes per pair in a trading day, and this analysis covered hundreds of pairs across multiple exchanges. Processing these large datasets with as-of joins and other statistical calculations is the kind of work [kdb+/q is known for and excels at](https://stackoverflow.com/questions/19950657/is-kdb-fast-solely-due-to-processing-in-memory).


## How the report was built

I wrote the analysis in kdb+/q over the firm's historical database (HDB), using millisecond-timestamped events. For each client (= crypto protocol), I would create a weekly report which involved matching millions of our orders against a market quote stream roughly ten times larger, identified which orders were live when each quote was recorded, and calculated daily average liquidity supplied. Some runs took half a day. Exchange feeds, third-party Kaiko data, and twice-daily CoinGecko API snapshots were stored in separate HDB tables.

[![Report data flow from inputs through the historical database to weekly client reports](charts/report-data-flow.png)](charts/report-data-flow.png)

[Mermaid diagram source](charts/report-data-flow.mmd)

## Example Institutional Client Report 

**Example:** This is what the endresult shows for a typical institutional client's weekly report: 

[![DOT weekly report excerpt showing firm and exchange depth across venues](charts/dot-weekly-report-excerpt.png)](charts/dot-weekly-report-excerpt.png)

Polkadot (DOT) report has seven daily rows for each symbol and exchange pair. Columns, from left to right:

| Column | Meaning |
| --- | --- |
| Date | Trading day. |
| Sym | Trading pair, such as DOT/USDT. |
| Wavg Buy Px | Firm's volume weighted average buy price. |
| Wavg Sell Px | Firm's volume weighted average sell price. |
| Spread | Weighted average sell price minus weighted average buy price. |
| Med. Bid-Ask Spread | Median difference between the market's best ask and best bid. |
| Med. Bid-Ask Spread (%) | Median bid-ask spread as a percentage of price. |
| Tot. Volume (DOT) | Total exchange volume in the base currency, DOT. |
| Tot. Volume (USDT) | Total exchange volume in the quote currency, USDT. |
| Trading Fees (USDT) | Fees paid or earned by the firm, in USDT. |
| 0.5% Med. Depth (DOT) | Median total market volume available within 0.5% of the current price, in DOT. |
| Uptime 1mn (%) | Percentage of one-minute intervals in which the firm's orders were live in the market. |
| DF Med. Volume 2% Depth (DOT) | Median firm volume available within 2% of the current price, combining bid and ask sides. |
| EX Total Med. Vol. 2% Depth (DOT) | Median total exchange volume available within 2% of the current price, combining bid and ask sides. |
| DF 2% Relative Depth (%) | Firm's median 2% depth divided by the exchange's median 2% depth. |

Across the week, the firm's 2% relative depth averaged 5.28% across the board.


## Code

[weekly_client_reports.q](weekly_client_reports.q) has three paths for producing the daily figures in a weekly report:

- `KAIKOWeeklyReport` uses Kaiko market quotes and trades as a backup when the firm's market data has gaps.
- `HDBWeeklyReport` uses the firm's exchange quote and trade data.
- `WeeklyReport` combines Kaiko data with the firm's feeds for venues not covered by Kaiko.

Separate liquidity functions compare the firm's live orders with sampled exchange order books to measure firm and market depth within a chosen distance of the midprice. This order-by-order matching is compute intensive, so the depth calculations run separately from the report functions.

## Example CSV runner

[weekly_report_runner.q](weekly_report_runner.q) shows how to turn the existing report and depth functions into files for a spreadsheet. It is meant to be loaded **inside an HDB analysis process** that has `quote`, `trade`, `goldexecution`, and `orders`. The runner loads the Kaiko tables from port 7004 when needed and the symbol map from port 14998, as the original interactive script did. Those ports and tables are examples of the original private setup, not a self-contained public database.

| Runner mode | Daily report function | 2% depth function |
| --- | --- | --- |
| `kaiko` | `KAIKOWeeklyReport` | `liquidityKAIKO` for each daily market row |
| `hdb` | `HDBWeeklyReport` | `liquidity` for each daily market row |
| `combined` | `WeeklyReport` | `liquidity` for Gate.io, Bitbank, and Bybit; `liquidityKAIKO` for other venues |

For example, in a q session attached to that analysis process, with an `output` directory already created on **that machine**:

```q
\l weekly_report_runner.q
.weekly.run[`combined;2025.01.12;2025.01.18;"DOT*";"output/dot_2025-01-18_combined"]
```

This writes `*_daily.csv` (daily report rows joined to daily depth), `*_depth.csv` (the depth calculation alone), and `*_weekly.csv` (one summary row per symbol and exchange). Each calculation runs once for the selected week. The weekly file sums volume and fees, averages the daily median and depth figures, and divides average firm depth by average exchange depth for the relative-depth ratio. It also calculates market share from weekly volumes. `days` and `depthDays` show how many daily rows supplied each summary. The runner checks for duplicate day/exchange/symbol rows and refuses to overwrite existing files.

The output files are saved on the q process's machine; qStudio displays the returned weekly table but is not needed to copy the data. A Linux scheduler such as cron could later call `.weekly.run` through that analysis process after the week's data arrives. The connection details and schedule depend on the private HDB deployment. [KX documents script loading](https://code.kx.com/q/learn/basics/use-scripts/) and [CSV output](https://code.kx.com/q/learn/tour/csvs/). CSVs open in Excel or can be imported into Google Sheets; automatic upload to a Google Sheet would be a separate step.

The source shown here does not include the uptime calculation used in the pictured client workbook. The example runner therefore exports the report metrics and 2% depth, not a full reproduction of that workbook. No private market data or generated CSV is committed to this repository.
