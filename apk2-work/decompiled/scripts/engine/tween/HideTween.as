package engine.tween
{
   import engine.MButton;
   import engine.MDisplayObject;
   import engine.MDisplayObjectContainer;
   import engine.system.stepTo;
   import engine.uk.co.bigroom.utils.ObjectPool;
   
   public class HideTween extends MDisplayObjectContainer
   {
      
      private var delay:int;
      
      private var speed:Number;
      
      public function HideTween()
      {
         super();
      }
      
      public static function hideIt(param1:MDisplayObject, param2:int = 20, param3:int = 0) : void
      {
         var _loc4_:HideTween = ObjectPool.getObject(HideTween);
         _loc4_.scale = 1;
         _loc4_.alpha = 1;
         _loc4_.x = param1.x;
         _loc4_.y = param1.y;
         param1.x = 0;
         param1.y = 0;
         _loc4_.r = 0;
         _loc4_.visible = true;
         param1.parent.addChildAfter2(_loc4_,param1);
         if(param1 is MButton)
         {
            (param1 as MButton).disable();
         }
         _loc4_.addChild(param1);
         _loc4_.delay = param3;
         _loc4_.speed = 1 / param2;
      }
      
      override public function update() : void
      {
         if(delay > 0)
         {
            delay = delay - 1;
         }
         else
         {
            alpha = stepTo(alpha,0,speed);
            scale = stepTo(alpha,0,speed);
            if(alpha === 0)
            {
               remove();
            }
         }
      }
   }
}

