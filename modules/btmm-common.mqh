#ifndef BTMM_COMMON_MQH
#define BTMM_COMMON_MQH

enum BTMM_SERVER_CLOCK
{
   BTMM_AUTO_CLOCK = 0,
   BTMM_OANDA_CLOCK = 1,
   BTMM_LONDON_CLOCK = 2,
   BTMM_FIXED_CLOCK = 3
};

enum BTMM_METRIC { BTMM_OFF, BTMM_RANGE, BTMM_CURRENCY, BTMM_PERCENT };
enum BTMM_SESSION_ZONE { BTMM_NEW_YORK, BTMM_LONDON };

BTMM_SERVER_CLOCK btmmClock = BTMM_OANDA_CLOCK;
int btmmFixedOffset = 0;

void BtmmConfigureClock(BTMM_SERVER_CLOCK mode, int fixedMinutes)
{
   string broker = AccountServer()+" "+AccountCompany();
   StringToUpper(broker);
   btmmClock = mode;
   btmmFixedOffset = fixedMinutes * 60;
   if(mode == BTMM_AUTO_CLOCK)
   {
      if(StringFind(broker,"OANDA")>=0) btmmClock=BTMM_OANDA_CLOCK;
      else if(StringFind(broker,"IG-")==0 || StringFind(broker,"IG ")==0 || StringFind(broker,"IG GROUP")>=0 || StringFind(broker,"IG MARKETS")>=0) btmmClock=BTMM_LONDON_CLOCK;
      else btmmClock = BTMM_FIXED_CLOCK;
      // Account properties can be empty during terminal startup.
      if(btmmClock==BTMM_FIXED_CLOCK)
      {
         string path=TerminalInfoString(TERMINAL_PATH)+" "+TerminalInfoString(TERMINAL_DATA_PATH);
         StringToUpper(path);
         if(StringFind(path,"OANDA")>=0) btmmClock=BTMM_OANDA_CLOCK;
         else if(StringFind(path,"IG METATRADER")>=0) btmmClock=BTMM_LONDON_CLOCK;
      }
   }
}

bool BtmmRefreshClock(BTMM_SERVER_CLOCK mode,int fixedMinutes)
{
   BTMM_SERVER_CLOCK previous=btmmClock;
   int previousOffset=btmmFixedOffset;
   BtmmConfigureClock(mode,fixedMinutes);
   return previous!=btmmClock || previousOffset!=btmmFixedOffset;
}

datetime BtmmDate(int year, int month, int day, int hour = 0)
{
   MqlDateTime parts;
   ZeroMemory(parts);
   parts.year = year; parts.mon = month; parts.day = day; parts.hour = hour;
   return StructToTime(parts);
}

datetime BtmmMidnight(datetime value)
{
   return value - TimeHour(value)*3600 - TimeMinute(value)*60 - TimeSeconds(value);
}

datetime BtmmFirstSunday(int year, int month)
{
   datetime first = BtmmDate(year, month, 1);
   return first + ((7 - TimeDayOfWeek(first)) % 7)*86400;
}

datetime BtmmLastSunday(int year, int month)
{
   datetime last = BtmmDate(year, month, 31);
   return last - TimeDayOfWeek(last)*86400;
}

int BtmmZoneOffset(datetime utc, BTMM_SESSION_ZONE zone)
{
   int year = TimeYear(utc);
   if(zone == BTMM_NEW_YORK)
   {
      datetime start = BtmmFirstSunday(year, 3) + 7*86400 + 7*3600;
      datetime end = BtmmFirstSunday(year, 11) + 6*3600;
      return (utc >= start && utc < end) ? -4*3600 : -5*3600;
   }
   datetime start = BtmmLastSunday(year, 3) + 3600;
   datetime end = BtmmLastSunday(year, 10) + 3600;
   return (utc >= start && utc < end) ? 3600 : 0;
}

datetime BtmmLocal(datetime utc, BTMM_SESSION_ZONE zone)
{
   return utc + BtmmZoneOffset(utc, zone);
}

datetime BtmmLocalToUtc(datetime localTime, BTMM_SESSION_ZONE zone)
{
   datetime guess = localTime + (zone == BTMM_NEW_YORK ? 5*3600 : 0);
   return localTime - BtmmZoneOffset(guess, zone);
}

int BtmmBrokerOffset(datetime utc)
{
   if(btmmClock == BTMM_OANDA_CLOCK) return BtmmZoneOffset(utc, BTMM_NEW_YORK) + 7*3600;
   if(btmmClock == BTMM_LONDON_CLOCK) return BtmmZoneOffset(utc, BTMM_LONDON);
   return btmmFixedOffset;
}

datetime BtmmToServer(datetime utc) { return utc + BtmmBrokerOffset(utc); }

datetime BtmmToUtc(datetime serverTime)
{
   int standard = btmmClock == BTMM_OANDA_CLOCK ? 2*3600 : (btmmClock == BTMM_FIXED_CLOCK ? btmmFixedOffset : 0);
   return serverTime - BtmmBrokerOffset(serverTime - standard);
}

bool BtmmParseClock(string value, int &minutes)
{
   string parts[];
   if(StringSplit(value, ':', parts) != 2 || StringLen(parts[0]) < 1 || StringLen(parts[0]) > 2 || StringLen(parts[1]) != 2) return false;
   for(int p=0;p<2;p++)
      for(int i=0;i<StringLen(parts[p]);i++)
         if(StringGetCharacter(parts[p],i) < '0' || StringGetCharacter(parts[p],i) > '9') return false;
   int h=(int)StringToInteger(parts[0]), m=(int)StringToInteger(parts[1]);
   if(h<0 || h>23 || m<0 || m>59) return false;
   minutes=h*60+m;
   return true;
}

void BtmmSessionWindow(datetime referenceUtc, BTMM_SESSION_ZONE zone, int startMinute, int endMinute, datetime &startUtc, datetime &endUtc)
{
   datetime localTime = BtmmLocal(referenceUtc, zone);
   datetime day = BtmmMidnight(localTime);
   if(localTime < day+startMinute*60) day -= 86400;
   startUtc = BtmmLocalToUtc(day + startMinute*60, zone);
   endUtc = BtmmLocalToUtc(day + endMinute*60 + (endMinute <= startMinute ? 86400 : 0), zone);
}

bool BtmmIsForex()
{
   if(MarketInfo(_Symbol, MODE_PROFITCALCMODE)!=0) return false;
   string base=SymbolInfoString(_Symbol,SYMBOL_CURRENCY_BASE);
   return base!="XAU" && base!="XAG" && base!="XPT" && base!="XPD" && base!="BTC" && base!="ETH";
}

double BtmmTickSize()
{
   double tick = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   return tick > 0 ? tick : _Point;
}

double BtmmPipSize()
{
   if(!BtmmIsForex()) return BtmmTickSize();
   return StringFind(_Symbol,"JPY") >= 0 ? 0.01 : 0.0001;
}

string BtmmNumber(double value)
{
   string result = DoubleToString(value,2);
   while(StringLen(result)>0 && StringGetCharacter(result,StringLen(result)-1)=='0') result=StringSubstr(result,0,StringLen(result)-1);
   if(StringLen(result)>0 && StringGetCharacter(result,StringLen(result)-1)=='.') result=StringSubstr(result,0,StringLen(result)-1);
   return result;
}

string BtmmMetric(double distance, BTMM_METRIC mode, double base)
{
   if(mode == BTMM_RANGE) return BtmmNumber(distance/BtmmPipSize())+(BtmmIsForex()?" pips":" ticks");
   if(mode == BTMM_PERCENT) return base != 0 ? BtmmNumber(distance/base*100)+"%" : "";
   if(mode == BTMM_CURRENCY)
   {
      string currency=SymbolInfoString(_Symbol,SYMBOL_CURRENCY_PROFIT);
      string currencyPrefix=currency=="USD"?"$":currency=="EUR"?"EUR ":currency=="GBP"?"GBP ":"";
      return currencyPrefix+DoubleToString(distance,_Digits)+(currencyPrefix==""?" "+currency:"");
   }
   return "";
}

datetime BtmmForexDayUtc(datetime utc)
{
   datetime localTime=BtmmLocal(utc,BTMM_NEW_YORK);
   datetime boundary=BtmmMidnight(localTime)+17*3600;
   if(localTime<boundary) boundary-=86400;
   return BtmmLocalToUtc(boundary,BTMM_NEW_YORK);
}

datetime BtmmNextNewYorkDayUtc(datetime utc)
{
   return BtmmLocalToUtc(BtmmLocal(utc,BTMM_NEW_YORK)+86400,BTMM_NEW_YORK);
}

datetime BtmmDisplayDayStart(datetime serverTime)
{
   if(btmmClock==BTMM_LONDON_CLOCK) return BtmmToServer(BtmmForexDayUtc(BtmmToUtc(serverTime)));
   return BtmmDayStart(serverTime);
}

datetime BtmmDisplayDayEnd(datetime serverTime)
{
   if(btmmClock==BTMM_LONDON_CLOCK) return BtmmToServer(BtmmNextNewYorkDayUtc(BtmmForexDayUtc(BtmmToUtc(serverTime))));
   return BtmmDayEnd(serverTime);
}

bool BtmmMergeSundayStub()
{
   if(btmmClock!=BTMM_LONDON_CLOCK || BtmmIsForex()) return false;
   string symbol=_Symbol;
   StringToUpper(symbol);
   string base=SymbolInfoString(_Symbol,SYMBOL_CURRENCY_BASE);
   return base!="BTC" && base!="ETH" && StringFind(symbol,"BTC")!=0 && StringFind(symbol,"ETH")!=0;
}

datetime BtmmDayStart(datetime serverTime)
{
   if(BtmmIsForex()) return BtmmToServer(BtmmForexDayUtc(BtmmToUtc(serverTime)));
   if(BtmmMergeSundayStub())
   {
      datetime day=BtmmMidnight(serverTime);
      // IG exposes the Sunday reopening as a separate D1 candle. It belongs to Monday.
      if(TimeDayOfWeek(day)==1)
      {
         datetime sunday=day-86400;
         int shift=iBarShift(_Symbol,PERIOD_D1,sunday,true);
         if(shift>=0 && iTime(_Symbol,PERIOD_D1,shift)==sunday) return sunday;
      }
      return day;
   }
   int shift=iBarShift(_Symbol,PERIOD_D1,serverTime,false);
   datetime result=shift>=0?iTime(_Symbol,PERIOD_D1,shift):0;
   return result>0?result:BtmmMidnight(serverTime);
}

datetime BtmmDayEnd(datetime serverTime)
{
   datetime start=BtmmDayStart(serverTime);
   if(BtmmMergeSundayStub()) return start+(TimeDayOfWeek(start)==0?2:1)*86400;
   if(!BtmmIsForex()) return start+86400;
   datetime nextLocal=BtmmLocal(BtmmToUtc(start),BTMM_NEW_YORK)+86400;
   return BtmmToServer(BtmmLocalToUtc(nextLocal,BTMM_NEW_YORK));
}

datetime BtmmDayDrawStart(datetime start,datetime end)
{
   if(!BtmmMergeSundayStub()) return start;
   int index=iBarShift(_Symbol,PERIOD_CURRENT,start,false);
   int total=iBars(_Symbol,PERIOD_CURRENT);
   if(index<0) return start;
   while(index+1<total && iTime(_Symbol,PERIOD_CURRENT,index+1)>=start) index++;
   while(index>0 && iTime(_Symbol,PERIOD_CURRENT,index)<start) index--;
   datetime first=iTime(_Symbol,PERIOD_CURRENT,index);
   return first>=start && first<end?first:start;
}

struct BtmmPriceBar
{
   datetime start;
   double open, high, low, close;
};

// IG's FX daily candles are rebuilt on the same 17:00 ET boundary as OANDA.
int BtmmDailyBars(datetime reference, int needed, BtmmPriceBar &days[])
{
   ArrayResize(days,needed);
   if(!BtmmIsForex() || btmmClock==BTMM_OANDA_CLOCK)
   {
      int shift=iBarShift(_Symbol,PERIOD_D1,reference,false);
      if(shift<0) return 0;
      int total=iBars(_Symbol,PERIOD_D1);
      bool merge=BtmmMergeSundayStub();
      int count=0;
      for(int index=shift;index<total;index++)
      {
         datetime stamp=iTime(_Symbol,PERIOD_D1,index);
         datetime key=merge?BtmmDayStart(stamp):stamp;
         if(count==0 && merge && key!=BtmmDayStart(reference)) return 0;
         if(count==0 || key!=days[count-1].start)
         {
            if(count==needed) break;
            days[count].start=key;
            days[count].open=iOpen(_Symbol,PERIOD_D1,index);
            days[count].high=iHigh(_Symbol,PERIOD_D1,index);
            days[count].low=iLow(_Symbol,PERIOD_D1,index);
            days[count].close=iClose(_Symbol,PERIOD_D1,index);
            count++;
         }
         else
         {
            days[count-1].open=iOpen(_Symbol,PERIOD_D1,index);
            days[count-1].high=MathMax(days[count-1].high,iHigh(_Symbol,PERIOD_D1,index));
            days[count-1].low=MathMin(days[count-1].low,iLow(_Symbol,PERIOD_D1,index));
         }
      }
      return count;
   }
   int index=iBarShift(_Symbol,PERIOD_H1,reference,false), count=0;
   int total=iBars(_Symbol,PERIOD_H1);
   if(index<0) return 0;
   for(int i=index;i<total;i++)
   {
      datetime stamp=iTime(_Symbol,PERIOD_H1,i);
      datetime day=BtmmDayStart(stamp);
      double o=iOpen(_Symbol,PERIOD_H1,i), h=iHigh(_Symbol,PERIOD_H1,i), l=iLow(_Symbol,PERIOD_H1,i);
      if(count==0 || day!=days[count-1].start)
      {
         if(count==needed) return count;
         days[count].start=day; days[count].open=o; days[count].high=h; days[count].low=l; days[count].close=iClose(_Symbol,PERIOD_H1,i);
         count++;
      }
      else
      {
         days[count-1].open=o;
         days[count-1].high=MathMax(days[count-1].high,h);
         days[count-1].low=MathMin(days[count-1].low,l);
      }
   }
   // The oldest group may be incomplete if history ends mid-session.
   return MathMax(0,count-1);
}

double BtmmCompletedAtr(datetime reference, int length)
{
   BtmmPriceBar days[];
   if(length<1 || BtmmDailyBars(reference,length+2,days)<length+2) return 0;
   double sum=0;
   for(int i=1;i<=length;i++)
      sum+=MathMax(days[i].high-days[i].low,MathMax(MathAbs(days[i].high-days[i+1].close),MathAbs(days[i].low-days[i+1].close)));
   return sum/length;
}

datetime BtmmPeriodKey(datetime stamp, ENUM_TIMEFRAMES period)
{
   if(period==PERIOD_D1) return BtmmDayStart(stamp);
   if(BtmmMergeSundayStub())
   {
      datetime day=BtmmMidnight(stamp);
      if(TimeDayOfWeek(day)==0) day+=86400;
      if(period==PERIOD_W1) return day-((TimeDayOfWeek(day)+6)%7)*86400;
      return BtmmDate(TimeYear(day),TimeMonth(day),1);
   }
   if(BtmmIsForex())
   {
      datetime day=BtmmLocal(BtmmForexDayUtc(BtmmToUtc(stamp)),BTMM_NEW_YORK);
      if(period==PERIOD_W1) return BtmmMidnight(day)-TimeDayOfWeek(day)*86400;
      datetime tradingDate=day+7*3600;
      return BtmmDate(TimeYear(tradingDate),TimeMonth(tradingDate),1);
   }
   int index=iBarShift(_Symbol,period,stamp,false);
   return index>=0?iTime(_Symbol,period,index):0;
}

int BtmmPeriodBars(datetime reference, ENUM_TIMEFRAMES period,int needed,BtmmPriceBar &result[])
{
   if(period==PERIOD_D1) return BtmmDailyBars(reference,needed,result);
   ArrayResize(result,needed);
   if((!BtmmIsForex() && !BtmmMergeSundayStub()) || btmmClock==BTMM_OANDA_CLOCK)
   {
      int shift=iBarShift(_Symbol,period,reference,false);
      if(shift<0) return 0;
      int count=MathMin(needed,iBars(_Symbol,period)-shift);
      for(int i=0;i<count;i++)
      {
         int index=shift+i;
         result[i].start=iTime(_Symbol,period,index);result[i].open=iOpen(_Symbol,period,index);
         result[i].high=iHigh(_Symbol,period,index);result[i].low=iLow(_Symbol,period,index);result[i].close=iClose(_Symbol,period,index);
      }
      return count;
   }
   BtmmPriceBar days[];
   int available=BtmmDailyBars(reference,needed*(period==PERIOD_W1?7:32)+8,days);
   int count=0;
   datetime previousKey=0;
   for(int i=0;i<available;i++)
   {
      datetime key=BtmmPeriodKey(days[i].start,period);
      if(count==0 || key!=previousKey)
      {
         if(count==needed) return count;
         result[count]=days[i];count++;previousKey=key;
      }
      else
      {
         result[count-1].start=days[i].start;
         result[count-1].open=days[i].open;
         result[count-1].high=MathMax(result[count-1].high,days[i].high);
         result[count-1].low=MathMin(result[count-1].low,days[i].low);
      }
   }
   return MathMax(0,count-1);
}

color BtmmBlend(color foreground, int opacity, color background)
{
   int a=MathMax(0,MathMin(100,opacity));
   int f=(int)foreground,b=(int)background;
   int r=((f&255)*a+(b&255)*(100-a)+50)/100;
   int g=(((f>>8)&255)*a+((b>>8)&255)*(100-a)+50)/100;
   int bl=(((f>>16)&255)*a+((b>>16)&255)*(100-a)+50)/100;
   return (color)(r|(g<<8)|(bl<<16));
}

color BtmmTint(color foreground,int opacity)
{
   return BtmmBlend(foreground,opacity,(color)ChartGetInteger(0,CHART_COLOR_BACKGROUND));
}

void BtmmObjectStyle(string name,color shade,ENUM_LINE_STYLE style,int width,bool behind=true)
{
   ObjectSetInteger(0,name,OBJPROP_COLOR,shade);
   ObjectSetInteger(0,name,OBJPROP_STYLE,style);
   ObjectSetInteger(0,name,OBJPROP_WIDTH,width);
   ObjectSetInteger(0,name,OBJPROP_BACK,behind);
   ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
}

struct BtmmDashLine
{
   string name;
   datetime start,end;
   double price;
   color shade;
   bool vertical,extendBoth,behind;
   int pieces;
};

BtmmDashLine btmmDashLines[];
int btmmDashWidth=0,btmmDashHeight=0,btmmDashFirst=-1,btmmDashScale=-1;
double btmmDashMin=0,btmmDashMax=0;
datetime btmmDashLastBar=0;

void BtmmClearDashPieces(BtmmDashLine &line)
{
   if(line.pieces>0) ObjectsDeleteAll(0,line.name+".dash.");
   line.pieces=0;
}

void BtmmClearDashLines()
{
   for(int i=0;i<ArraySize(btmmDashLines);i++) BtmmClearDashPieces(btmmDashLines[i]);
   ArrayResize(btmmDashLines,0);
}

void BtmmDrawDashPieces(BtmmDashLine &line)
{
   int width=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
   int height=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   if(width<=0 || height<=0) return;
   int x1=0,y1=0,x2=0,y2=0;
   double reference=line.vertical?(ChartGetDouble(0,CHART_PRICE_MIN)+ChartGetDouble(0,CHART_PRICE_MAX))/2:line.price;
   if(!ChartTimePriceToXY(0,0,line.start,reference,x1,y1)) {BtmmClearDashPieces(line);return;}
   if(!line.vertical && !line.extendBoth && !ChartTimePriceToXY(0,0,line.end,line.price,x2,y2)) {BtmmClearDashPieces(line);return;}
   int origin=line.vertical?0:(line.extendBoth?0:MathMin(x1,x2));
   int start=line.vertical?0:MathMax(0,origin);
   int end=line.vertical?height-1:(line.extendBoth?width-1:MathMin(width-1,MathMax(x1,x2)));
   if((line.vertical && (x1<0 || x1>=width)) || (!line.vertical && (y1<0 || y1>=height)) || end<=start) {BtmmClearDashPieces(line);return;}
   // Project the stored time/price anchors into equal-length pixel dashes.
   // Individual rectangles are redrawn when the viewport changes.
   int dash=6,gap=4,step=dash+gap;
   int pos=origin+((start-origin)/step)*step;
   int used=0;
   for(;pos<=end;pos+=step)
   {
      int a=MathMax(start,pos),b=MathMin(end,pos+dash-1);
      if(b-a+1<dash) continue;
      int pixels=b-a+1;
      string name=line.name+".dash."+IntegerToString(used);
      int x=line.vertical?x1:a,y=line.vertical?a:y1;
      if(ObjectFind(0,name)<0)
      {
         if(!ObjectCreate(0,name,OBJ_RECTANGLE_LABEL,0,0,0)) continue;
         ObjectSetInteger(0,name,OBJPROP_CORNER,CORNER_LEFT_UPPER);
         ObjectSetInteger(0,name,OBJPROP_BORDER_TYPE,BORDER_FLAT);
         ObjectSetString(0,name,OBJPROP_TOOLTIP,"\n");
      }
      ObjectSetInteger(0,name,OBJPROP_XDISTANCE,x);
      ObjectSetInteger(0,name,OBJPROP_YDISTANCE,y);
      ObjectSetInteger(0,name,OBJPROP_XSIZE,line.vertical?1:pixels);
      ObjectSetInteger(0,name,OBJPROP_YSIZE,line.vertical?pixels:1);
      ObjectSetInteger(0,name,OBJPROP_BGCOLOR,line.shade);
      ObjectSetInteger(0,name,OBJPROP_BORDER_COLOR,line.shade);
      BtmmObjectStyle(name,line.shade,STYLE_SOLID,1,line.behind);
      used++;
   }
   for(int i=used;i<line.pieces;i++) ObjectDelete(0,line.name+".dash."+IntegerToString(i));
   line.pieces=used;
}

void BtmmRegisterDash(string name,datetime start,datetime end,double price,color shade,bool vertical,bool extendBoth,bool behind)
{
   int count=ArraySize(btmmDashLines),index=-1;
   for(int i=0;i<count;i++) if(btmmDashLines[i].name==name){index=i;break;}
   if(index<0)
   {
      index=count;ArrayResize(btmmDashLines,count+1);btmmDashLines[index].name=name;btmmDashLines[index].pieces=0;
   }
   else if(btmmDashLines[index].start==start && btmmDashLines[index].end==end && btmmDashLines[index].price==price && btmmDashLines[index].shade==shade && btmmDashLines[index].pieces>0) return;
   btmmDashLines[index].start=start;btmmDashLines[index].end=end;btmmDashLines[index].price=price;btmmDashLines[index].shade=shade;
   btmmDashLines[index].vertical=vertical;btmmDashLines[index].extendBoth=extendBoth;btmmDashLines[index].behind=behind;
   ObjectDelete(0,name);
   BtmmDrawDashPieces(btmmDashLines[index]);
}

void BtmmRefreshDashLines()
{
   for(int i=0;i<ArraySize(btmmDashLines);i++) BtmmDrawDashPieces(btmmDashLines[i]);
}

void BtmmRefreshDashViewport()
{
   int width=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS),height=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   int first=(int)ChartGetInteger(0,CHART_FIRST_VISIBLE_BAR),scale=(int)ChartGetInteger(0,CHART_SCALE);
   double low=ChartGetDouble(0,CHART_PRICE_MIN),high=ChartGetDouble(0,CHART_PRICE_MAX);
   datetime latestStamp=iTime(_Symbol,PERIOD_CURRENT,0);
   if(width==btmmDashWidth && height==btmmDashHeight && first==btmmDashFirst && scale==btmmDashScale && low==btmmDashMin && high==btmmDashMax && latestStamp==btmmDashLastBar) return;
   btmmDashWidth=width;btmmDashHeight=height;btmmDashFirst=first;btmmDashScale=scale;btmmDashMin=low;btmmDashMax=high;btmmDashLastBar=latestStamp;
   BtmmRefreshDashLines();
}

void BtmmPruneDashLines(datetime cutoff)
{
   for(int i=ArraySize(btmmDashLines)-1;i>=0;i--)
   {
      if(btmmDashLines[i].start>=cutoff) continue;
      BtmmClearDashPieces(btmmDashLines[i]);
      for(int j=i;j<ArraySize(btmmDashLines)-1;j++) btmmDashLines[j]=btmmDashLines[j+1];
      ArrayResize(btmmDashLines,ArraySize(btmmDashLines)-1);
   }
}

void BtmmLine(string name,datetime start,datetime end,double price,color shade,ENUM_LINE_STYLE style=STYLE_SOLID,int width=1,bool extendBoth=false)
{
   if(end<=start) return;
   if(extendBoth)
   {
      if(ObjectFind(0,name)<0) ObjectCreate(0,name,OBJ_HLINE,0,0,price);
      ObjectSetDouble(0,name,OBJPROP_PRICE,price);
   }
   else
   {
      if(ObjectFind(0,name)<0) ObjectCreate(0,name,OBJ_TREND,0,start,price,end,price);
      ObjectMove(0,name,0,start,price);ObjectMove(0,name,1,end,price);
      ObjectSetInteger(0,name,OBJPROP_RAY_RIGHT,false);
   }
   BtmmObjectStyle(name,shade,style,width);
}

void BtmmText(string name,datetime stamp,double price,string value,color shade,ENUM_ANCHOR_POINT anchor=ANCHOR_UPPER,int fontSize=9)
{
   if(ObjectFind(0,name)<0) ObjectCreate(0,name,OBJ_TEXT,0,stamp,price);
   ObjectMove(0,name,0,stamp,price);
   ObjectSetString(0,name,OBJPROP_TEXT,value);
   ObjectSetString(0,name,OBJPROP_FONT,"Arial");
   ObjectSetInteger(0,name,OBJPROP_FONTSIZE,fontSize);
   ObjectSetInteger(0,name,OBJPROP_ANCHOR,anchor);
   BtmmObjectStyle(name,shade,STYLE_SOLID,1);
}

void BtmmBox(string name,datetime start,datetime end,double top,double bottom,color fill,color border,ENUM_LINE_STYLE style=STYLE_SOLID)
{
   if(end<=start || top<bottom) return;
   if(ObjectFind(0,name)<0) ObjectCreate(0,name,OBJ_RECTANGLE,0,start,top,end,bottom);
   ObjectMove(0,name,0,start,top);ObjectMove(0,name,1,end,bottom);
   ObjectSetInteger(0,name,OBJPROP_FILL,true);
   BtmmObjectStyle(name,fill,STYLE_SOLID,1,true);
   string outline=name+".border";
   ObjectDelete(0,outline);
   if(fill==border && style==STYLE_SOLID) return;
   // MT4 forces background rectangles to fill. Separate edges preserve the fill.
   BtmmLine(outline+".top",start,end,top,border,style);
   BtmmLine(outline+".bottom",start,end,bottom,border,style);
   for(int i=0;i<2;i++)
   {
      string edge=outline+(i==0?".left":".right");
      datetime stamp=i==0?start:end;
      if(ObjectFind(0,edge)<0) ObjectCreate(0,edge,OBJ_TREND,0,stamp,top,stamp,bottom);
      ObjectMove(0,edge,0,stamp,top);ObjectMove(0,edge,1,stamp,bottom);
      ObjectSetInteger(0,edge,OBJPROP_RAY_RIGHT,false);
      BtmmObjectStyle(edge,border,style,1,true);
   }
}

#endif
