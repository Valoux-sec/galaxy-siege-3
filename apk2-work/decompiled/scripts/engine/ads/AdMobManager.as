package engine.ads
{
   import engine.MEngine;
   import engine.system.Settings;
   
   public class AdMobManager
   {
      
      private static var adIsVisible:Boolean;
      
      private static var adMobUnitIDandroidFillscreen:String;
      
      private static var adRequestCounter:int;
      
      private static var lastShowTime:Number = 0;
      
      private static var callsCounter:int = 0;
      
      private static var showsCounter:int = 0;
      
      private static var preloadCalled:Boolean = false;
      
      public function AdMobManager()
      {
         super();
      }
      
      public static function disableAdsPermanently() : void
      {
         Settings.writePermanent("PERK_0342_ISACTIVE",true);
      }
      
      public static function adsIsAllowed() : Boolean
      {
         return false;
      }
      
      public static function init(param1:String, param2:String, param3:String = null, param4:String = null, param5:String = null, param6:String = null) : void
      {
         adIsVisible = true;
         if(adsIsAllowed())
         {
         }
      }
      
      private static function processChartBoostEvent(param1:String) : Boolean
      {
         return true;
      }
      
      public static function destroyAd() : void
      {
         MEngine.debugOut("Destroying ad.");
         if(adsIsAllowed())
         {
         }
         MEngine.debugOut("->ad destroyed");
      }
      
      public static function hideAd() : void
      {
         if(adIsVisible)
         {
            MEngine.debugOut("ad hide");
            toggleAdVisibility();
         }
      }
      
      public static function showAdTopLeft() : void
      {
         MEngine.debugOut("->display ad top left...");
         if(adsIsAllowed())
         {
         }
         MEngine.debugOut("Requested show ad top left.");
      }
      
      private static function showAd(param1:String, param2:String, param3:String, param4:int = 0, param5:int = 0) : void
      {
         try
         {
            adRequestCounter = adRequestCounter + 1;
            if(adRequestCounter > 4)
            {
               adRequestCounter = 0;
            }
            if(adRequestCounter === 1)
            {
               MEngine.debugOut("ad mob showing...");
               if(adsIsAllowed())
               {
               }
            }
            if(!adIsVisible)
            {
               toggleAdVisibility();
            }
         }
         catch(e:Error)
         {
            MEngine.debugOut(e.getStackTrace());
         }
      }
      
      public static function showAdTopCenter(param1:int) : void
      {
         MEngine.debugOut("->display ad top left...");
         if(adsIsAllowed())
         {
         }
         MEngine.debugOut("Requested show ad top left.");
      }
      
      public static function showAdTopRight(param1:int) : void
      {
         MEngine.debugOut("->display ad top right...");
         if(adsIsAllowed())
         {
         }
         MEngine.debugOut("Requested show ad top right.");
      }
      
      public static function showAdBottomCenter() : void
      {
         MEngine.debugOut("->display ad bottom center...");
         if(adsIsAllowed())
         {
         }
         MEngine.debugOut("Requested show ad bottom center.");
      }
      
      public static function refreshAd() : void
      {
         MEngine.debugOut("Refreshing banner ad.");
         if(adsIsAllowed())
         {
         }
      }
      
      public static function toggleAdVisibility() : void
      {
         adIsVisible = !adIsVisible;
         try
         {
            MEngine.debugOut("Toggle visibility.");
            if(adsIsAllowed())
            {
            }
         }
         catch(e:Error)
         {
            MEngine.debugOut("cant change visibility - do you have an ad loaded?");
            adIsVisible = !adIsVisible;
         }
      }
      
      public static function showInterstitialAd() : void
      {
         if(adsIsAllowed())
         {
         }
         if(!adIsVisible)
         {
            toggleAdVisibility();
         }
         MEngine.debugOut("Waiting for interstitial to auto-show.");
      }
      
      public static function preloadInterstitialAd() : void
      {
         MEngine.debugOut("ALERT ADS: ad not working if debugger connected!");
         if(adsIsAllowed())
         {
         }
      }
      
      private static function showPendingInterstitial() : Boolean
      {
         MEngine.debugOut("show Pending Interstitial...");
         if(adsIsAllowed())
         {
         }
         return true;
      }
      
      public static function showRewardedAd(param1:Function) : void
      {
      }
      
      public static function isRevardedReady() : Boolean
      {
         return true;
      }
      
      public static function showFulscreenAd(param1:int = 0, param2:int = 0, param3:int = 1000000) : Boolean
      {
         var _loc5_:Boolean = false;
         var _loc4_:Boolean = false;
         if(adsIsAllowed())
         {
            callsCounter = callsCounter + 1;
            _loc5_ = false;
            _loc4_ = false;
            if(param2 > 0)
            {
               if(!preloadCalled)
               {
                  preloadCalled = true;
                  _loc5_ = true;
               }
               else if(lastShowTime < new Date().getTime() - 60000 * param2)
               {
                  preloadCalled = false;
                  lastShowTime = new Date().getTime();
                  _loc4_ = true;
               }
            }
            else if(callsCounter === param1 - 1)
            {
               _loc5_ = true;
            }
            else if(callsCounter >= param1)
            {
               callsCounter = 0;
               _loc4_ = true;
            }
            if(_loc5_)
            {
               preloadInterstitialAd();
            }
            else if(_loc4_)
            {
               if(showsCounter < param3)
               {
                  showsCounter = showsCounter + 1;
                  if(showPendingInterstitial())
                  {
                     return true;
                  }
               }
            }
         }
         return false;
      }
      
      private static function onFailedReceiveAd(param1:*) : void
      {
         MEngine.debugOut("ERROR receiving ad, reason: \'" + param1.text + "\'");
      }
      
      private static function onReceiveAd(param1:*) : void
      {
         MEngine.debugOut("Received ad:" + param1.isInterstitial + ":" + param1.dimensions);
      }
      
      private static function onScreenPresented(param1:*) : void
      {
         MEngine.debugOut("Screen Presented.");
      }
      
      private static function onScreenDismissed(param1:*) : void
      {
         MEngine.debugOut("Screen Dismissed.");
      }
      
      private static function onLeaveApplication(param1:*) : void
      {
         MEngine.debugOut("Leave Application.");
      }
   }
}

