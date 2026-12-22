#property strict
#property indicator_chart_window
#property indicator_buffers 8

input color BullBody=C'255,255,255';
input color BearBody=C'74,74,74';
input color BullBorder=C'156,156,156';
input color BearBorder=C'74,74,74';
input color BullWick=clrBlack;
input color BearWick=C'247,124,128';
input bool ColorByPreviousClose=true;
input bool ShowBody=true;
input bool ShowBorders=true;
input bool ShowWicks=true;
input bool ApplyChartAppearance=true;
input color ChartBackground=clrWhite;
input color ChartText=C'178,181,190';
input bool ShowGrid=false;
input bool UseNativeBodies=true;

double wickBear[],wickBull[],borderBear[],borderBull[],bodyBear[],bodyBull[],dojiBear[],dojiBull[];
color oldBull,oldBear,oldUp,oldDown,oldBackground,oldForeground,oldLine;
long oldGrid,oldMode,oldForegroundFlag,oldPeriodSeparators;
bool initialized=false;
int bodyWidth=0;
double pricePerPixel=0;
int lastFirstVisible=-1,lastVisibleCount=-1;
bool refreshing=false;

bool NativeBodies()
{
   return UseNativeBodies && ShowBody && ShowBorders && ShowWicks;
}

void BindBuffer(int index,double &buffer[])
{
   SetIndexBuffer(index,buffer);
   ArraySetAsSeries(buffer,true);
   SetIndexEmptyValue(index,EMPTY_VALUE);
   SetIndexLabel(index,NULL);
}

void ConfigureChartCandles()
{
   ChartSetInteger(0,CHART_FOREGROUND,false);
   if(NativeBodies())
   {
      ChartSetInteger(0,CHART_MODE,CHART_CANDLES);
      ChartSetInteger(0,CHART_COLOR_CANDLE_BULL,BullBody);
      ChartSetInteger(0,CHART_COLOR_CANDLE_BEAR,BearBody);
      ChartSetInteger(0,CHART_COLOR_CHART_UP,BullBorder);
      ChartSetInteger(0,CHART_COLOR_CHART_DOWN,BearBorder);
      ChartSetInteger(0,CHART_COLOR_CHART_LINE,BullBorder);
   }
   else
   {
      ChartSetInteger(0,CHART_MODE,CHART_LINE);
      ChartSetInteger(0,CHART_COLOR_CANDLE_BULL,clrNONE);
      ChartSetInteger(0,CHART_COLOR_CANDLE_BEAR,clrNONE);
      ChartSetInteger(0,CHART_COLOR_CHART_UP,clrNONE);
      ChartSetInteger(0,CHART_COLOR_CHART_DOWN,clrNONE);
      ChartSetInteger(0,CHART_COLOR_CHART_LINE,clrNONE);
   }
}

bool UpdateGeometry()
{
   long height=ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   double pixel=height>0?(ChartGetDouble(0,CHART_PRICE_MAX)-ChartGetDouble(0,CHART_PRICE_MIN))/height:0;
   bool pixelChanged=MathAbs(pixel-pricePerPixel)>MathMax(_Point*0.0001,pricePerPixel*0.005);
   if(NativeBodies())
   {
      bool changed=bodyWidth==0 || pixelChanged;
      if(bodyWidth==0)
      {
         bodyWidth=1;
         SetIndexStyle(0,DRAW_HISTOGRAM,STYLE_SOLID,1,BearWick);
         SetIndexStyle(1,DRAW_HISTOGRAM,STYLE_SOLID,1,BullWick);
         SetIndexStyle(2,DRAW_HISTOGRAM,STYLE_SOLID,1,BearWick);
         SetIndexStyle(3,DRAW_HISTOGRAM,STYLE_SOLID,1,BullWick);
         for(int i=4;i<8;i++) SetIndexStyle(i,DRAW_NONE);
      }
      if(changed) pricePerPixel=MathMax(0,pixel);
      return changed;
   }
   int zoom=(int)ChartGetInteger(0,CHART_SCALE);
   int widths[6]={1,1,3,5,5,5};
   int width=widths[MathMax(0,MathMin(5,zoom))];
   bool changed=width!=bodyWidth || pixelChanged;
   if(width!=bodyWidth)
   {
      bodyWidth=width;
      SetIndexStyle(0,ShowWicks?DRAW_HISTOGRAM:DRAW_NONE,STYLE_SOLID,1,BearWick);
      SetIndexStyle(1,ShowWicks?DRAW_HISTOGRAM:DRAW_NONE,STYLE_SOLID,1,BullWick);
      SetIndexStyle(2,ShowBorders?DRAW_HISTOGRAM:DRAW_NONE,STYLE_SOLID,width,BearBorder);
      SetIndexStyle(3,ShowBorders?DRAW_HISTOGRAM:DRAW_NONE,STYLE_SOLID,width,BullBorder);
      int innerWidth=ShowBorders?MathMax(1,width-2):width;
      bool fill=(ShowBody || ShowBorders) && (!ShowBorders || width>2);
      color background=(color)ChartGetInteger(0,CHART_COLOR_BACKGROUND);
      SetIndexStyle(4,fill?DRAW_HISTOGRAM:DRAW_NONE,STYLE_SOLID,innerWidth,ShowBody?BearBody:background);
      SetIndexStyle(5,fill?DRAW_HISTOGRAM:DRAW_NONE,STYLE_SOLID,innerWidth,ShowBody?BullBody:background);
      SetIndexStyle(6,ShowBody || ShowBorders?DRAW_HISTOGRAM:DRAW_NONE,STYLE_SOLID,width,ShowBorders?BearBorder:BearBody);
      SetIndexStyle(7,ShowBody || ShowBorders?DRAW_HISTOGRAM:DRAW_NONE,STYLE_SOLID,width,ShowBorders?BullBorder:BullBody);
   }
   if(changed) pricePerPixel=MathMax(0,pixel);
   return changed;
}

int OnInit()
{
   IndicatorShortName("BTMM Chart Candles");
   IndicatorDigits(_Digits);
   // Remove the bitmap left by the previous renderer, including saved charts.
   ObjectDelete(0,"BTMM.Candles.Canvas");
   oldBull=(color)ChartGetInteger(0,CHART_COLOR_CANDLE_BULL);
   oldBear=(color)ChartGetInteger(0,CHART_COLOR_CANDLE_BEAR);
   oldUp=(color)ChartGetInteger(0,CHART_COLOR_CHART_UP);
   oldDown=(color)ChartGetInteger(0,CHART_COLOR_CHART_DOWN);
   oldBackground=(color)ChartGetInteger(0,CHART_COLOR_BACKGROUND);
   oldForeground=(color)ChartGetInteger(0,CHART_COLOR_FOREGROUND);
   oldLine=(color)ChartGetInteger(0,CHART_COLOR_CHART_LINE);
   oldGrid=ChartGetInteger(0,CHART_SHOW_GRID);
   oldMode=ChartGetInteger(0,CHART_MODE);
   oldForegroundFlag=ChartGetInteger(0,CHART_FOREGROUND);
   oldPeriodSeparators=ChartGetInteger(0,CHART_SHOW_PERIOD_SEP);
   if(oldBull==clrNONE) oldBull=BullBody;
   if(oldBear==clrNONE) oldBear=BearBody;
   if(oldUp==clrNONE) oldUp=BullBorder;
   if(oldDown==clrNONE) oldDown=BearBorder;
   if(oldLine==clrNONE) oldLine=BullWick;
   if(ApplyChartAppearance)
   {
      ChartSetInteger(0,CHART_COLOR_BACKGROUND,ChartBackground);
      ChartSetInteger(0,CHART_COLOR_FOREGROUND,ChartText);
      ChartSetInteger(0,CHART_SHOW_GRID,ShowGrid);
      ChartSetInteger(0,CHART_SHOW_PERIOD_SEP,false);
   }
   BindBuffer(0,wickBear);BindBuffer(1,wickBull);
   BindBuffer(2,borderBear);BindBuffer(3,borderBull);
   BindBuffer(4,bodyBear);BindBuffer(5,bodyBull);
   BindBuffer(6,dojiBear);BindBuffer(7,dojiBull);
   ConfigureChartCandles();
   bodyWidth=0;pricePerPixel=0;lastFirstVisible=-1;lastVisibleCount=-1;
   UpdateGeometry();
   initialized=true;
   ChartRedraw();
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   if(!initialized) return;
   ChartSetInteger(0,CHART_COLOR_CANDLE_BULL,oldBull);
   ChartSetInteger(0,CHART_COLOR_CANDLE_BEAR,oldBear);
   ChartSetInteger(0,CHART_COLOR_CHART_UP,oldUp);
   ChartSetInteger(0,CHART_COLOR_CHART_DOWN,oldDown);
   ChartSetInteger(0,CHART_COLOR_CHART_LINE,oldLine);
   ChartSetInteger(0,CHART_COLOR_BACKGROUND,oldBackground);
   ChartSetInteger(0,CHART_COLOR_FOREGROUND,oldForeground);
   ChartSetInteger(0,CHART_SHOW_GRID,oldGrid);
   ChartSetInteger(0,CHART_MODE,oldMode);
   ChartSetInteger(0,CHART_FOREGROUND,oldForegroundFlag);
   ChartSetInteger(0,CHART_SHOW_PERIOD_SEP,oldPeriodSeparators);
   ChartRedraw();
}

// MT4 floating histograms connect two price buffers at each candle's time.
// The higher endpoint selects the color of the pair.
void SetPair(double &bear[],double &bull[],int shift,double top,double bottom,bool rising)
{
   bear[shift]=rising?bottom:top;
   bull[shift]=rising?top:bottom;
}

void DrawBar(int shift,double openPrice,double highPrice,double lowPrice,double closePrice,double previousClose)
{
   bool rising=closePrice>=(ColorByPreviousClose?previousClose:openPrice);
   double top=MathMax(openPrice,closePrice),bottom=MathMin(openPrice,closePrice);
   if(NativeBodies())
   {
      // Keep the native body border visible. MT4 rounds histogram endpoints
      // to pixels, so leave a one-pixel guard at each open/close edge.
      wickBear[shift]=EMPTY_VALUE;wickBull[shift]=EMPTY_VALUE;
      borderBear[shift]=EMPTY_VALUE;borderBull[shift]=EMPTY_VALUE;
      double guard=pricePerPixel;
      if(top-bottom<pricePerPixel) guard=2*pricePerPixel;
      if(guard>0 && highPrice>top+guard) SetPair(wickBear,wickBull,shift,highPrice,top+guard,rising);
      if(guard>0 && lowPrice<bottom-guard) SetPair(borderBear,borderBull,shift,bottom-guard,lowPrice,rising);
      bodyBear[shift]=EMPTY_VALUE;bodyBull[shift]=EMPTY_VALUE;
      dojiBear[shift]=EMPTY_VALUE;dojiBull[shift]=EMPTY_VALUE;
      return;
   }
   double inset=ShowBorders?pricePerPixel:0;
   SetPair(wickBear,wickBull,shift,highPrice,lowPrice,rising);
   SetPair(borderBear,borderBull,shift,top,bottom,rising);
   bodyBear[shift]=EMPTY_VALUE;bodyBull[shift]=EMPTY_VALUE;
   dojiBear[shift]=EMPTY_VALUE;dojiBull[shift]=EMPTY_VALUE;
   if(top-bottom>2*inset)
      SetPair(bodyBear,bodyBull,shift,top-inset,bottom+inset,rising);
   if(top==bottom)
      SetPair(dojiBear,dojiBull,shift,top,top-MathMax(pricePerPixel*0.5,_Point*0.01),rising);
}

bool RefreshVisibleBars(bool geometryChanged)
{
   int first=(int)ChartGetInteger(0,CHART_FIRST_VISIBLE_BAR);
   int visible=(int)ChartGetInteger(0,CHART_VISIBLE_BARS);
   if(!geometryChanged && first==lastFirstVisible && visible==lastVisibleCount) return false;
   lastFirstVisible=first;lastVisibleCount=visible;
   int count=MathMin(ArraySize(bodyBear),Bars);
   int oldest=MathMin(count-1,first+2);
   int newest=MathMax(0,first-visible-4);
   for(int i=oldest;i>=newest;i--)
      DrawBar(i,Open[i],High[i],Low[i],Close[i],i+1<Bars?Close[i+1]:Open[i]);
   return true;
}

bool UpdateNativeWickColors()
{
   if(!NativeBodies()) return false;
   if(ChartGetInteger(0,CHART_FOREGROUND)!=0)
   {
      ChartSetInteger(0,CHART_FOREGROUND,false);
      return true;
   }
   return false;
}

void RefreshChartGeometry()
{
   if(!initialized || refreshing) return;
   refreshing=true;
   if(!NativeBodies() && (ChartGetInteger(0,CHART_MODE)!=CHART_LINE || ChartGetInteger(0,CHART_COLOR_CHART_LINE)!=clrNONE))
      ConfigureChartCandles();
   bool redraw=UpdateNativeWickColors();
   if(RefreshVisibleBars(UpdateGeometry())) redraw=true;
   if(redraw) ChartRedraw();
   refreshing=false;
}

void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
{
   if(id!=CHARTEVENT_CHART_CHANGE) return;
   // Refresh pixel-dependent wick clipping and body borders when the view changes.
   RefreshChartGeometry();
}

int OnCalculate(const int rates_total,const int prev_calculated,const datetime &time[],const double &open[],const double &high[],const double &low[],const double &close[],const long &tick_volume[],const long &volume[],const int &spread[])
{
   ArraySetAsSeries(open,true);ArraySetAsSeries(high,true);ArraySetAsSeries(low,true);ArraySetAsSeries(close,true);
   bool geometryChanged=UpdateGeometry();
   int oldest=prev_calculated<=0?rates_total-1:MathMin(rates_total-1,rates_total-prev_calculated);
   for(int i=oldest;i>=0;i--)
      DrawBar(i,open[i],high[i],low[i],close[i],i+1<rates_total?close[i+1]:open[i]);
   RefreshVisibleBars(geometryChanged);
   return rates_total;
}
