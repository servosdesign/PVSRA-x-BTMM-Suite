# BTMM Indicator Suite for TradingView & MT4

![TradingView BTMM modular chart on US Oil M15, December 21-22, 2026](screenshots/tradingview-btmm.png)

*US Oil, 15-minute chart, December 21-22, 2026. The modular BTMM setup shows the Asia range, Brinks sessions, stop hunt zones, EMAs, daily and weekly levels, and an ADR hit.*

## Overview

A personal collection of TradingView and MetaTrader 4 indicators inspired by Steve Mauro's Beat the Market Maker (BTMM) methodology. The primary setup uses independent BTMM modules and a shared chart palette across both platforms.

The suite provides EMA structure, market session ranges, stop hunt zones, daily and weekly price levels, ADR/AWR/AMR projections, pivots, M Levels, psychological levels, and time separators. The repository retains its original PVSRA × BTMM Suite name, with the all-in-one Pine overlay and PVSRA vector coloring available as optional alternatives.

## MT4 Chart Matrices

### OANDA Forex

![OANDA MT4 nine-chart forex matrix](screenshots/mt4-oanda-forex-matrix.png)

### IG Multi-Asset

![IG MT4 nine-chart matrix of indices, metals, oil and Bitcoin](screenshots/mt4-ig-multi-asset-matrix.png)

These screenshots show the actual 15-minute chart layouts on December 22, 2026, using the modular BTMM indicators and updated wick styling.

## Indicators

### TradingView (Pine Script v6)

| Script | Purpose |
| --- | --- |
| [btmm-emas.pine](modules/btmm-emas.pine) | Five configurable EMAs |
| [btmm-day-week-lines.pine](modules/btmm-day-week-lines.pine) | Daily and weekly separators and optional day labels |
| [btmm-horizontal-lines.pine](modules/btmm-horizontal-lines.pine) | Daily open, previous period levels, ADR/AWR/AMR, pivots, M Levels and psychological levels |
| [btmm-session-boxes.pine](modules/btmm-session-boxes.pine) | Market session boxes, range metrics and Asia levels |
| [btmm-session-boxes-stop-hunt.pine](modules/btmm-session-boxes-stop-hunt.pine) | Session boxes with additional stop hunt zones |
| [btmm-tdi.pine](modules/btmm-tdi.pine) | Optional Traders Dynamic Index oscillator |
| [closed-candles-only.pine](modules/closed-candles-only.pine) | Optional overlay displaying confirmed candles only |
| [pvrsa-vector-candles.pine](modules/pvrsa-vector-candles.pine) | Optional volume-based candle coloring |
| [pvrsa-x-btmm-suit.pine](pvrsa-x-btmm-suit.pine) | Optional all-in-one overlay with EMAs, vector candles, sessions, time separators and price levels |

The three primary non-EMA overlays are also available as public open-source TradingView scripts:

- [Session Ranges and Stop Hunt Zones](https://www.tradingview.com/script/4GfQJLUv-Session-Ranges-and-Stop-Hunt-Zones/)
- [Adaptive Range Projections and Key Levels](https://www.tradingview.com/script/mTkcgL2B-Adaptive-Range-Projections-and-Key-Levels/)
- [Trading Day and Week Separators](https://www.tradingview.com/script/ZGIoGCQB-Trading-Day-and-Week-Separators/)

See the [publication descriptions, categories, tags and individual chart previews](publishing/README.md).

### MetaTrader 4 (MQL4)

The MT4 port uses five independent indicators with editable `.mq4` sources and compiled `.ex4` files.

| Indicator | Purpose |
| --- | --- |
| [btmm-chart-candles.mq4](modules/btmm-chart-candles.mq4) | Native candle bodies with custom wick colors and chart styling |
| [btmm-emas.mq4](modules/btmm-emas.mq4) | EMA calculations and background rendering |
| [btmm-day-week-lines.mq4](modules/btmm-day-week-lines.mq4) | Broker-aware day and week separators |
| [btmm-horizontal-lines.mq4](modules/btmm-horizontal-lines.mq4) | Price levels and range projections |
| [btmm-session-boxes-stop-hunt.mq4](modules/btmm-session-boxes-stop-hunt.mq4) | Session boxes, range labels, Asia levels and stop hunt zones |

[btmm-common.mqh](modules/btmm-common.mqh) provides shared timezone conversions, period aggregation, range calculations, and drawing helpers. [BTMM TradingView.tpl](modules/BTMM%20TradingView.tpl) loads the five MT4 indicators together.

The MT4 port mirrors the modular TradingView layout and calculation rules where supported. PVSRA volume classification, TDI and the closed-candle display remain separate TradingView features.

## Core Features

### Market Sessions

Session boxes use configured clock times rather than adding the chart timeframe to the session end. High and low values are calculated from the available chart candles, so ranges may differ on coarser timeframes.

| Session | Local time | Timezone | Default |
| --- | --- | --- | --- |
| Asia | 17:00-01:00 (overnight) | New York | On |
| EU Brinks | 08:00-09:00 | London | On |
| London | 08:00-17:00 | London | Off |
| US Brinks | 09:00-10:00 | New York | On |
| New York | 09:30-13:00 | New York | Off |

- Asia high/low levels and the orange midpoint are dotted by default. In MT4 they extend to the next day's configured Asia opening, rather than the broker's midnight boundary.
- The candle opening at the Asia box's end is included in the range calculation, without extending the timestamp of the box.
- Brinks boxes are hidden when the chart candle is longer than the one-hour session, avoiding oversized boxes on 4h charts.
- Session metrics support pips/ticks, currency and percent, and default to being hidden above 15m.
- Local session clocks account for New York and London daylight-saving changes. Weekend visibility is configurable.

### Stop Hunt Zones

The combined session/stop hunt module draws configurable upper and lower zones beyond the completed Asia range, from the Asia close to the New York opening (with a day-end fallback).

- Auto mode uses 25-50 pips for forex and 10-20% of ADR for other instruments.
- Pips, points, ticks and ADR percentage can also be selected explicitly.
- Optional extended zones, labels and historical sessions; only the most recent set is shown by default.

### Price Levels and Range Projections

- Daily Open (DO), Previous Day High/Low (PDH/PDL), Previous Week High/Low (PWH/PWL), and optional historical daily opens.
- ADR (14 completed days), AWR (4 completed weeks) and AMR (6 completed months), with configurable lengths, optional 50% levels, range metrics and 3× range labels.
- ADR uses the simple average of completed daily True Range, matching the MT4-compatible calculation. By default the projections move inward with today's extremes, freeze on the first range hit, and turn red. Optional Daily Open mode anchors both projections to the open.
- AWR and AMR use average completed high-low ranges and support period-open or running-extreme anchors. The Pine implementations accumulate the current period's extremes from available chart bars without using future highs or lows from an unfinished weekly or monthly candle.
- Classic daily pivots (P, R1-R3, S1-S3) and BTMM M Levels (M0-M5).
- Weekly psychological high/low derived from the Sunday-to-Monday Asia session, with optional historical levels.
- Independent colors, labels, line styles and extension settings. ADR and psychological levels are enabled by default; AWR, AMR, pivots and M Levels are optional.

### Chart Styling

The modular TradingView EMAs and MT4 port share the following default palette:

| EMA | Color | Width |
| --- | --- | --- |
| 5 | `#000000` | 1 |
| 13 | `#F77C80` | 1 |
| 50 | `#B0C4DE` | 2 |
| 200 | `#EAD2FF` | 2 |
| 800 | `#9C9C9C` | 1 |

MT4 candle defaults:

| | Bullish | Bearish |
| --- | --- | --- |
| Body | `#FFFFFF` | `#4A4A4A` |
| Border | `#9C9C9C` | `#4A4A4A` |
| Wick | `#000000` | `#F77C80` |

Native MT4 bodies retain their zoom-dependent widths. Custom wick overlays default to coloring by the previous close; native bodies retain MT4's open/close direction. EMAs, level lines, session boxes and separators are drawn behind the candles by default. Compact one-pixel dashed levels use equal six-pixel strokes with four-pixel gaps. Right-side level labels default to a 7-point font.

### Optional PVSRA and TDI

PVSRA and the original all-in-one overlay are available for alternative chart setups. The main modular BTMM layout uses standard candle styling.

![All-in-one PVSRA BTMM overlay on US Oil M15, December 21-22, 2026](screenshots/tradingview-pvsra-all-in-one.png)

*The same US Oil session with the optional all-in-one suite and vector candle coloring enabled.*

PVSRA compares each candle against the previous ten completed candles:

- High-volume vectors: volume at least 200% of average, or spread × volume at least the previous ten-bar maximum. Green bullish candles and red bearish candles.
- Medium-volume vectors: volume at least 150% of average. Blue bullish candles and violet bearish candles.
- Regular candles: `#999999` bullish and `#4D4D4D` bearish. The standalone candle module uses matching body/border colors and black or pink-red wicks.

Vector coloring is enabled in the standalone module and disabled by default in the all-in-one script.

The optional TDI uses RSI(13), SMA(2) price line, SMA(7) signal line, SMA(34) market base and volatility bands with a 1.6185 deviation multiplier. Extreme-zone flags are oscillator-location indications.

## Broker and Timeframe Handling

The MT4 clock is detected automatically for OANDA and IG. Explicit OANDA, London and fixed UTC-offset modes are available through `ServerClock` and `FixedServerUtcMinutes`.

- **OANDA and OANDA Copy:** forex trading days follow the 17:00 New York rollover.
- **IG:** day and week dividers align with the default Asia opening at 17:00 New York time (normally 22:00 London time; 21:00 during US/UK DST mismatches).
- **IG price levels:** forex periods use the New York rollover. Non-forex markets with short Sunday daily candles combine the Sunday reopening with Monday so PDH/PDL, daily open and ADR do not treat that stub as a full previous day. Bitcoin and Ethereum retain their weekend daily candles. Current-day horizontal levels share the Asia-based visual divider window while price calculations retain their broker-specific boundaries.

| Feature | Timeframe |
| --- | --- |
| EMAs | All timeframes |
| Market session boxes | 1m-4h |
| Day/week dividers | Up to 4h by default |
| Session metric labels | Up to 15m by default |
| Daily open, PDH/PDL, PWH/PWL, ADR, AWR, pivots and M Levels | Intraday |
| AMR | Intraday, 3m and above |
| Psychological levels | 1m, 3m, 5m, 15m, 30m, 1h |

The standard MT4 profile displays only EMAs and normal candle styling on daily and weekly charts. The all-in-one TradingView overlay also hides the intraday price levels and sessions on daily and weekly charts. Optional standalone TradingView overlays have their own display settings.

## Installation

### TradingView

1. Open the desired `.pine` script in TradingView's Pine Editor.
2. Save it and add it to the chart.
3. Use either the all-in-one suite or the independent modules. Select one of the two session box modules to avoid duplicate drawings.

Each module exposes its own settings panel. To match the standard MT4 layout, use EMAs, Day Week Lines, Horizontal Lines and Session Boxes + Stop Hunt, together with the chart's native candle styling.

### MetaTrader 4

1. In MT4, select **File > Open Data Folder**.
2. Install the five compiled `.ex4` indicators in `MQL4/Indicators`.
3. To edit or rebuild them, also install the corresponding `.mq4` sources and `btmm-common.mqh` in that directory, then compile the desired indicator in MetaEditor.
4. Install `BTMM TradingView.tpl` in the data folder's `templates` directory.
5. Refresh the Navigator or restart MT4, then apply the template to a chart. Configure each indicator under its Inputs tab.

Repeat installation for each terminal, including a portable copy. The template contains indicator defaults; broker data, accounts and workspace profiles are managed locally by MT4.

### Existing Local Profiles

The configured MT4 installations include these separate profiles:

- OANDA and OANDA Copy: `Fractional Disparity TradingView M15`, plus variants `2`, `3` and `4`.
- IG: `Fractional Disparity TradingView M15`.

Select them from MT4's Profiles menu. The original Fractional Disparity profiles are preserved. The profile files themselves are stored in the respective terminal data folders.

## Credits

- [Steve Mauro - Beat the Market Maker (BTMM)](https://beatthemarketmaker.com/): session structure, psychological levels, M Levels and market maker cycle methodology.
- PVSRA: volume and price-spread-based candle classification.
- Dean Malone: Traders Dynamic Index.
- Implementations: Pine Script v6 and MQL4.
