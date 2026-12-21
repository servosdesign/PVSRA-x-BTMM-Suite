#property strict
#property indicator_chart_window

#include "btmm-common.mqh"

enum BTMM_STOP_UNIT { SH_AUTO, SH_PIPS, SH_POINTS, SH_TICKS, SH_ADR_PERCENT };

input bool ShowMarketSessions=true;
input bool ShowMarketSessionLabels=false;
input bool ShowMarketSessionsOnWeekends=true;
input BTMM_METRIC SessionMetrics=BTMM_RANGE;
input int MaxSessionMetricMinutes=15;
input int HistoryDays=120;

input bool ShowAsia=true;
input string AsiaStart="17:00";
input string AsiaEnd="01:00";
input color AsiaBoxColor=C'190,190,190';
input int AsiaOpacity=25;
input color AsiaTextColor=C'128,128,128';
input bool ShowAsiaHighLow=true;
input color AsiaHighLowColor=C'120,123,134';
input ENUM_LINE_STYLE AsiaHighLowStyle=STYLE_DOT;
input bool ShowAsiaMidLine=true;
input color AsiaMidColor=C'255,152,0';
input ENUM_LINE_STYLE AsiaMidStyle=STYLE_DOT;

input bool ShowEuBrinks=true;
input string EuBrinksStart="08:00";
input string EuBrinksEnd="09:00";
input color EuBrinksBoxColor=C'176,196,222';
input int EuBrinksOpacity=70;
input color EuBrinksTextColor=C'128,128,128';
input bool ShowLondon=false;
input string LondonStart="08:00";
input string LondonEnd="17:00";
input color LondonBoxColor=C'247,248,173';
input int LondonOpacity=25;
input color LondonTextColor=C'253,216,53';
input bool ShowUsBrinks=true;
input string UsBrinksStart="09:00";
input string UsBrinksEnd="10:00";
input color UsBrinksBoxColor=C'176,196,222';
input int UsBrinksOpacity=70;
input color UsBrinksTextColor=C'128,128,128';
input bool ShowNewYork=false;
input string NewYorkStart="09:30";
input string NewYorkEnd="13:00";
input color NewYorkBoxColor=C'255,173,187';
input int NewYorkOpacity=25;
input color NewYorkTextColor=C'255,161,173';

input bool ShowStopHuntBoxes=true;
input bool ShowStopHuntLabels=false;
input int PreviousStopHuntSessions=0;
input bool ShowUpperStopHuntBox=true;
input bool ShowLowerStopHuntBox=true;
input BTMM_STOP_UNIT StopHuntUnit=SH_AUTO;
input int StopHuntAdrLength=14;
input double StopHuntInnerRange=25;
input double StopHuntOuterRange=50;
input double StopHuntInnerAdrPercent=10;
input double StopHuntOuterAdrPercent=20;
input bool ShowExtendedStopHuntBox=false;
input double StopHuntExtendedRange=25;
input double StopHuntExtendedAdrPercent=10;
input color StopHuntBoxColor=C'245,213,196';
input int StopHuntBoxOpacity=12;
input color StopHuntBorderColor=C'178,128,104';
input int StopHuntBorderOpacity=65;
input color StopHuntLabelColor=C'150,103,82';
input BTMM_SERVER_CLOCK ServerClock=BTMM_AUTO_CLOCK;
input int FixedServerUtcMinutes=0;

struct SessionState
{
   string label;
   bool enabled, shortSession;
   BTMM_SESSION_ZONE zone;
   int startMinute,endMinute,opacity;
   color boxColor,textColor;
   datetime startUtc,endUtc,lastStamp;
   double open,high,low;
   bool active;
};

SessionState sessions[5];
string prefix="BTMM.Sessions.";
datetime stopHuntHistory[];
datetime lastBar=0;

bool SetupSession(int index,string label,bool enabled,bool shortSession,BTMM_SESSION_ZONE zone,string start,string end,color boxColor,int opacity,color textColor)
{
   sessions[index].label=label;sessions[index].enabled=enabled;sessions[index].shortSession=shortSession;
   sessions[index].zone=zone;sessions[index].boxColor=boxColor;sessions[index].opacity=opacity;sessions[index].textColor=textColor;
   return BtmmParseClock(start,sessions[index].startMinute) && BtmmParseClock(end,sessions[index].endMinute);
}

int OnInit()
{
   IndicatorShortName("BTMM Boxes + SH");
   BtmmConfigureClock(ServerClock,FixedServerUtcMinutes);
   if(HistoryDays<1 || HistoryDays>365 || PreviousStopHuntSessions<0 || PreviousStopHuntSessions>100 || StopHuntAdrLength<1 || StopHuntAdrLength>100 || StopHuntInnerRange<=0 || StopHuntOuterRange<=0 || StopHuntInnerAdrPercent<=0 || StopHuntOuterAdrPercent<=0 || (ShowExtendedStopHuntBox && (StopHuntExtendedRange<=0 || StopHuntExtendedAdrPercent<=0))) return INIT_PARAMETERS_INCORRECT;
   if(!SetupSession(0,"Asia",ShowAsia,false,BTMM_NEW_YORK,AsiaStart,AsiaEnd,AsiaBoxColor,AsiaOpacity,AsiaTextColor) ||
      !SetupSession(1,"EU Brinks",ShowEuBrinks,true,BTMM_LONDON,EuBrinksStart,EuBrinksEnd,EuBrinksBoxColor,EuBrinksOpacity,EuBrinksTextColor) ||
      !SetupSession(2,"London",ShowLondon,false,BTMM_LONDON,LondonStart,LondonEnd,LondonBoxColor,LondonOpacity,LondonTextColor) ||
      !SetupSession(3,"US Brinks",ShowUsBrinks,true,BTMM_NEW_YORK,UsBrinksStart,UsBrinksEnd,UsBrinksBoxColor,UsBrinksOpacity,UsBrinksTextColor) ||
      !SetupSession(4,"New York",ShowNewYork,false,BTMM_NEW_YORK,NewYorkStart,NewYorkEnd,NewYorkBoxColor,NewYorkOpacity,NewYorkTextColor)) return INIT_PARAMETERS_INCORRECT;
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason) { ObjectsDeleteAll(0,prefix); }

string SessionKey(SessionState &session)
{
   return prefix+"box."+session.label+"."+IntegerToString((long)session.startUtc);
}

void DrawSession(SessionState &session,int index)
{
   if(!session.enabled) return;
   string name=SessionKey(session);
   datetime start=BtmmToServer(session.startUtc),end=BtmmToServer(session.endUtc);
   datetime mid=BtmmToServer(session.startUtc+(session.endUtc-session.startUtc)/2);
   color boxShade=BtmmTint(session.boxColor,session.opacity);
   BtmmBox(name,start,end,session.high,session.low,boxShade,boxShade);
   if(ShowMarketSessionLabels) BtmmText(name+".name",mid,session.high+MathMax((session.high-session.low)*0.02,8*BtmmTickSize()),session.label,session.textColor,ANCHOR_LOWER);
   if(SessionMetrics!=BTMM_OFF && Period()<=MaxSessionMetricMinutes) BtmmText(name+".range",mid,session.low,BtmmMetric(session.high-session.low,SessionMetrics,session.open),session.textColor);
   if(index==0)
   {
      datetime right=BtmmToServer(BtmmNextNewYorkDayUtc(session.startUtc));
      if(ShowAsiaHighLow)
      {
         BtmmLine(name+".high",start,right,session.high,AsiaHighLowColor,AsiaHighLowStyle);
         BtmmLine(name+".low",start,right,session.low,AsiaHighLowColor,AsiaHighLowStyle);
      }
      if(ShowAsiaMidLine) BtmmLine(name+".mid",start,right,(session.high+session.low)/2,AsiaMidColor,AsiaMidStyle);
   }
}

double StopOffset(double fixedRange,double percent,double adr,BTMM_STOP_UNIT unit)
{
   if(unit==SH_PIPS) return fixedRange*BtmmPipSize();
   if(unit==SH_POINTS) return fixedRange;
   if(unit==SH_TICKS) return fixedRange*BtmmTickSize();
   return adr*percent/100;
}

void DrawStopZone(string name,datetime start,datetime end,double top,double bottom,string label)
{
   BtmmBox(name,start,end,top,bottom,BtmmTint(StopHuntBoxColor,StopHuntBoxOpacity),BtmmTint(StopHuntBorderColor,StopHuntBorderOpacity),STYLE_DOT);
   if(ShowStopHuntLabels) BtmmText(name+".label",start+(end-start)/2,(top+bottom)/2,label,StopHuntLabelColor,ANCHOR_CENTER,8);
}

void FinishAsia(SessionState &session,datetime stamp)
{
   if(!ShowStopHuntBoxes) return;
   datetime nyStart,nyEnd;
   BtmmSessionWindow(session.endUtc+12*3600,BTMM_NEW_YORK,sessions[4].startMinute,sessions[4].endMinute,nyStart,nyEnd);
   datetime start=BtmmToServer(session.endUtc);
   datetime end=nyStart>session.endUtc?BtmmToServer(nyStart):BtmmDayEnd(stamp);
   if(end<=start) return;
   BTMM_STOP_UNIT unit=StopHuntUnit==SH_AUTO?(BtmmIsForex()?SH_PIPS:SH_ADR_PERCENT):StopHuntUnit;
   double adr=unit==SH_ADR_PERCENT?BtmmCompletedAtr(stamp,StopHuntAdrLength):0;
   if(unit==SH_ADR_PERCENT && adr<=0) return;
   double a=StopOffset(StopHuntInnerRange,StopHuntInnerAdrPercent,adr,unit);
   double b=StopOffset(StopHuntOuterRange,StopHuntOuterAdrPercent,adr,unit);
   double inner=MathMin(a,b),outer=MathMax(a,b),extra=StopOffset(StopHuntExtendedRange,StopHuntExtendedAdrPercent,adr,unit);
   string tag=prefix+"sh."+IntegerToString((long)session.endUtc)+".";
   double av=unit==SH_ADR_PERCENT?StopHuntInnerAdrPercent:StopHuntInnerRange;
   double bv=unit==SH_ADR_PERCENT?StopHuntOuterAdrPercent:StopHuntOuterRange;
   string suffix=unit==SH_ADR_PERCENT?"% ADR":unit==SH_PIPS?" pips":unit==SH_POINTS?" pts":" ticks";
   string distance=BtmmNumber(MathMin(av,bv))+"/"+BtmmNumber(MathMax(av,bv))+suffix;
   if(ShowUpperStopHuntBox) DrawStopZone(tag+"upper",start,end,session.high+outer,session.high+inner,"Stop Hunt +"+distance);
   if(ShowLowerStopHuntBox) DrawStopZone(tag+"lower",start,end,session.low-inner,session.low-outer,"Stop Hunt -"+distance);
   if(ShowExtendedStopHuntBox)
   {
      if(ShowUpperStopHuntBox) DrawStopZone(tag+"upperext",start,end,session.high+outer+extra,session.high+outer,"Extended Stop Hunt");
      if(ShowLowerStopHuntBox) DrawStopZone(tag+"lowerext",start,end,session.low-outer,session.low-outer-extra,"Extended Stop Hunt");
   }
   int count=ArraySize(stopHuntHistory);
   ArrayResize(stopHuntHistory,count+1);stopHuntHistory[count]=session.endUtc;
   if(count>PreviousStopHuntSessions)
   {
      ObjectsDeleteAll(0,prefix+"sh."+IntegerToString((long)stopHuntHistory[0])+".");
      for(int i=0;i<count;i++) stopHuntHistory[i]=stopHuntHistory[i+1];
      ArrayResize(stopHuntHistory,count);
   }
}

void ProcessSession(SessionState &session,int index,datetime stamp,datetime barStart,datetime barEnd,double o,double h,double l)
{
   if(!session.enabled && !(index==0 && ShowStopHuntBoxes)) return;
   datetime start,end;
   BtmmSessionWindow(barEnd,session.zone,session.startMinute,session.endMinute,start,end);
   int duration=(int)(end-start),barDuration=(int)(barEnd-barStart);
   datetime mid=start+duration/2;
   int weekday=TimeDayOfWeek(BtmmLocal(start,session.zone));
   bool overlaps=duration<=barDuration?(barStart<=mid && barEnd>mid):(barStart<=end && barEnd>start);
   bool inside=overlaps && (!session.shortSession || duration>=barDuration) && (ShowMarketSessionsOnWeekends || (weekday>=1 && weekday<=5));
   if(session.active && (!inside || session.startUtc!=start))
   {
      DrawSession(session,index);
      if(index==0) FinishAsia(session,stamp);
      session.active=false;
   }
   if(!inside) return;
   if(!session.active)
   {
      session.startUtc=start;session.endUtc=end;session.open=o;session.high=h;session.low=l;session.active=true;
   }
   session.high=MathMax(session.high,h);session.low=MathMin(session.low,l);session.lastStamp=stamp;
}

int OnCalculate(const int rates_total,const int prev_calculated,const datetime &time[],const double &open[],const double &high[],const double &low[],const double &close[],const long &tick_volume[],const long &volume[],const int &spread[])
{
   if(!ShowMarketSessions || Period()>PERIOD_H4 || rates_total<2) return rates_total;
   ArraySetAsSeries(time,true);ArraySetAsSeries(open,true);ArraySetAsSeries(high,true);ArraySetAsSeries(low,true);
   datetime cutoff=time[0]-HistoryDays*86400;
   bool clockChanged=BtmmRefreshClock(ServerClock,FixedServerUtcMinutes);
   bool rebuild=prev_calculated==0 || lastBar>time[0] || clockChanged;
   int oldest=0;
   if(rebuild)
   {
      ObjectsDeleteAll(0,prefix);ArrayResize(stopHuntHistory,0);
      for(int k=0;k<5;k++) sessions[k].active=false;
      oldest=MathMin(rates_total-1,MathMax(0,iBarShift(_Symbol,PERIOD_CURRENT,cutoff,false)));
   }
   else if(lastBar!=time[0]) oldest=MathMin(rates_total-1,MathMax(0,iBarShift(_Symbol,PERIOD_CURRENT,lastBar,true)));
   else if(prev_calculated>0) oldest=MathMin(rates_total-1,MathMax(0,rates_total-prev_calculated));
   for(int i=oldest;i>=0;i--)
   {
      datetime start=BtmmToUtc(time[i]);
      datetime end=start+PeriodSeconds();
      for(int k=0;k<5;k++) ProcessSession(sessions[k],k,time[i],start,end,open[i],high[i],low[i]);
   }
   for(int k=0;k<5;k++) if(sessions[k].active) DrawSession(sessions[k],k);
   if(rebuild || lastBar!=time[0])
   {
      for(int i=ObjectsTotal(0,-1,-1)-1;i>=0;i--)
      {
         string name=ObjectName(0,i,-1,-1);
         if(StringFind(name,prefix+"box.")!=0) continue;
         string fields[];int count=StringSplit(name,'.',fields);
         if(count>=5 && BtmmToServer((datetime)StringToInteger(fields[4]))<cutoff) ObjectDelete(0,name);
      }
   }
   lastBar=time[0];
   return rates_total;
}
