package engine.tween
{
   import engine.MDisplayObject;
   import engine.MStage;
   import engine.uk.co.bigroom.utils.ObjectPool;
   import flash.utils.Dictionary;
   
   public class TryasTween extends MDisplayObject
   {
      
      private static var all:Dictionary = new Dictionary();
      
      private var pow:Number;
      
      private var del:int;
      
      private var target:MDisplayObject;
      
      public function TryasTween()
      {
         super();
      }
      
      public static function tryasIt(param1:MDisplayObject, param2:int = 3, param3:int = 0) : void
      {
         var _loc4_:TryasTween = null;
         if(all[param1])
         {
            _loc4_ = all[param1];
         }
         else
         {
            _loc4_ = ObjectPool.getObject(TryasTween);
            MStage.currentScene.addChild(_loc4_);
            all[param1] = _loc4_;
            _loc4_.x = param1.x;
            _loc4_.target = param1;
         }
         _loc4_.pow = param2 * 6.283185307179586;
         _loc4_.del = param3;
      }
      
      override public function destructor() : void
      {
         delete all[target];
      }
      
      override public function update() : void
      {
         if(del > 0)
         {
            del = del - 1;
         }
         else if(pow <= 0.3)
         {
            target.x = x;
            remove();
         }
         else
         {
            pow -= 0.3;
            target.x = x + Math.sin(pow) * pow / 3;
         }
      }
   }
}

