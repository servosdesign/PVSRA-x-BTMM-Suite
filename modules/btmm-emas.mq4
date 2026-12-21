#property strict
#property indicator_chart_window
#property indicator_buffers 5

input bool ShowEma5=true;
input bool ShowEma13=true;
input bool ShowEma50=true;
input bool ShowEma200=true;
input bool ShowEma800=true;
input color Ema5Color=C'0,0,0';
input color Ema13Color=C'247,124,128';
input color Ema50Color=C'176,196,222';
input color Ema200Color=C'234,210,255';
input color Ema800Color=C'156,156,156';
input int Ema5Width=1;
input int Ema13Width=1;
input int Ema50Width=2;
input int Ema200Width=2;
input int Ema800Width=1;
input bool DrawBehindCandles=true;

double ema5[],ema13[],ema50[],ema200[],ema800[];
string emaPrefix="BTMM.EMA.";
int lastFirst=-1,lastVisible=-1,segmentCapacity=0;
datetime lastDrawnBar=0;

void SetupEma(int index,double &buffer[],bool enabled,int period,color shade,int width)
{
   SetIndexBuffer(index,buffer);
   ArraySetAsSeries(buffer,true);
   SetIndexStyle(index,enabled && !DrawBehindCandles?DRAW_LINE:DRAW_NONE,STYLE_SOLID,MathMax(1,MathMin(5,width)),shade);
   SetIndexLabel(index,IntegerToString(period)+" EMA");
   SetIndexEmptyValue(index,EMPTY_VALUE);
}

int OnInit()
{
   IndicatorShortName("BTMM EMAs");
   SetupEma(0,ema5,ShowEma5,5,Ema5Color,Ema5Width);
   SetupEma(1,ema13,ShowEma13,13,Ema13Color,Ema13Width);
   SetupEma(2,ema50,ShowEma50,50,Ema50Color,Ema50Width);
   SetupEma(3,ema200,ShowEma200,200,Ema200Color,Ema200Width);
   SetupEma(4,ema800,ShowEma800,800,Ema800Color,Ema800Width);
   ObjectsDeleteAll(0,emaPrefix);
   lastFirst=-1;lastVisible=-1;segmentCapacity=0;lastDrawnBar=0;
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason) { ObjectsDeleteAll(0,emaPrefix); }

void DrawEmaSegment(string name,datetime left,datetime right,double a,double b,color shade,int width)
{
   if(a==EMPTY_VALUE || b==EMPTY_VALUE || left>=right)
   {
      ObjectDelete(0,name);
      return;
   }
   if(ObjectFind(0,name)<0)
   {
      if(!ObjectCreate(0,name,OBJ_TREND,0,left,a,right,b)) return;
      ObjectSetInteger(0,name,OBJPROP_RAY_RIGHT,false);
      ObjectSetInteger(0,name,OBJPROP_BACK,true);
      ObjectSetInteger(0,name,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,name,OBJPROP_HIDDEN,true);
      ObjectSetString(0,name,OBJPROP_TOOLTIP,"\n");
      ObjectSetInteger(0,name,OBJPROP_COLOR,shade);
      ObjectSetInteger(0,name,OBJPROP_WIDTH,MathMax(1,MathMin(5,width)));
   }
   else
   {
      ObjectMove(0,name,0,left,a);
      ObjectMove(0,name,1,right,b);
   }
}

void DrawEmaCurve(int period,double &buffer[],bool enabled,color shade,int width,int oldest,int newest,bool all)
{
   if(!enabled) return;
   string prefix=emaPrefix+IntegerToString(period)+".";
   int first=all?oldest:MathMin(1,oldest);
   for(int i=first;i>newest;i--)
   {
      string name=prefix+IntegerToString(oldest-i);
      DrawEmaSegment(name,Time[i],Time[i-1],buffer[i],buffer[i-1],shade,width);
   }
   if(all)
      for(int j=oldest-newest;j<segmentCapacity;j++) ObjectDelete(0,prefix+IntegerToString(j));
}

void DrawBackgroundEmas(bool force=false)
{
   if(!DrawBehindCandles || ArraySize(ema5)<2 || Bars<2) return;
   int first=(int)ChartGetInteger(0,CHART_FIRST_VISIBLE_BAR);
   int visible=(int)ChartGetInteger(0,CHART_VISIBLE_BARS);
   if(first<0 || visible<=0) return;
   int oldest=MathMin(MathMin(Bars,ArraySize(ema5))-1,first+2);
   int newest=MathMax(0,first-visible-3);
   if(oldest<=newest) return;
   bool all=force || first!=lastFirst || visible!=lastVisible || lastDrawnBar!=Time[0];
   if(!all && newest>0) return;
   DrawEmaCurve(5,ema5,ShowEma5,Ema5Color,Ema5Width,oldest,newest,all);
   DrawEmaCurve(13,ema13,ShowEma13,Ema13Color,Ema13Width,oldest,newest,all);
   DrawEmaCurve(50,ema50,ShowEma50,Ema50Color,Ema50Width,oldest,newest,all);
   DrawEmaCurve(200,ema200,ShowEma200,Ema200Color,Ema200Width,oldest,newest,all);
   DrawEmaCurve(800,ema800,ShowEma800,Ema800Color,Ema800Width,oldest,newest,all);
   segmentCapacity=oldest-newest;
   lastFirst=first;lastVisible=visible;lastDrawnBar=Time[0];
}

void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
{
   if(id==CHARTEVENT_CHART_CHANGE && DrawBehindCandles) DrawBackgroundEmas();
}

void CalculateEma(double &buffer[],const double &close[],int oldest,int ratesTotal,int length,bool enabled)
{
   double alpha=2.0/(length+1.0);
   for(int i=oldest;i>=0;i--)
   {
      if(!enabled) buffer[i]=EMPTY_VALUE;
      else if(i==ratesTotal-1 || buffer[i+1]==EMPTY_VALUE) buffer[i]=close[i];
      else buffer[i]=alpha*close[i]+(1-alpha)*buffer[i+1];
   }
}

int OnCalculate(const int rates_total,const int prev_calculated,const datetime &time[],const double &open[],const double &high[],const double &low[],const double &close[],const long &tick_volume[],const long &volume[],const int &spread[])
{
   ArraySetAsSeries(close,true);
   int oldest=prev_calculated>0?MathMin(rates_total-1,rates_total-prev_calculated):rates_total-1;
   CalculateEma(ema5,close,oldest,rates_total,5,ShowEma5);
   CalculateEma(ema13,close,oldest,rates_total,13,ShowEma13);
   CalculateEma(ema50,close,oldest,rates_total,50,ShowEma50);
   CalculateEma(ema200,close,oldest,rates_total,200,ShowEma200);
   CalculateEma(ema800,close,oldest,rates_total,800,ShowEma800);
   DrawBackgroundEmas(prev_calculated==0 || oldest>1);
   return rates_total;
}
