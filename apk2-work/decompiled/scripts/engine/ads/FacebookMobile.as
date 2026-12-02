package engine.ads
{
   import engine.MEngine;
   
   public class FacebookMobile
   {
      
      private static var inited:Boolean = false;
      
      public function FacebookMobile()
      {
         super();
      }
      
      public static function init(param1:String) : void
      {
         if(inited)
         {
            return;
         }
         try
         {
            trace("holder");
         }
         catch(e:Error)
         {
            MEngine.debugOut("Go viral init error: " + e.getStackTrace());
         }
      }
      
      public static function facebookShareDialog(param1:String, param2:String, param3:String, param4:String) : void
      {
         if(!inited)
         {
            return;
         }
         try
         {
            trace("holder");
         }
         catch(e:Error)
         {
            MEngine.debugOut(": " + e.getStackTrace());
         }
      }
      
      private static function onFacebookEvent(param1:*) : void
      {
         trace("holder");
         trace("holder");
      }
   }
}

