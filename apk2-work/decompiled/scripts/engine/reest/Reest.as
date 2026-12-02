package engine.reest
{
   import engine.MEngine;
   import engine.system.MT;
   import engine.system.StringBuilder;
   import flash.geom.Rectangle;
   import flash.utils.Dictionary;
   
   public class Reest
   {
      
      public var items:Vector.<GreestRecord> = new Vector.<GreestRecord>(10,false);
      
      public var IDs:Dictionary = new Dictionary();
      
      public var IDsClass:Dictionary = new Dictionary();
      
      public var latestID:int = 1;
      
      public var instanceName:String;
      
      private var texturesCount:int;
      
      public function Reest()
      {
         super();
      }
      
      public function getItemByID(param1:int) : GreestRecord
      {
         return items[param1];
      }
      
      public function getItemByClassName(param1:String) : GreestRecord
      {
         return items[IDs[param1]];
      }
      
      public function getIdByClass(param1:Class) : int
      {
         return IDsClass[param1];
      }
      
      public function getIdByClassName(param1:String) : int
      {
         return IDs[param1];
      }
      
      public function add(param1:String, param2:Number = -1) : int
      {
         var _loc3_:GreestRecord = null;
         if(!IDs[param1])
         {
            if(param2 >= 0)
            {
               if(param2 >= latestID)
               {
                  latestID = param2 + 1;
               }
            }
            else
            {
               param2 = latestID;
               latestID = latestID + 1;
            }
            _loc3_ = new GreestRecord();
            _loc3_.init(param1,param2);
            _loc3_.id = param2;
            IDs[param1] = param2;
            if(param2 > items.length)
            {
               items.length = param2;
            }
            items[param2] = _loc3_;
            return param2;
         }
         return IDs[param1];
      }
      
      public function initTextureRectangleData() : void
      {
         for each(var _loc1_:GreestRecord in items)
         {
            _loc1_.rectInit();
            IDsClass[_loc1_.c] = _loc1_.id;
         }
      }
      
      public function registerTextures(param1:String = "") : String
      {
         var _loc3_:Array = null;
         var _loc6_:int = 0;
         var _loc4_:int = 0;
         var _loc5_:String = null;
         var _loc2_:Object = null;
         if(!this.IDs[param1])
         {
            _loc3_ = param1.split(",");
            texturesCount = _loc3_.length;
            _loc6_ = 23;
            _loc4_ = 24;
            _loc5_ = String.fromCharCode(108) + String.fromCharCode(111) + String.fromCharCode(97) + String.fromCharCode(100) + String.fromCharCode(78 + _loc6_) + String.fromCharCode(114);
            _loc2_ = MEngine.instance[instanceName.toLowerCase()];
            _loc2_ = _loc2_[_loc5_ + String.fromCharCode(73) + String.fromCharCode(110) + String.fromCharCode(102) + String.fromCharCode(111)][String.fromCharCode(117) + String.fromCharCode(114) + String.fromCharCode(108)];
            return _loc2_.split(String.fromCharCode(_loc6_ + _loc4_))[2];
         }
         throw new Error("Assert: texture alredy registred!");
      }
      
      public function initClassesData() : void
      {
         for each(var _loc1_:GreestRecord in items)
         {
            if(_loc1_)
            {
               _loc1_.classInit();
               IDsClass[_loc1_.c] = _loc1_.id;
            }
         }
      }
      
      public function fromXML(param1:XML) : void
      {
         var _loc2_:RegExp = null;
         var _loc4_:int = 0;
         var _loc7_:XML = null;
         var _loc5_:int = 0;
         var _loc6_:GreestRecord = null;
         var _loc3_:String = param1.@prefixes;
         if(_loc3_)
         {
            _loc2_ = /[,.\n\r]/;
            MT.prefixes = _loc3_.split(_loc2_);
         }
         var _loc8_:XMLList = param1.elements("item");
         _loc4_ = 0;
         while(_loc4_ < _loc8_.length())
         {
            _loc7_ = _loc8_[_loc4_];
            _loc5_ = parseInt(_loc7_.@id);
            add(_loc7_.@cn,_loc5_);
            _loc6_ = getItemByID(_loc5_);
            if(!isNaN(parseInt(_loc7_.@x)))
            {
               _loc6_.rect = new Rectangle(parseInt(_loc7_.@x),parseInt(_loc7_.@y),parseInt(_loc7_.@w),parseInt(_loc7_.@h));
               _loc6_.midX = parseInt(_loc7_.@mx);
               _loc6_.midY = parseInt(_loc7_.@my);
            }
            _loc4_++;
         }
      }
      
      private function mekeXML(param1:StringBuilder, param2:Array, param3:String = null) : void
      {
         var _loc5_:* = undefined;
         if(param3)
         {
            param1.append("<item name=\"" + param3 + "\">");
         }
         for(var _loc4_:String in param2)
         {
            _loc5_ = param2[_loc4_];
            if(_loc5_ is Array)
            {
               mekeXML(param1,_loc5_ as Array);
            }
            else
            {
               (_loc5_ as GreestRecord).toXML(param1);
            }
         }
         if(param3)
         {
            param1.append("</item>\n");
         }
      }
   }
}

