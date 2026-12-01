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
      
      public static function rnd() : Number
      {
         return Random.g() % 200 / 199;
      }
      
      public static function hash(param1:int) : uint
      {
         return (param1 * 1500130885 + 1645853339 >> 6) / 7493;
      }
   }
}

