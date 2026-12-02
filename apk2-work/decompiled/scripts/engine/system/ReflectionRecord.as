package engine.system
{
   public class ReflectionRecord
   {
      
      public var fields:Array;
      
      public var classID:int;
      
      public function ReflectionRecord()
      {
         super();
         fields = [];
      }
      
      public function toXML() : StringBuilder
      {
         var _loc1_:StringBuilder = new StringBuilder();
         for each(var _loc2_:ReflectionField in fields)
         {
            _loc1_.append("<field name=\"" + _loc2_.name + "\" type=\"" + _loc2_.type + "\"/>");
         }
         return _loc1_;
      }
   }
}

