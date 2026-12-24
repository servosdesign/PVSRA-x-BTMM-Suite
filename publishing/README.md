# TradingView Publications

The three actively used BTMM overlays were published publicly as open-source scripts on December 23, 2026. Each description file preserves TradingView's native formatting tags, and each preview is a native-resolution 1816 x 876 chart capture.

| Source | TradingView publication | Description | Preview |
| --- | --- | --- | --- |
| [Session boxes + stop hunt](../modules/btmm-session-boxes-stop-hunt.pine) | [Session Ranges and Stop Hunt Zones](https://www.tradingview.com/script/4GfQJLUv-Session-Ranges-and-Stop-Hunt-Zones/) | [Description](session-ranges-and-stop-hunt-zones.txt) | [SPX, 15m](previews/session-ranges-and-stop-hunt-zones.png) |
| [Horizontal lines](../modules/btmm-horizontal-lines.pine) | [Adaptive Range Projections and Key Levels](https://www.tradingview.com/script/mTkcgL2B-Adaptive-Range-Projections-and-Key-Levels/) | [Description](adaptive-range-projections-and-key-levels.txt) | [EURUSD, 15m](previews/adaptive-range-projections-and-key-levels.png) |
| [Day/week lines](../modules/btmm-day-week-lines.pine) | [Trading Day and Week Separators](https://www.tradingview.com/script/ZGIoGCQB-Trading-Day-and-Week-Separators/) | [Description](trading-day-and-week-separators.txt) | [EURUSD, 1h](previews/trading-day-and-week-separators.png) |

## Publication Metadata

| Indicator | Categories | Tags |
| --- | --- | --- |
| Session ranges | Volatility, Pivot Points and Levels, Educational | sessions, asian-range, stop-hunt, intraday, volatility |
| Adaptive ranges | Multi-timeframe, Pivot Points and Levels, Volatility | adr, awr, amr, previous-high-low, psychological-levels, pivot-points |
| Day/week separators | Educational, Multi-timeframe, Pine Script Utilities | day-separators, week-separators, trading-days, session-time, intraday |

## Review Notes

- Intended visibility: Open-source. Confirm the applicable source-code license and rights to any reused material before submission. The titles are descriptive rather than promotional; attribution is kept in the descriptions where relevant.
- Preview with a standard candlestick chart showing only the indicator being submitted. Retain its status line and exclude unrelated drawings and private scripts. The separator preview uses an hourly chart to show multiple weekly transitions.
- The session module is the strongest standalone candidate. The horizontal module has a distinct stateful range calculation. The separator is a simpler convenience tool and may still face originality review. Do not claim originality of standard indicators or mathematical formulas.
- The three standalone sources compiled, saved, rendered on separate preview charts, and were published successfully under the titles above. The original daily-use indicators were kept separate from the publication copies.
- The corrected horizontal module rendered with its default ADR and previous-period references. A detailed replay check of the optional moving weekly/monthly projections across period boundaries remains useful. The same correction is included in the optional all-in-one source, which is not part of this publication set.
- Historical session boxes and current-day projections have retrospective drawing placement. Their descriptions disclose this behavior. A review must distinguish drawing timestamps from when the information becomes available.
- No EMA, standalone TDI, vector candle, plain session-box duplicate, or all-in-one publication is part of this set.
- The author explicitly authorized these three public submissions. Future publications or updates should be authorized separately.

The descriptions are prepared against the official [Script Publishing Rules](https://www.tradingview.com/support/solutions/43000590599-script-publishing-rules/) and [publishing guide](https://www.tradingview.com/pine-script-docs/writing/publishing/). They reduce avoidable moderation risks but cannot guarantee approval.
