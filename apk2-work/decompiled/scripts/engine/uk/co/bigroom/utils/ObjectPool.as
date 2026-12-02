package engine.uk.co.bigroom.utils
{
   import flash.utils.Dictionary;
   import flash.utils.getDefinitionByName;
   import flash.utils.getQualifiedClassName;
   
   public class ObjectPool
   {
      
      private static var pools:Dictionary = new Dictionary();
      
      public function ObjectPool()
      {
         super();
      }
      
      private static function getPool(param1:Class) : Array
      {
         return param1 in pools ? pools[param1] : (pools[param1] = []);
      }
      
      public static function getObject(param1:Class) : *
      {
         var _loc2_:Array = getPool(param1);
         if(_loc2_.length > 0)
         {
            return _loc2_.pop();
         }
         return new param1();
      }
      
      public static function disposeObject(param1:*, param2:Class = null) : void
      {
         var _loc3_:String = null;
         if(!param2)
         {
            _loc3_ = getQualifiedClassName(param1);
            param2 = getDefinitionByName(_loc3_) as Class;
         }
         var _loc4_:Array = getPool(param2);
         _loc4_.push(param1);
      }
      
      public static function clearPool(param1:Class) : void
      {
         var _loc2_:Array = null;
         if(param1)
         {
            _loc2_ = getPool(param1);
            _loc2_.length = 0;
         }
      }
   }
}

