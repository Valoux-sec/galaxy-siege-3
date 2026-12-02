package
{
   public class Random
   {
      
      public static var r:uint;
      
      public static var calls:uint;
      
      public function Random()
      {
         super();
      }
      
      public static function seed(param1:uint) : void
      {
         r = param1;
      }
      
      public static function g() : int
      {
         r = r * 1500130885 + 1645853339 >> 6;
         return r / 7493;
      }
   }
}

