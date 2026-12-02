package engine.tween
{
   import engine.uk.co.bigroom.utils.ObjectPool;
   
   public class TimelineKeyframe
   {
      
      public static const SMOOTH:int = 0;
      
      public static const CORNER:int = 1;
      
      public static const LINEAR:int = 2;
      
      public var time:int;
      
      public var call:String;
      
      public var smooth:int;
      
      public var value:*;
      
      public function TimelineKeyframe()
      {
         super();
      }
      
      public function init(param1:int, param2:*) : void
      {
         time = param1;
         this.value = param2;
         smooth = 0;
      }
      
      public function clone() : TimelineKeyframe
      {
         var _loc1_:TimelineKeyframe = ObjectPool.getObject(TimelineKeyframe);
         _loc1_.call = call;
         _loc1_.smooth = smooth;
         _loc1_.time = time;
         _loc1_.value = value;
         return _loc1_;
      }
   }
}

