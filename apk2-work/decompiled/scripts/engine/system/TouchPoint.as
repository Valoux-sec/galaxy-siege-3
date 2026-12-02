package engine.system
{
   import engine.MButton;
   import engine.uk.co.bigroom.utils.ObjectPool;
   
   public class TouchPoint
   {
      
      public static var unownedTouch:TouchPoint;
      
      public static var allPoints:Array = [];
      
      public var ID:int;
      
      public var startX:Number;
      
      public var startY:Number;
      
      public var X:Number;
      
      public var Y:Number;
      
      public var owner:MButton;
      
      public function TouchPoint()
      {
         super();
      }
      
      public static function touchBegin(param1:int, param2:Number, param3:Number, param4:MButton) : void
      {
         removeByID(param1);
         var _loc5_:TouchPoint = ObjectPool.getObject(TouchPoint);
         _loc5_.startX = param2;
         _loc5_.X = param2;
         _loc5_.startY = param3;
         _loc5_.Y = param3;
         _loc5_.owner = param4;
         _loc5_.ID = param1;
         if(!param4)
         {
            unownedTouch = _loc5_;
         }
         else
         {
            param4.ownedTouch = _loc5_;
         }
         allPoints.push(_loc5_);
      }
      
      public static function touchMove(param1:int, param2:Number, param3:Number) : void
      {
         var _loc4_:TouchPoint = getByID(param1);
         if(_loc4_)
         {
            _loc4_.X = param2;
            _loc4_.Y = param3;
         }
      }
      
      public static function touchEnd(param1:int) : void
      {
         removeByID(param1);
      }
      
      public static function removeByID(param1:int) : void
      {
         for each(var _loc2_:TouchPoint in allPoints)
         {
            if(_loc2_.ID === param1)
            {
               allPoints.splice(allPoints.indexOf(_loc2_),1);
               if(_loc2_.owner)
               {
                  _loc2_.owner.ownedTouch = null;
               }
               if(_loc2_ === unownedTouch)
               {
                  unownedTouch = null;
               }
               ObjectPool.disposeObject(_loc2_);
               return;
            }
         }
      }
      
      public static function getByID(param1:int) : TouchPoint
      {
         for each(var _loc2_:TouchPoint in allPoints)
         {
            if(_loc2_.ID === param1)
            {
               return _loc2_;
            }
         }
         return null;
      }
      
      public static function clear() : void
      {
         var _loc1_:TouchPoint = null;
         unownedTouch = null;
         while(allPoints.length > 0)
         {
            _loc1_ = allPoints.pop();
            if(_loc1_.owner)
            {
               _loc1_.owner.ownedTouch = null;
            }
            ObjectPool.disposeObject(_loc1_);
         }
      }
   }
}

