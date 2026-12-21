#property strict
#property indicator_chart_window

#include "btmm-common.mqh"

input bool ShowDaySeparators=true;
input bool ShowDayLabels=false;
input color DayLineColor=C'120,123,134';
input int DayLineOpacity=30;
input ENUM_LINE_STYLE DayLineStyle=STYLE_DOT;
input int DayLineWidth=1;
input bool ShowWeekSeparators=true;
input color WeekLineColor=C'120,123,134';
input int WeekLineOpacity=40;
input ENUM_LINE_STYLE WeekLineStyle=STYLE_DASH;
input int WeekLineWidth=1;
input color DayLabelColor=C'120,123,134';
input int LookbackWeeks=3;
input int MaxSeparatorMinutes=240;
input int MaxDayLabelMinutes=60;
input BTMM_SERVER_CLOCK ServerClock=BTMM_AUTO_CLOCK;
input int FixedServerUtcMinutes=0;
input bool CompactDashedLines=true;

string prefix="BTMM.Time.";

int OnInit()
{
   IndicatorShortName("BTMM Day Week");
   BtmmConfigureClock(ServerClock,FixedServerUtcMinutes);
   if(LookbackWeeks<1 || LookbackWeeks>52) return INIT_PARAMETERS_INCORRECT;
   ObjectsDeleteAll(0,prefix);
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason) { BtmmClearDashLines();ObjectsDeleteAll(0,prefix); }

void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
{
   if(id==CHARTEVENT_CHART_CHANGE && CompactDashedLines) BtmmRefreshDashViewport();
}

datetime WeekKey(datetime stamp,datetime day)
{
   if(btmmClock==BTMM_LONDON_CLOCK)
   {
      datetime local=BtmmLocal(BtmmToUtc(day),BTMM_NEW_YORK);
      return BtmmMidnight(local)-TimeDayOfWeek(local)*86400;
   }
   return BtmmPeriodKey(stamp,PERIOD_W1);
}

void DrawSeparators()
{
   if(Period()>MaxSeparatorMinutes && Period()>MaxDayLabelMinutes) return;
   datetime cutoff=iTime(_Symbol,PERIOD_CURRENT,0)-LookbackWeeks*7*86400;
   int oldest=iBarShift(_Symbol,PERIOD_CURRENT,cutoff,false);
   int total=iBars(_Symbol,PERIOD_CURRENT);
   if(oldest<0 || total<2) return;
   oldest=MathMin(total-2,oldest);
   datetime previousStamp=iTime(_Symbol,PERIOD_CURRENT,oldest+1);
   datetime previousDay=BtmmDisplayDayStart(previousStamp);
   datetime previousWeek=WeekKey(previousStamp,previousDay);
   double highest=iHigh(_Symbol,PERIOD_CURRENT,iHighest(_Symbol,PERIOD_CURRENT,MODE_HIGH,MathMin(total,300),0));
   double labelPrice=highest+MathMax(iATR(_Symbol,PERIOD_CURRENT,14,0)*0.25,20*_Point);
   string names[7]={"Sun","Mon","Tue","Wed","Thu","Fri","Sat"};
   for(int i=oldest;i>=0;i--)
   {
      datetime stamp=iTime(_Symbol,PERIOD_CURRENT,i);
      datetime day=BtmmDisplayDayStart(stamp);
      datetime week=WeekKey(stamp,day);
      datetime boundary=day;
      bool newWeek=week!=previousWeek;
      bool newDay=day!=previousDay;
      if(boundary>=cutoff && Period()<=MaxSeparatorMinutes && ((newWeek && ShowWeekSeparators) || (newDay && !newWeek && ShowDaySeparators)))
      {
         string name=prefix+"line."+IntegerToString((long)boundary);
         ENUM_LINE_STYLE style=newWeek?WeekLineStyle:DayLineStyle;
         color shade=newWeek?BtmmTint(WeekLineColor,WeekLineOpacity):BtmmTint(DayLineColor,DayLineOpacity);
         int width=newWeek?WeekLineWidth:DayLineWidth;
         if(CompactDashedLines && style==STYLE_DASH && width==1) BtmmRegisterDash(name,boundary,boundary,0,shade,true,false,true);
         else
         {
            if(ObjectFind(0,name)<0) ObjectCreate(0,name,OBJ_VLINE,0,boundary,0);
            BtmmObjectStyle(name,shade,style,width,true);
         }
      }
      if(boundary>=cutoff && newDay && ShowDayLabels && Period()<=MaxDayLabelMinutes)
      {
         datetime midpoint=day+(BtmmDisplayDayEnd(stamp)-day)/2;
         datetime local=BtmmLocal(BtmmToUtc(midpoint),BTMM_NEW_YORK);
         BtmmText(prefix+"label."+IntegerToString((long)boundary),midpoint,labelPrice,names[TimeDayOfWeek(local)],DayLabelColor,ANCHOR_LOWER);
      }
      previousDay=day;previousWeek=week;
   }
   for(int i=ObjectsTotal(0,-1,-1)-1;i>=0;i--)
   {
      string name=ObjectName(0,i,-1,-1);
      if(StringFind(name,prefix)!=0) continue;
      string fields[];
      int count=StringSplit(name,'.',fields);
      if(count==4 && (datetime)StringToInteger(fields[3])<cutoff) ObjectDelete(0,name);
   }
   BtmmPruneDashLines(cutoff);
   if(CompactDashedLines) BtmmRefreshDashLines();
}

int OnCalculate(const int rates_total,const int prev_calculated,const datetime &time[],const double &open[],const double &high[],const double &low[],const double &close[],const long &tick_volume[],const long &volume[],const int &spread[])
{
   if(Period()>=PERIOD_D1) return rates_total;
   static datetime lastBar=0;
   ArraySetAsSeries(time,true);
   bool clockChanged=BtmmRefreshClock(ServerClock,FixedServerUtcMinutes);
   if(clockChanged){BtmmClearDashLines();ObjectsDeleteAll(0,prefix);}
   if(prev_calculated==0 || time[0]!=lastBar || clockChanged){DrawSeparators();lastBar=time[0];}
   if(CompactDashedLines) BtmmRefreshDashViewport();
   return rates_total;
}
