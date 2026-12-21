#property strict
#property indicator_chart_window

#include "btmm-common.mqh"

input bool ShowDailyOpen=true;
input bool ShowDailyOpenLabel=true;
input bool ShowHistoricalDailyOpens=false;
input color DailyOpenColor=C'186,109,153';
input int DailyOpenOpacity=50;
input ENUM_LINE_STYLE DailyOpenStyle=STYLE_DASH;
input bool ExtendDailyOpen=false;

input bool ShowPDH_PDL=true;
input color PreviousDayColor=C'41,98,255';
input int PreviousDayOpacity=50;
input ENUM_LINE_STYLE PreviousDayStyle=STYLE_DASH;
input bool ShowPWH_PWL=true;
input color PreviousWeekColor=C'76,175,80';
input int PreviousWeekOpacity=50;
input ENUM_LINE_STYLE PreviousWeekStyle=STYLE_DASH;
input bool ShowHighLowLabels=true;
input bool ExtendPreviousDay=false;
input bool ExtendPreviousWeek=false;

input bool ShowADR=true;
input bool UseDailyOpenForADR=false;
input bool ShowADRLabels=true;
input bool ShowADR50=false;
input BTMM_METRIC ADRMetrics=BTMM_RANGE;
input int ADRLength=14;
input color ADRColor=C'95,158,160';
input ENUM_LINE_STYLE ADRStyle=STYLE_SOLID;
input bool ExtendADR=false;

input bool ShowAWR=false;
input bool UseWeeklyOpenForAWR=false;
input bool ShowAWRLabels=false;
input bool ShowAWR50=false;
input BTMM_METRIC AWRMetrics=BTMM_RANGE;
input int AWRLength=4;
input color AWRColor=C'84,123,130';
input ENUM_LINE_STYLE AWRStyle=STYLE_SOLID;
input bool ExtendAWR=false;

input bool ShowAMR=false;
input bool UseMonthlyOpenForAMR=false;
input bool ShowAMRLabels=false;
input bool ShowAMR50=false;
input BTMM_METRIC AMRMetrics=BTMM_RANGE;
input int AMRLength=6;
input color AMRColor=C'57,90,100';
input ENUM_LINE_STYLE AMRStyle=STYLE_SOLID;
input bool ExtendAMR=false;

input bool ShowPivotPoint=false;
input bool ShowPivotLabels=false;
input color PivotColor=C'189,183,107';
input color PivotLabelColor=C'189,183,107';
input bool ShowPivotLevel1=false;
input bool ShowPivotLevel2=false;
input bool ShowPivotLevel3=false;
input ENUM_LINE_STYLE PivotStyle=STYLE_DASH;
input color PivotResistanceColor=C'253,84,87';
input color PivotSupportColor=C'62,225,69';
input bool ExtendPivots=false;
input bool ShowMLevels=false;
input bool ShowMLabels=false;
input color MLevelColor=clrBlack;
input color MLevelLabelColor=clrBlack;
input ENUM_LINE_STYLE MLevelStyle=STYLE_DASH;
input bool ExtendMLevels=false;

input bool ShowPsychologicalLevels=true;
input bool ShowPsychologicalLabels=true;
input bool ShowHistoricalPsychologicalLevels=true;
input color PsychologicalHighColor=C'255,152,0';
input color PsychologicalLowColor=C'255,152,0';
input BTMM_SERVER_CLOCK ServerClock=BTMM_AUTO_CLOCK;
input int FixedServerUtcMinutes=0;
input int RightLabelFontSize=7;
input bool CompactDashedLines=true;

string prefix="BTMM.Levels.";
datetime currentDay=0,lastBar=0;
BtmmPriceBar daily[],weekly[],monthly[];
int dailyCount=0,weeklyCount=0,monthlyCount=0;
double dailyAdr=0;

int OnInit()
{
   IndicatorShortName("BTMM H-Lines");
   BtmmConfigureClock(ServerClock,FixedServerUtcMinutes);
   if(ADRLength<1 || ADRLength>31 || AWRLength<1 || AWRLength>52 || AMRLength<1 || AMRLength>12) return INIT_PARAMETERS_INCORRECT;
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason) { BtmmClearDashLines();ObjectsDeleteAll(0,prefix); }

void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
{
   if(id==CHARTEVENT_CHART_CHANGE && CompactDashedLines) BtmmRefreshDashViewport();
}

void Level(string key,string label,datetime start,datetime end,double price,color shade,ENUM_LINE_STYLE style,bool extendBoth,bool showLabel,int width=1,color labelShade=clrNONE)
{
   string name=prefix+key;
   if(CompactDashedLines && style==STYLE_DASH && width==1) BtmmRegisterDash(name,start,end,price,shade,false,extendBoth,true);
   else BtmmLine(name,start,end,price,shade,style,width,extendBoth);
   if(showLabel) BtmmText(name+".label",end,price,label,labelShade==clrNONE?shade:labelShade,ANCHOR_RIGHT_UPPER,MathMax(5,MathMin(20,RightLabelFontSize)));
   else ObjectDelete(0,name+".label");
}

void MetricLabel(string name,datetime end,double price,string value,color shade,ENUM_ANCHOR_POINT anchor=ANCHOR_RIGHT_UPPER)
{
   BtmmText(prefix+name,end,price,value,shade,anchor,MathMax(5,MathMin(20,RightLabelFontSize)));
}

double AverageRange(BtmmPriceBar &bars[],int available,int length)
{
   if(available<length+1) return 0;
   double total=0;
   for(int i=1;i<=length;i++) total+=bars[i].high-bars[i].low;
   return total/length;
}

void DrawRange(string key,datetime start,datetime end,double range,double upper,double lower,bool anchorOpen,string openSuffix,bool labels,bool half,BTMM_METRIC metric,color shade,ENUM_LINE_STYLE style,bool extendBoth,double closePrice,int width=1,color halfShade=clrNONE)
{
   if(range<=0) return;
   string suffix=anchorOpen?openSuffix:"";
   Level(key+".high",key+" High"+suffix,start,end,upper,shade,style,extendBoth,labels,width);
   Level(key+".low",key+" Low"+suffix,start,end,lower,shade,style,extendBoth,labels,width);
   double halfHigh=upper-range/2,halfLow=lower+range/2;
   color halfColor=halfShade==clrNONE?shade:halfShade;
   if(half)
   {
      Level(key+".halfhigh","50% "+key+" High"+suffix,start,end,halfHigh,halfColor,style,extendBoth,labels,1,shade);
      Level(key+".halflow","50% "+key+" Low"+suffix,start,end,halfLow,halfColor,style,extendBoth,labels,1,shade);
   }
   if(labels && metric!=BTMM_OFF)
   {
      double mid=(upper+lower)/2;
      double offset=half?MathMax(20*_Point,range*0.02):0;
      MetricLabel(key+".range",end,mid+offset,key+" = "+BtmmMetric(range,metric,closePrice),shade);
      MetricLabel(key+".range3x",end,mid+offset,"3 x "+key+" = "+BtmmMetric(range*3,metric,closePrice),shade,ANCHOR_RIGHT_LOWER);
      if(half) MetricLabel(key+".range50",end,(halfHigh+halfLow)/2-MathMax(10*_Point,range*0.02),"50% "+key+" = "+BtmmMetric(range/2,metric,closePrice),shade);
   }
}

void DrawADR(datetime calculationStart,datetime start,datetime end,const datetime &time[],const double &open[],const double &high[],const double &low[],const double &close[],int total)
{
   if(!ShowADR || dailyAdr<=0) return;
   int oldest=iBarShift(_Symbol,PERIOD_CURRENT,calculationStart,false);
   if(oldest<0) return;
   oldest=MathMin(oldest,total-1);
   while(oldest>0 && time[oldest]<calculationStart) oldest--;
   double dayHigh=open[oldest], dayLow=dayHigh;
   double upper=dayHigh+dailyAdr,lower=dayLow-dailyAdr;
   bool hit=false;
   double threshold=dailyAdr-BtmmTickSize()/2;
   if(UseDailyOpenForADR)
   {
      if(dailyCount<1) return;
      upper=daily[0].open+dailyAdr;lower=daily[0].open-dailyAdr;
      hit=iHigh(_Symbol,PERIOD_CURRENT,iHighest(_Symbol,PERIOD_CURRENT,MODE_HIGH,oldest+1,0))>=upper || iLow(_Symbol,PERIOD_CURRENT,iLowest(_Symbol,PERIOD_CURRENT,MODE_LOW,oldest+1,0))<=lower;
   }
   else
   {
      // Preserve Pine's low-first, high-second order and stop at the first hit.
      for(int i=oldest;i>=0 && !hit;i--)
      {
         dayLow=MathMin(dayLow,low[i]);
         if(dayHigh-dayLow>=threshold)
         {
            upper=dayHigh;lower=dayHigh-dailyAdr;hit=true;
            break;
         }
         dayHigh=MathMax(dayHigh,high[i]);
         if(dayHigh-dayLow>=threshold)
         {
            upper=dayLow+dailyAdr;lower=dayLow;hit=true;
         }
         else {upper=dayLow+dailyAdr;lower=dayHigh-dailyAdr;}
      }
   }
   DrawRange("ADR",start,end,dailyAdr,upper,lower,UseDailyOpenForADR,"(DO)",ShowADRLabels,ShowADR50,ADRMetrics,hit?clrRed:ADRColor,ADRStyle,ExtendADR,close[0],hit?2:1,ADRColor);
}

void DrawPivots(datetime start,datetime end)
{
   if(dailyCount<2 || !(ShowPivotPoint || ShowPivotLevel1 || ShowPivotLevel2 || ShowPivotLevel3 || ShowMLevels)) return;
   double h=daily[1].high,l=daily[1].low,c=daily[1].close;
   double p=(h+l+c)/3;
   double r1=2*p-l,s1=2*p-h,r2=p-s1+r1,s2=p-r1+s1;
   double r3=2*p+h-2*l,s3=2*p-2*h+l;
   if(ShowPivotPoint) Level("pivot","Pivot",start,end,p,PivotColor,PivotStyle,ExtendPivots,ShowPivotLabels,1,PivotLabelColor);
   if(ShowPivotLevel1){Level("r1","R1",start,end,r1,PivotResistanceColor,PivotStyle,ExtendPivots,ShowPivotLabels);Level("s1","S1",start,end,s1,PivotSupportColor,PivotStyle,ExtendPivots,ShowPivotLabels);}
   if(ShowPivotLevel2){Level("r2","R2",start,end,r2,PivotResistanceColor,PivotStyle,ExtendPivots,ShowPivotLabels);Level("s2","S2",start,end,s2,PivotSupportColor,PivotStyle,ExtendPivots,ShowPivotLabels);}
   if(ShowPivotLevel3){Level("r3","R3",start,end,r3,PivotResistanceColor,PivotStyle,ExtendPivots,ShowPivotLabels);Level("s3","S3",start,end,s3,PivotSupportColor,PivotStyle,ExtendPivots,ShowPivotLabels);}
   if(ShowMLevels)
   {
      double m[6];m[0]=(s2+s3)/2;m[1]=(s1+s2)/2;m[2]=(p+s1)/2;m[3]=(p+r1)/2;m[4]=(r1+r2)/2;m[5]=(r2+r3)/2;
      for(int i=0;i<6;i++) Level("m"+IntegerToString(i),"M"+IntegerToString(i),start,end,m[i],MLevelColor,MLevelStyle,ExtendMLevels,ShowMLabels,1,MLevelLabelColor);
   }
}

struct PsychologicalRange {datetime start;double high,low;bool present;};
PsychologicalRange psychological;
datetime psychologicalKey=0;
datetime psychologicalLastBar=0;

void DrawPsychological(datetime end)
{
   if(!ShowPsychologicalLevels || !(Period()==1 || Period()==3 || Period()==5 || Period()==15 || Period()==30 || Period()==60)) return;
   int total=iBars(_Symbol,PERIOD_CURRENT);
   datetime cutoff=iTime(_Symbol,PERIOD_CURRENT,0)-100*7*86400;
   if(!ShowHistoricalPsychologicalLevels) cutoff=iTime(_Symbol,PERIOD_CURRENT,0)-14*86400;
   int oldest=iBarShift(_Symbol,PERIOD_CURRENT,cutoff,false);
   if(oldest<0) return;
   oldest=MathMin(oldest,total-1);
   psychological.present=false;
   psychologicalKey=0;
   for(int i=oldest;i>=0;i--)
   {
      datetime stamp=iTime(_Symbol,PERIOD_CURRENT,i),utc=BtmmToUtc(stamp),start,finish;
      BtmmSessionWindow(utc+PeriodSeconds(),BTMM_NEW_YORK,17*60,60,start,finish);
      if(TimeDayOfWeek(BtmmLocal(start,BTMM_NEW_YORK))!=0 || utc>finish || utc+PeriodSeconds()<=start) continue;
      if(!psychological.present || psychologicalKey!=start)
      {
         if(psychological.present && ShowHistoricalPsychologicalLevels)
         {
            string tag=prefix+"psy.history."+IntegerToString((long)psychologicalKey);
            BtmmLine(tag+".high",psychological.start,BtmmToServer(start),psychological.high,PsychologicalHighColor);
            BtmmLine(tag+".low",psychological.start,BtmmToServer(start),psychological.low,PsychologicalLowColor);
         }
         psychologicalKey=start;psychological.start=BtmmToServer(start);psychological.high=iHigh(_Symbol,PERIOD_CURRENT,i);psychological.low=iLow(_Symbol,PERIOD_CURRENT,i);psychological.present=true;
      }
      else {psychological.high=MathMax(psychological.high,iHigh(_Symbol,PERIOD_CURRENT,i));psychological.low=MathMin(psychological.low,iLow(_Symbol,PERIOD_CURRENT,i));}
   }
   if(psychological.present)
   {
      Level("psy.high","Psy High",psychological.start,end,psychological.high,PsychologicalHighColor,STYLE_SOLID,false,ShowPsychologicalLabels);
      Level("psy.low","Psy Low",psychological.start,end,psychological.low,PsychologicalLowColor,STYLE_SOLID,false,ShowPsychologicalLabels);
   }
   psychologicalLastBar=iTime(_Symbol,PERIOD_CURRENT,0);
}

bool IsPsychologicalSession(datetime stamp,datetime &start)
{
   datetime end,utc=BtmmToUtc(stamp);
   BtmmSessionWindow(utc+PeriodSeconds(),BTMM_NEW_YORK,17*60,60,start,end);
   return TimeDayOfWeek(BtmmLocal(start,BTMM_NEW_YORK))==0 && utc<=end && utc+PeriodSeconds()>start;
}

void UpdatePsychological(datetime end,const datetime &time[],const double &high[],const double &low[],int total,bool rebuild)
{
   if(!ShowPsychologicalLevels || !(Period()==1 || Period()==3 || Period()==5 || Period()==15 || Period()==30 || Period()==60)) return;
   if(rebuild || psychologicalLastBar==0 || !psychological.present)
   {
      DrawPsychological(end);
      return;
   }
   int oldest=MathMin(total-1,MathMax(0,iBarShift(_Symbol,PERIOD_CURRENT,psychologicalLastBar,false)));
   for(int i=oldest;i>=0;i--)
   {
      datetime key;
      if(!IsPsychologicalSession(time[i],key)) continue;
      if(key!=psychologicalKey)
      {
         if(ShowHistoricalPsychologicalLevels)
         {
            string tag=prefix+"psy.history."+IntegerToString((long)psychologicalKey);
            BtmmLine(tag+".high",psychological.start,BtmmToServer(key),psychological.high,PsychologicalHighColor);
            BtmmLine(tag+".low",psychological.start,BtmmToServer(key),psychological.low,PsychologicalLowColor);
         }
         psychologicalKey=key;psychological.start=BtmmToServer(key);psychological.high=high[i];psychological.low=low[i];
      }
      else {psychological.high=MathMax(psychological.high,high[i]);psychological.low=MathMin(psychological.low,low[i]);}
   }
   Level("psy.high","Psy High",psychological.start,end,psychological.high,PsychologicalHighColor,STYLE_SOLID,false,ShowPsychologicalLabels);
   Level("psy.low","Psy Low",psychological.start,end,psychological.low,PsychologicalLowColor,STYLE_SOLID,false,ShowPsychologicalLabels);
   psychologicalLastBar=time[0];
}

int OnCalculate(const int rates_total,const int prev_calculated,const datetime &time[],const double &open[],const double &high[],const double &low[],const double &close[],const long &tick_volume[],const long &volume[],const int &spread[])
{
   if(Period()>=PERIOD_D1 || rates_total<2) return rates_total;
   ArraySetAsSeries(time,true);ArraySetAsSeries(open,true);ArraySetAsSeries(high,true);ArraySetAsSeries(low,true);ArraySetAsSeries(close,true);
   bool clockChanged=BtmmRefreshClock(ServerClock,FixedServerUtcMinutes);
   if(clockChanged)
   {
      BtmmClearDashLines();
      ObjectsDeleteAll(0,prefix);
      dailyCount=0;weeklyCount=0;monthlyCount=0;dailyAdr=0;
      psychological.present=false;psychologicalLastBar=0;
   }
   datetime dayKey=BtmmDayStart(time[0]);
   datetime calculationStart=BtmmDayDrawStart(dayKey,BtmmDayEnd(time[0]));
   // Keep broker price calculations separate from the shared visual session boundary.
   datetime start=BtmmDisplayDayStart(time[0]),end=BtmmDisplayDayEnd(time[0]);
   bool newDay=currentDay!=dayKey || prev_calculated==0 || clockChanged;
   bool newBar=lastBar!=time[0] || prev_calculated==0 || clockChanged;
   if(newDay || dailyCount<2 || (ShowADR && dailyAdr<=0))
   {
      dailyCount=BtmmDailyBars(time[0],MathMax(ADRLength+2,ShowHistoricalDailyOpens?201:2),daily);
      dailyAdr=ShowADR?BtmmCompletedAtr(time[0],ADRLength):0;
      currentDay=dayKey;
   }
   if(newDay || weeklyCount<2) weeklyCount=BtmmPeriodBars(time[0],PERIOD_W1,ShowAWR?AWRLength+1:2,weekly);
   if(ShowAMR && Period()>=3 && (newDay || monthlyCount<2)) monthlyCount=BtmmPeriodBars(time[0],PERIOD_MN1,AMRLength+1,monthly);
   if(dailyCount>0 && ShowDailyOpen)
   {
      if(!ShowHistoricalDailyOpens) Level("open","Open",start,end,daily[0].open,BtmmTint(DailyOpenColor,DailyOpenOpacity),DailyOpenStyle,ExtendDailyOpen,ShowDailyOpenLabel);
      else
      {
      if(newDay)
      {
         for(int i=0;i<MathMin(dailyCount,200);i++)
         {
            string name=prefix+"open.history."+IntegerToString((long)daily[i].start);
            color shade=BtmmTint(DailyOpenColor,DailyOpenOpacity);
            datetime historicalEnd=BtmmDayEnd(daily[i].start);
            datetime historicalStart=BtmmDayDrawStart(daily[i].start,historicalEnd);
            if(CompactDashedLines && DailyOpenStyle==STYLE_DASH) BtmmRegisterDash(name,historicalStart,historicalEnd,daily[i].open,shade,false,ExtendDailyOpen,true);
            else BtmmLine(name,historicalStart,historicalEnd,daily[i].open,shade,DailyOpenStyle,1,ExtendDailyOpen);
         }
         if(dailyCount>200)
         {
            ObjectDelete(0,prefix+"open.history."+IntegerToString((long)daily[200].start));
            BtmmPruneDashLines(daily[199].start);
         }
      }
         if(ShowDailyOpenLabel) BtmmText(prefix+"open.label",end,daily[0].open,"Open",BtmmTint(DailyOpenColor,DailyOpenOpacity),ANCHOR_RIGHT_UPPER,MathMax(5,MathMin(20,RightLabelFontSize)));
      }
   }
   if(ShowPDH_PDL && dailyCount>=2)
   {
      color shade=BtmmTint(PreviousDayColor,PreviousDayOpacity);
      Level("pdh","PDH",start,end,daily[1].high,shade,PreviousDayStyle,ExtendPreviousDay,ShowHighLowLabels);
      Level("pdl","PDL",start,end,daily[1].low,shade,PreviousDayStyle,ExtendPreviousDay,ShowHighLowLabels);
   }
   if(ShowPWH_PWL && weeklyCount>=2)
   {
      color shade=BtmmTint(PreviousWeekColor,PreviousWeekOpacity);
      Level("pwh","PWH",start,end,weekly[1].high,shade,PreviousWeekStyle,ExtendPreviousWeek,ShowHighLowLabels);
      Level("pwl","PWL",start,end,weekly[1].low,shade,PreviousWeekStyle,ExtendPreviousWeek,ShowHighLowLabels);
   }
   DrawADR(calculationStart,start,end,time,open,high,low,close,rates_total);
   if(ShowAWR)
   {
      if(newBar) weeklyCount=BtmmPeriodBars(time[0],PERIOD_W1,AWRLength+1,weekly);
      double range=AverageRange(weekly,weeklyCount,AWRLength);
      if(range>0)
      {
         weekly[0].high=MathMax(weekly[0].high,high[0]);weekly[0].low=MathMin(weekly[0].low,low[0]);
         DrawRange("AWR",start,end,range,(UseWeeklyOpenForAWR?weekly[0].open:weekly[0].low)+range,(UseWeeklyOpenForAWR?weekly[0].open:weekly[0].high)-range,UseWeeklyOpenForAWR,"(WO)",ShowAWRLabels,ShowAWR50,AWRMetrics,AWRColor,AWRStyle,ExtendAWR,close[0]);
      }
   }
   if(ShowAMR && Period()>=3)
   {
      if(newBar) monthlyCount=BtmmPeriodBars(time[0],PERIOD_MN1,AMRLength+1,monthly);
      double range=AverageRange(monthly,monthlyCount,AMRLength);
      if(range>0)
      {
         monthly[0].high=MathMax(monthly[0].high,high[0]);monthly[0].low=MathMin(monthly[0].low,low[0]);
         DrawRange("AMR",start,end,range,(UseMonthlyOpenForAMR?monthly[0].open:monthly[0].low)+range,(UseMonthlyOpenForAMR?monthly[0].open:monthly[0].high)-range,UseMonthlyOpenForAMR,"(MO)",ShowAMRLabels,ShowAMR50,AMRMetrics,AMRColor,AMRStyle,ExtendAMR,close[0]);
      }
   }
   DrawPivots(start,end);
   UpdatePsychological(end,time,high,low,rates_total,prev_calculated==0 || clockChanged);
   if(CompactDashedLines) BtmmRefreshDashViewport();
   lastBar=time[0];
   return rates_total;
}
