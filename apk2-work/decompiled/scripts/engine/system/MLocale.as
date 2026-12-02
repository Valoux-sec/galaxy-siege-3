package engine.system
{
   import engine.MEngine;
   import flash.display.Stage;
   import flash.system.Capabilities;
   
   public class MLocale
   {
      
      public static var strings:Array;
      
      public static var languages:Array = [];
      
      public static var languagesKey:Array = [];
      
      public function MLocale()
      {
         super();
         throw new Error("No need create it.");
      }
      
      public static function setLanguage(param1:String) : void
      {
         Settings.write("langOver",param1);
         strings = null;
         init(MEngine.instance.stage,null);
      }
      
      public static function trim(param1:String) : String
      {
         return param1.replace(/^[\s|"]+|[\s|"]+$/sg,"");
      }
      
      public static function init(param1:Stage, param2:String) : void
      {
         var _loc3_:Array = null;
         var _loc10_:Array = null;
         var _loc6_:Array = null;
         var _loc11_:int = 0;
         var _loc15_:String = null;
         var _loc14_:String = null;
         var _loc8_:Boolean = false;
         var _loc12_:String = null;
         var _loc7_:String = null;
         var _loc5_:String = null;
         if(!strings)
         {
            if(param2)
            {
               _loc3_ = param2.split("#L_A_N_G#: ");
               for each(var _loc9_:String in _loc3_)
               {
                  if(_loc9_)
                  {
                     _loc10_ = _loc9_.split("#");
                     _loc10_.pop();
                     languagesKey.push(trim(_loc10_.shift()));
                     _loc6_ = [];
                     for each(var _loc13_:String in _loc10_)
                     {
                        _loc11_ = _loc13_.indexOf("\n");
                        _loc15_ = trim(_loc13_.substring(0,_loc11_));
                        _loc14_ = trim(_loc13_.substring(_loc11_));
                        if(_loc14_ === "!!")
                        {
                           trace("Language " + languagesKey.pop() + " is not full and will be disabled.");
                           languagesKey.push("D#I#S#A#B#L#E#D");
                           break;
                        }
                        if(_loc15_.indexOf("%MOBILE") >= 0)
                        {
                           _loc15_ = _loc15_.replace("%MOBILE","");
                           _loc6_[_loc15_] = _loc14_;
                        }
                        else if(!_loc6_[_loc15_])
                        {
                           _loc6_[_loc15_] = _loc14_;
                        }
                     }
                     languages.push(_loc6_);
                  }
               }
               _loc8_ = false;
               _loc12_ = Capabilities.language;
               _loc7_ = Settings.read("langOver");
               if(_loc7_)
               {
                  _loc12_ = _loc7_;
               }
               for(var _loc4_:String in languagesKey)
               {
                  _loc5_ = languagesKey[_loc4_];
                  if(_loc5_ === _loc12_ || _loc5_.length > 2 && param1.root.loaderInfo.url.indexOf(_loc5_) > 0)
                  {
                     strings = languages[_loc4_];
                     _loc8_ = true;
                     break;
                  }
               }
               if(!_loc8_)
               {
                  strings = languages[languagesKey.indexOf("default")];
               }
               if(!strings)
               {
                  throw new Error("default language is disabled. Not full text table.");
               }
            }
            return;
         }
         throw new Error("MLocale already inited");
      }
      
      public static function haveId(param1:String) : Boolean
      {
         return param1 in strings;
      }
      
      public static function g(param1:String) : String
      {
         var _loc2_:String = strings[param1];
         if(_loc2_)
         {
            return _loc2_;
         }
         return param1;
      }
   }
}

