package
{
   public class SpawnInfo
   {
      
      public static const ENEMY:int = 0;
      
      public static const RESOURCE:int = 1;
      
      public var n:String;
      
      public var dist:Number;
      
      public var type:int;
      
      public var x:int;
      
      public function SpawnInfo(param1:String, param2:Number, param3:int, param4:int = 0)
      {
         super();
         this.n = param1;
         this.dist = param2;
         this.x = param3;
         this.type = param4;
      }
   }
}

