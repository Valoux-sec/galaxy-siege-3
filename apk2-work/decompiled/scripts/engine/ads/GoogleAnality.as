package engine.ads
{
   import engine.MEngine;
   import engine.system.Settings;
   import flash.display.Loader;
   import flash.display.MovieClip;
   import flash.net.URLRequest;
   
   public class GoogleAnality
   {
      
      private static var inited:Boolean = false;
      
      private static var TRACKING_ID_WEB:String;
      
      private static var USERGUID:String;
      
      private static var instance:MovieClip;
      
      private static var sessionStarted:Boolean = false;
      
      public static var sourceURL:String;
      
      private static var l:Loader;
      
      public function GoogleAnality()
      {
         super();
      }
      
      public static function init(param1:MovieClip, param2:String, param3:String = null) : void
      {
         if(inited)
         {
            return;
         }
         instance = param1;
         if(instance.stage)
         {
            getSourceDomain();
         }
         else
         {
            instance.addEventListener("addedToStage",getSourceDomain);
         }
         try
         {
            return;
         }
         catch(e:Error)
         {
            MEngine.debugOut("Google analytic init error: " + e.getStackTrace());
         }
      }
      
      private static function getSourceDomain(param1:* = null) : void
      {
         sourceURL = escape(instance.stage.root.loaderInfo.url.split("/")[2]);
         var _loc2_:Array = sourceURL.split(".");
         if(_loc2_.length > 0)
         {
            sourceURL = _loc2_.pop();
         }
         if(_loc2_.length > 0)
         {
            sourceURL = _loc2_.pop() + "." + sourceURL;
         }
         instance.removeEventListener("addedToStage",getSourceDomain);
         instance = null;
      }
      
      private static function r() : String
      {
         var _loc1_:int = Math.random() * 256;
         if(_loc1_ < 16)
         {
            return "0" + _loc1_.toString(16);
         }
         return _loc1_.toString(16);
      }
      
      private static function r2(param1:int) : String
      {
         var _loc2_:String = "";
         while(param1 > 0)
         {
            _loc2_ += r();
            param1--;
         }
         return _loc2_.toUpperCase();
      }
      
      public static function trackEvent(param1:String, param2:String, param3:String, param4:Number = NaN) : void
      {
         var _loc5_:* = null;
         var _loc6_:* = null;
         if(!inited)
         {
            return;
         }
         try
         {
            MEngine.debugOut("Track event: " + param1 + ", " + param2 + ", " + param3 + ": " + param4);
            return;
         }
         catch(e:Error)
         {
            MEngine.debugOut("Tracking error: " + e.getStackTrace());
         }
      }
      
      private static function cleanup(param1:*) : void
      {
         l.contentLoaderInfo.removeEventListener("complete",cleanup);
         l.contentLoaderInfo.removeEventListener("ioError",cleanup);
         l.contentLoaderInfo.removeEventListener("securityError",cleanup);
         try
         {
            if(param1.text)
            {
               MEngine.debugOut("Analytycs error: " + param1.text);
            }
         }
         catch(er:Error)
         {
            MEngine.debugOut(er.getStackTrace());
         }
      }
   }
}

