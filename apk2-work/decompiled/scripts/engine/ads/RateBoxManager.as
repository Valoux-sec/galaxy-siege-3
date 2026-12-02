package engine.ads
{
   import com.milkmangames.nativeextensions.RateBox;
   import engine.MEngine;
   import engine.system.MLocale;
   
   public class RateBoxManager
   {
      
      private static var rateboxCreated:Boolean = false;
      
      public function RateBoxManager()
      {
         super();
      }
      
      private static function init(param1:int = 0, param2:int = 0, param3:int = 0, param4:int = 0) : void
      {
         try
         {
            if(!RateBox.isSupported())
            {
               MEngine.debugOut("RateBox is not supported on this platform (not android or ios!)");
               return;
            }
            if(!rateboxCreated)
            {
               MEngine.debugOut("Try create RateBox...");
               RateBox.create("123456",MLocale.g("RATEAPP_T"),MLocale.g("RATEAPP"),MLocale.g("RATEN"),MLocale.g("RATEL"),MLocale.g("RATENR"),param1,param2,param3,param4);
               MEngine.debugOut("RateBox created!");
               rateboxCreated = true;
            }
         }
         catch(e:Error)
         {
            MEngine.debugOut(e.getStackTrace());
         }
      }
      
      public static function incrementEvent(param1:int = 0, param2:int = 0, param3:int = 0, param4:int = 0) : void
      {
         try
         {
            if(!rateboxCreated)
            {
               init(param1,param2,param3,param4);
            }
            if(!RateBox.isSupported())
            {
               MEngine.debugOut("RateBox is not supported on this platform (not android or ios!)");
               return;
            }
            RateBox.rateBox.incrementEventCount();
         }
         catch(e:Error)
         {
            MEngine.debugOut(e.getStackTrace());
         }
         trace("holder");
      }
   }
}

