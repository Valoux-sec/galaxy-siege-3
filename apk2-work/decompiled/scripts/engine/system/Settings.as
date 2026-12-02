package engine.system
{
   import flash.net.SharedObject;
   import flash.utils.ByteArray;
   import flash.utils.getDefinitionByName;
   
   public class Settings
   {
      
      private static var settings:SharedObject;
      
      private static var permamentSettings:SharedObject;
      
      public static var gameID:String;
      
      private static var isModifed:Boolean = false;
      
      public function Settings()
      {
         super();
      }
      
      public static function init(param1:String) : void
      {
         gameID = param1;
         try
         {
            settings = SharedObject.getLocal("megabyte" + gameID,"/");
            permamentSettings = SharedObject.getLocal("megabytep" + gameID,"/");
            isModifed = false;
         }
         catch(e:Error)
         {
            trace("Caught this error:",e.name,e.message);
         }
      }
      
      public static function read(param1:String, param2:* = null) : *
      {
         try
         {
            if(!settings.data.hasOwnProperty(param1))
            {
               return param2;
            }
            return settings.data[param1];
         }
         catch(e:Error)
         {
            trace("Caught this error:",e.name,e.message);
            var _loc6_:* = null;
         }
         return _loc6_;
      }
      
      public static function readPermanent(param1:String, param2:* = null) : *
      {
         try
         {
            if(!permamentSettings.data.hasOwnProperty(param1))
            {
               return param2;
            }
            return permamentSettings.data[param1];
         }
         catch(e:Error)
         {
            trace("Caught this error:",e.name,e.message);
            var _loc6_:* = null;
         }
         return _loc6_;
      }
      
      public static function write(param1:String, param2:*) : void
      {
         try
         {
            if(param2 is ByteArray)
            {
            }
            settings.data[param1] = param2;
            isModifed = true;
         }
         catch(e:Error)
         {
            trace("Caught this error:",e.name,e.message);
         }
      }
      
      public static function writePermanent(param1:String, param2:*) : void
      {
         try
         {
            if(param2 is ByteArray)
            {
            }
            permamentSettings.data[param1] = param2;
            isModifed = true;
         }
         catch(e:Error)
         {
            trace("Caught this error:",e.name,e.message);
         }
      }
      
      public static function clearPermanent(param1:String) : void
      {
         try
         {
            delete permamentSettings.data[param1];
            isModifed = true;
         }
         catch(e:Error)
         {
            trace("Caught this error:",e.name,e.message);
         }
      }
      
      public static function clear(param1:String) : void
      {
         try
         {
            delete settings.data[param1];
            isModifed = true;
         }
         catch(e:Error)
         {
            trace("Caught this error:",e.name,e.message);
         }
      }
      
      public static function clearByPostfix(param1:String) : void
      {
         var _loc3_:int = 0;
         var _loc2_:int = 0;
         try
         {
            _loc3_ = param1.length;
            for(var _loc4_:String in settings.data)
            {
               _loc2_ = _loc4_.indexOf(param1);
               if(_loc2_ >= 0 && _loc2_ === _loc4_.length - _loc3_)
               {
                  delete settings.data[_loc4_];
               }
            }
            isModifed = true;
         }
         catch(e:Error)
         {
            trace("Caught this error:",e.name,e.message);
         }
      }
      
      public static function clearAll(param1:Boolean = false) : void
      {
         settings.clear();
         if(param1)
         {
            permamentSettings.clear();
         }
         isModifed = true;
      }
      
      public static function saveSettingsToSlot(param1:String) : void
      {
         var _loc2_:SharedObject = null;
         flush();
         try
         {
            _loc2_ = SharedObject.getLocal("megabyte" + gameID + param1,"/");
            _loc2_.clear();
            for(var _loc3_:String in settings.data)
            {
               _loc2_.data[_loc3_] = settings.data[_loc3_];
            }
         }
         catch(e:Error)
         {
            trace("Caught this error:",e.name,e.message);
         }
      }
      
      public static function readSettingsFromSlot(param1:String) : void
      {
         var _loc2_:SharedObject = null;
         try
         {
            settings.clear();
            _loc2_ = SharedObject.getLocal("megabyte" + gameID + param1,"/");
            for(var _loc3_:String in _loc2_.data)
            {
               settings.data[_loc3_] = _loc2_.data[_loc3_];
            }
            flush();
         }
         catch(e:Error)
         {
            trace("Caught this error:",e.name,e.message);
         }
      }
      
      public static function flush() : void
      {
         try
         {
            permamentSettings.flush();
            if(isModifed)
            {
               if(settings)
               {
                  settings.flush();
                  isModifed = false;
               }
            }
         }
         catch(e:Error)
         {
         }
      }
      
      public static function extractAllToString() : String
      {
         var _loc1_:Object = {};
         _loc1_["s"] = settings.data;
         _loc1_["p"] = permamentSettings.data;
         return JSON.stringify(_loc1_);
      }
      
      public static function importFromString(param1:String) : void
      {
         var _loc3_:Class = null;
         var _loc5_:Object = JSON.parse(param1);
         var _loc2_:Object = _loc5_["s"];
         if(_loc2_)
         {
            settings.clear();
            for(var _loc4_:String in _loc2_)
            {
               settings.data[_loc4_] = _loc2_[_loc4_];
            }
         }
         _loc2_ = _loc5_["p"];
         if(_loc2_)
         {
            permamentSettings.clear();
            for(_loc4_ in _loc2_)
            {
               permamentSettings.data[_loc4_] = _loc2_[_loc4_];
            }
            try
            {
               _loc3_ = getDefinitionByName("AchievementButton") as Class;
               _loc3_.reloadAll.call();
            }
            catch(e:*)
            {
            }
         }
      }
   }
}

