package engine.system
{
   public class ReflectionField
   {
      
      public static const SLIDER:int = 0;
      
      public static const NUMERIC:int = 1;
      
      public static const RECTANGLE:int = 2;
      
      public static const STRING:int = 3;
      
      public static const BOOL:int = 4;
      
      public static const COMBO:int = 5;
      
      public static const CALL:int = 6;
      
      public static const TRANSLATABLE:int = 7;
      
      public static const RADIUS:int = 8;
      
      public static const REF:int = 9;
      
      public var type:int;
      
      public var name:String;
      
      public function ReflectionField()
      {
         super();
      }
   }
}

