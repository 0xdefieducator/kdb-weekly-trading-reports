# kdb-weekly-trading-reports
kdb+/q script to produce weekly institutional client reports required under the firm's liquidity provision agreements

This repository showcases the kdb+/q code used to produce weekly institutional client reports required under the firm's liquidity provision agreements. The underlying market data lived in the firm's internal historical database and is not included, so the reports cannot be reproduced from this repository alone. The diagram below shows the datasets, their sources, and the scale and resolution of the analysis; a sample report image shows the output for one client. Exchange integrations, third-party data collection scripts, and the market data itself are also outside this repository. In high-frequency trading (HFT), order book feeds can easily contain millions of quotes per pair in a trading day, and this analysis covered hundreds of pairs across multiple exchanges. Processing these large datasets with as-of joins and other statistical calculations is the kind of work [kdb+/q is known for and excels at](https://stackoverflow.com/questions/19950657/is-kdb-fast-solely-due-to-processing-in-memory).


## How the report was built

I wrote the analysis in kdb+/q over the firm's historical database (HDB), using millisecond-timestamped events. For DOT, I matched millions of our orders against a market quote stream roughly ten times larger, identified which orders were live when each quote was recorded, and calculated daily average liquidity supplied. Some runs took half a day. Exchange feeds, third-party Kaiko data, and twice-daily CoinGecko API snapshots were stored in separate HDB tables.

```mermaid
flowchart LR
    subgraph IN[Inputs]
        EX["Exchanges"]
        KA["Kaiko<br/><sub>Third party market data provider</sub>"]
        CG["CoinGecko API"]
    end
    subgraph DB[Historical database]
        Q["quote: tick-by-tick market quotes"]
        O["order: tick-by-tick firm orders"]
        T["trade: market trades"]
        G["goldexecution: firm fills"]
        KQ["Kaiko quote: tick-by-tick"]
        KT["Kaiko trade"]
        C["cgraw: twice-daily snapshots"]
    end
    EX --> Q
    EX --> O
    EX --> T
    EX --> G
    KA --> KQ
    KA --> KT
    CG --> C
    Q --> A1["Aggregate quotes by day, venue + pair"]
    KQ --> A1
    A1 --> MQ["Median spread + depth by price band"]
    Q --> ASOF["As-of join: match each firm order<br/>to the market quote when it was live"]
    O --> ASOF
    ASOF --> FD["Firm depth within 0.5% + 2%"]
    O --> ACTIVE["Reconstruct active order minutes"]
    ACTIVE --> UP["Daily one-minute uptime"]
    T --> A2["Aggregate market trades by day, venue + pair"]
    KT --> A2
    C -.-> A2
    A2 --> MV["Exchange volume"]
    G --> A3["Aggregate firm executions"]
    A3 --> FV["Firm volume, weighted average buy/sell<br/>prices, spread + fees"]
    MQ --> R["Join daily results by date, venue + pair"]
    FD --> R
    UP --> R
    MV --> R
    FV --> R
    R --> W["Weekly institutional client report"]
```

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

[weekly_client_reports.q](weekly_client_reports.q) has three paths for producing the daily figures in a weekly report:

- `KAIKOWeeklyReport` uses Kaiko market quotes and trades as a backup when the firm's market data has gaps.
- `HDBWeeklyReport` uses the firm's exchange quote and trade data.
- `WeeklyReport` combines Kaiko data with the firm's feeds for venues not covered by Kaiko.

Separate liquidity functions compare the firm's live orders with sampled exchange order books to measure firm and market depth within a chosen distance of the midprice. This order-by-order matching is compute intensive, so the depth calculations run separately from the report functions.
