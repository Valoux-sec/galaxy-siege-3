package engine.system
{
   public class StringBuilder
   {
      
      public var _array:Array;
      
      private var _length:uint;
      
      public function StringBuilder()
      {
         super();
         _array = [];
      }
      
      public function appendLine(param1:String = null) : void
      {
         if(param1)
         {
            append(param1);
         }
         append("\n");
      }
      
      public function append(param1:String) : void
      {
         if(param1)
         {
            _length += param1.length;
            _array.push(param1);
         }
      }
      
      public function appendFormat(param1:String, ... rest) : void
      {
         var _loc4_:uint = 0;
         var _loc3_:String = null;
         _loc4_ = 0;
         while(_loc4_ < rest.length)
         {
            _loc3_ = "\\{" + _loc4_.toString() + "\\}";
            param1 = param1.replace(new RegExp(_loc3_,"g"),rest[_loc4_]);
            _loc4_++;
         }
         append(param1);
      }
      
      public function toString() : String
      {
         return _array.join("");
      }
      
      public function get length() : uint
      {
         return _length;
      }
      
      public function clear() : void
      {
         _array.length = 0;
         _length = 0;
      }
      
      public function replaceIn0(param1:String, param2:String) : void
      {
         _array[0] = (_array[0] as String).replace(param1,param2);
      }
   }
}

