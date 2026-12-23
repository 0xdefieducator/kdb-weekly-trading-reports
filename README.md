# kdb-weekly-trading-reports
kdb+/q script to produce weekly institutional client reports required under the firm's liquidity provision agreements

This repository showcases the kdb+/q code used to produce weekly institutional client reports required under the firm's liquidity provision agreements. The underlying market data lived in the firm's internal historical database and is not included, so the reports cannot be reproduced from this repository alone. The diagram below shows the datasets, their sources, and the scale and resolution of the analysis; a sample report image shows the output for one client. Exchange integrations, third-party data collection scripts, and the market data itself are also outside this repository. In high-frequency trading (HFT), order book feeds can easily contain millions of quotes per pair in a trading day, and this analysis covered hundreds of pairs across multiple exchanges. Processing these large datasets with as-of joins and other statistical calculations is the kind of work [kdb+/q is known for and excels at](https://stackoverflow.com/questions/19950657/is-kdb-fast-solely-due-to-processing-in-memory).


## How the report was built

I wrote the analysis in kdb+/q over the firm's historical database (HDB), using millisecond-timestamped events. For DOT, I matched millions of our orders against a market quote stream roughly ten times larger, identified which orders were live when each quote was recorded, and calculated daily average liquidity supplied. Some runs took half a day. Exchange feeds, third-party Kaiko data, and twice-daily CoinGecko API snapshots were stored in separate HDB tables.

[![Data flow from exchange and provider inputs through HDB calculations to the weekly client report](charts/report-data-flow.png)](charts/report-data-flow.png)

Uptime is the share of the day's minutes when the firm's orders were live in the market. The dashed `cgraw` path marks a possible volume fallback when trade data was missing.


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

[weekly_client_reports.q](weekly_client_reports.q) is a verbatim copy of the original analysis. It builds Kaiko, HDB, and combined reports, then compares the firm's live orders with exchange order books to measure quoted depth. The underlying tick-level HDB is a firm asset and is not included here.
